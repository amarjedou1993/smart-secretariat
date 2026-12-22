import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/app/calls.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/fake_reception.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/calls/keypad.dart';

/// Two devices (two signed-in accounts) sharing one call store, like two
/// tablets on the ministry's server.
Future<(ProviderContainer, ProviderContainer)> _twoDevices(
  WidgetTester tester,
  FakeCallRepository calls, {
  String a = 'minister',
  String b = 'secretariat@demo.mr',
}) async {
  Future<ProviderContainer> device(String who) async {
    final auth = FakeAuthRepository();
    if (who == 'minister') {
      await auth.signInWithPin(auth.profile!, '1234');
    } else {
      await auth.signInWithEmail(who, 'demo1234');
    }
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        callRepositoryProvider.overrideWithValue(calls),
        announcerProvider.overrideWithValue(SilentAnnouncer()),
      ],
    );
    addTearDown(c.dispose);
    // Keep the watchers alive, as the call overlay does in the app.
    c.listen(incomingCallsProvider, (_, _) {});
    c.listen(callControllerProvider, (_, _) {});
    return c;
  }

  final first = await device(a);
  final second = await device(b);
  await tester.pump(const Duration(milliseconds: 50));
  return (first, second);
}

Future<void> _settle(WidgetTester tester, [int ms = 100]) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

void main() {
  test('keypad: by extension, by its first digits, by a name', () {
    Person who(String id, String name, [String? ext]) => Person(
      id: id,
      fullName: name,
      titleFr: '',
      titleAr: '',
      categoryId: 'c',
      role: Role.director,
      extension: ext,
    );
    final people = [
      who('a', 'Ahmed Salem', '1201'),
      who('b', 'Aïchetou Cheikh', '1203'),
      who('c', 'Mariem Ahmed'),
      who('d', 'Sidi Brahim', '120'),
    ];
    List<String> ids(String t) => [for (final p in padMatches(people, t)) p.id];
    expect(ids(''), isEmpty);
    expect(ids('120'), ['d', 'a', 'b'], reason: 'the exact one leads');
    expect(ids('1203'), ['b']);
    expect(ids('24633'), ['a', 'c'], reason: 'Ahmed');
    expect(ids('242438'), ['b'], reason: 'the ï reads as an i');
    expect(ids('9999'), isEmpty);
  });

  test('lines: a person answers on their id, a secretary on the desk', () {
    const minister = AppUser(
      uid: 'u',
      personId: 'minister',
      displayName: 'M',
      initials: 'M',
      role: Role.minister,
    );
    const desk = AppUser(
      uid: 'd',
      personId: 'secretariat-sg',
      displayName: 'S',
      initials: 'S',
      role: Role.sgSecretariat,
    );
    expect(linesOf(minister), {'minister'});
    expect(linesOf(desk), {'desk-sg'});
    expect(lineOf(desk), 'desk-sg');
    expect(canPlaceCalls(Role.director), isFalse);
    expect(canPlaceCalls(Role.secretariat), isTrue);
  });

  testWidgets('the minister calls the secretariat, who answers and talks', (
    tester,
  ) async {
    final calls = FakeCallRepository();
    final (minister, desk) = await _twoDevices(tester, calls);

    await minister
        .read(callControllerProvider.notifier)
        .call(line: deskLine(Office.minister), name: 'Secrétariat');
    await _settle(tester);
    expect(minister.read(callControllerProvider)!.phase, CallPhase.dialing);
    final ringing = desk.read(callControllerProvider);
    expect(ringing?.phase, CallPhase.incoming);
    expect(ringing?.otherName, 'Monsieur le Ministre');

    await desk.read(callControllerProvider.notifier).answer();
    await _settle(tester, 300);
    expect(minister.read(callControllerProvider)!.phase, CallPhase.live);
    expect(desk.read(callControllerProvider)!.phase, CallPhase.live);

    desk.read(callControllerProvider.notifier).toggleMute();
    expect(desk.read(callControllerProvider)!.muted, isTrue);

    await minister.read(callControllerProvider.notifier).hangUp();
    await _settle(tester);
    expect(desk.read(callControllerProvider)!.phase, CallPhase.ended);
    expect(desk.read(callControllerProvider)!.endedAs, CallStatus.ended);
    await tester.pump(const Duration(seconds: 2));
    expect(minister.read(callControllerProvider), isNull);
    expect(desk.read(callControllerProvider), isNull);
    final record = (await calls.watchSince(DateTime(2000)).first).single;
    expect(record.status, CallStatus.ended);
    expect(record.answeredAt, isNotNull);
  });

  testWidgets('no answer in 30 s: missed, and a badge for the callee', (
    tester,
  ) async {
    final calls = FakeCallRepository();
    final (minister, desk) = await _twoDevices(tester, calls);
    await minister
        .read(callControllerProvider.notifier)
        .call(line: deskLine(Office.minister), name: 'Secrétariat');
    await _settle(tester);
    expect(desk.read(callControllerProvider)?.phase, CallPhase.incoming);
    await tester.pump(callRingFor);
    await _settle(tester);
    expect(minister.read(callControllerProvider)?.endedAs, CallStatus.missed);
    expect(desk.read(callControllerProvider)?.endedAs, CallStatus.missed);
    expect(desk.read(missedCallsProvider), hasLength(1));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a second call to someone already on the line gets « busy »', (
    tester,
  ) async {
    final calls = FakeCallRepository();
    final (minister, desk) = await _twoDevices(tester, calls);
    final (sg, _) = await _twoDevices(
      tester,
      calls,
      a: 'sg@demo.mr',
      b: 'directeur@demo.mr',
    );
    await minister
        .read(callControllerProvider.notifier)
        .call(line: deskLine(Office.minister), name: 'Secrétariat');
    await _settle(tester);
    await sg
        .read(callControllerProvider.notifier)
        .call(line: deskLine(Office.minister), name: 'Secrétariat');
    await _settle(tester);
    expect(sg.read(callControllerProvider)?.endedAs, CallStatus.busy);
    expect(
      desk.read(callControllerProvider)?.otherName,
      'Monsieur le Ministre',
    );
    await desk.read(callControllerProvider.notifier).decline();
    await _settle(tester);
    expect(minister.read(callControllerProvider)?.endedAs, CallStatus.declined);
    await tester.pump(const Duration(seconds: 2));
  });
}
