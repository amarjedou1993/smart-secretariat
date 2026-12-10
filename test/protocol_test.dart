import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/admin.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/protocol.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/protocol/protocol_ui.dart';

import 'helpers.dart';

// A Friday, the day before Burkina Faso's national day.
final _clock = DateTime(2026, 12, 11, 10, 5);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn,
) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final c = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => _clock),
      announcerProvider.overrideWithValue(SilentAnnouncer()),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const SmartSecretariatApp()),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  group('Hijri date', () {
    test('follows the Umm al-Qura calendar', () {
      expect(hijriOf(DateTime(2026, 3, 20)), (year: 1447, month: 10, day: 1));
      expect(hijriOf(DateTime(2026, 5, 27)), (year: 1447, month: 12, day: 10));
      expect(hijriOf(DateTime(2026, 6, 16)), (year: 1448, month: 1, day: 1));
    });

    test('moves with the Mauritanian adjustment, both ways', () {
      final eid = DateTime(2026, 3, 20);
      expect(hijriOf(eid, adjust: -1).month, 9);
      final back = gregorianOf(1447, 10, 1, adjust: -1);
      expect(back, DateTime(2026, 3, 21));
      expect(hijriOf(back, adjust: -1), (year: 1447, month: 10, day: 1));
    });

    test('labels in French and Arabic', () {
      const h = (year: 1448, month: 9, day: 1);
      expect(hijriLabel(h, ar: false), '1 Ramadan 1448');
      expect(hijriLabel(h, ar: true), '1 رمضان 1448 هـ');
    });
  });

  group('Protocol calendar', () {
    test('finds Gregorian and Hijri dates on the same day', () {
      final day = protocolOn(DateTime(2026, 3, 20), builtInProtocolDays);
      final ids = [for (final e in day) e.day.id];
      expect(ids, containsAll(['mr-fitr', 'nd-tn', 'obs-francophonie']));
      // Holidays first.
      expect(day.first.day.kind, ProtocolKind.holiday);
    });

    test('independence day and the coming week', () {
      expect(
        protocolOn(DateTime(2026, 11, 28), builtInProtocolDays).single.day.id,
        'mr-independence',
      );
      final week = protocolBetween(
        DateTime(2026, 12, 9),
        8,
        builtInProtocolDays,
      );
      // 9 to 16 December 2026: Burkina Faso, then Bahrain.
      expect([for (final e in week) e.day.id], ['nd-bf', 'nd-bh']);
    });
  });

  group('Friday prayer', () {
    const s = AppSettings();
    test('only on Fridays, between the set hours', () {
      final friday = DateTime(2026, 12, 11);
      expect(
        clashesWithPrayer(friday.add(const Duration(hours: 13)), 30, s),
        isFalse,
      );
      expect(
        clashesWithPrayer(friday.add(const Duration(hours: 13)), 45, s),
        isTrue,
      );
      expect(
        clashesWithPrayer(friday.add(const Duration(hours: 14)), 30, s),
        isTrue,
      );
      expect(
        clashesWithPrayer(friday.add(const Duration(hours: 15)), 30, s),
        isFalse,
      );
      final thursday = DateTime(2026, 12, 10, 14);
      expect(clashesWithPrayer(thursday, 60, s), isFalse);
    });
  });

  test('settings and visits keep the protocol fields', () {
    final s = const AppSettings(
      prayerStart: 13 * 60,
      prayerEnd: 14 * 60 + 30,
      hijriAdjust: -1,
    ).copyWith(protocolDays: [builtInProtocolDays.first]);
    final back = AppSettings.fromMap(s.toMap());
    expect(back.prayerStart, 780);
    expect(back.prayerEnd, 870);
    expect(back.hijriAdjust, -1);
    expect(back.protocolDays!.single.id, 'mr-new-year');
    expect(
      AppSettings.fromMap(const AppSettings().toMap()).protocolDays,
      isNull,
    );

    final v = Visit(
      id: 'v',
      hostId: 'minister',
      visitorName: 'S.E. M. l\'Ambassadeur',
      categoryId: 'diplomat',
      arrivedAt: DateTime(2026, 12, 9, 10),
      rank: 1,
      photo: 'data:image/jpeg;base64,AA==',
      delegation: const [
        DelegationMember(name: 'Mme Diallo', title: 'Conseillère culturelle'),
        DelegationMember(name: 'M. Ba'),
      ],
    );
    final m = v.toMap();
    final w = Visit.fromMap('v', m);
    expect(w.photo, v.photo);
    expect(w.delegation.length, 2);
    expect(w.delegation.first.title, 'Conseillère culturelle');
    expect(w.copyWith(rank: 2).delegation.length, 2);
  });

  testWidgets('the agenda shows the Hijri date and keeps the prayer free; '
      'switched off, all of it goes', (tester) async {
    final c = await _pump(
      tester,
      (a) => a.signInWithEmail('admin@demo.mr', 'demo1234'),
    );
    c.read(routerProvider).go('/agenda');
    await tester.pumpAndSettle();
    expect(find.byType(ProtocolDayStrip), findsOneWidget);
    expect(findText('2 Rajab 1448'), findsOneWidget);
    expect(
      find.textContaining('Prière du vendredi · \u206613:30 – 15:00'),
      findsWidgets,
    );

    // Booking over the prayer is refused.
    expect(
      clashesWithPrayer(
        DateTime(2026, 12, 11, 14),
        30,
        c.read(settingsProvider),
      ),
      isTrue,
    );

    final s = c.read(settingsProvider);
    await c
        .read(settingsServiceProvider)
        .save(s.copyWith(modulesOff: {AppModule.protocol}));
    await tester.pumpAndSettle();
    expect(find.byType(ProtocolDayStrip), findsNothing);
    expect(find.textContaining('Prière du vendredi'), findsNothing);
    expect(find.textContaining('Rajab'), findsNothing);
    expect(c.read(protocolWeekProvider), isEmpty);
    c.read(routerProvider).go('/admin/protocol');
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/');
  });

  testWidgets('a diplomat is registered with a delegation', (tester) async {
    final c = await _pump(
      tester,
      (a) => a.signInWithEmail('secretariat@demo.mr', 'demo1234'),
    );
    expect(c.read(protocolWeekProvider).first.day.id, 'nd-bf');
    final v = await c
        .read(receptionProvider)
        .registerVisit(
          visitorName: 'S.E. M. Ouédraogo',
          categoryId: 'diplomat',
          delegation: const [DelegationMember(name: 'M. Sawadogo')],
        );
    await tester.pumpAndSettle();
    expect(v.id, isNotEmpty);
    expect(v.delegation.single.name, 'M. Sawadogo');
  });
}
