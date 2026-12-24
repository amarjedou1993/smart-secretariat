import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/core/widgets/modal.dart' show SheetClose;
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/sounds.dart';
import 'package:smart_secretariat/app/speeches.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/app/summons.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/core/voice_recorder.dart';
import 'package:smart_secretariat/core/widgets/swipe.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/reception/reminder_card.dart';
import 'package:smart_secretariat/features/speeches/speeches_screen.dart';
import 'package:smart_secretariat/features/speeches/speeches_ui.dart';
import 'package:smart_secretariat/features/voice/voice_ui.dart';

import 'helpers.dart';

/// Speeches, spoken instructions, « Faire venir », urgent or normal,
/// reminders ten minutes before and a sound for each alert.

class _FakeRecorder implements VoiceRecorder {
  _FakeRecorder({this.allowed = true});
  final bool allowed;
  int started = 0;
  bool cancelled = false;
  final _level = StreamController<double>.broadcast();

  @override
  Future<bool> start() async {
    if (allowed) started++;
    return allowed;
  }

  @override
  Stream<double> get level => _level.stream;
  @override
  Future<VoiceNote?> stop() async => (
    bytes: Uint8List.fromList(List.filled(64, 7)),
    mime: 'audio/mp4',
    seconds: started,
  );
  @override
  Future<void> cancel() async => cancelled = true;
  @override
  Future<void> dispose() async {}
}

class _FakePlayer implements VoicePlayer {
  bool on = false;

  @override
  Future<void> play(Uint8List bytes) async => on = true;
  @override
  Future<void> pause() async => on = false;
  @override
  Future<void> resume() async => on = true;
  @override
  Stream<Duration> get position => const Stream.empty();
  @override
  Stream<void> get ended => const Stream.empty();
  @override
  Future<void> dispose() async {}
}

final _pdf = Uint8List.fromList('%PDF-1.7 discours'.codeUnits);

class _App {
  _App(this.tester, this.c, this.sounds);
  final WidgetTester tester;
  final ProviderContainer c;
  final SilentAnnouncer sounds;
  late DateTime now;

  void go(String route) => c.read(routerProvider).go(route);
}

Future<_App> _open(
  WidgetTester tester,
  String who, {
  Size size = const Size(1280, 900),
  VoiceRecorder? recorder,
  VoicePlayer Function()? player,
  ({String name, Uint8List bytes})? file,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  if (who == 'minister') {
    await auth.signInWithPin(DemoData.ministerProfile, '1234');
  } else {
    await auth.signInWithEmail(who, 'demo1234');
  }
  final sounds = SilentAnnouncer();
  late final _App app;
  final c = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.device),
      authRepositoryProvider.overrideWithValue(auth),
      announcerProvider.overrideWithValue(sounds),
      clockProvider.overrideWithValue(() => app.now),
      if (recorder != null) voiceRecorderProvider.overrideWithValue(recorder),
      if (player != null) voicePlayerProvider.overrideWithValue(player),
      pdfPickerProvider.overrideWithValue(() async => file),
    ],
  );
  app = _App(tester, c, sounds)..now = DateTime(2026, 12, 7, 10, 47);
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const SmartSecretariatApp()),
  );
  await tester.pumpAndSettle();
  return app;
}

Finder _button(String label) =>
    find.bySemanticsLabel(RegExp(RegExp.escape(label)));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('Faire venir', () {
    testWidgets('one tap calls the SG, the answer shows, a second takes it '
        'back', (tester) async {
      final app = await _open(tester, 'minister');
      await _tap(tester, _button('Faire venir : Secrétaire général').first);
      Summon mine() => app.c
          .read(officeSummonsProvider)
          .value!
          .firstWhere((s) => s.toPersonId == 'p-as' && s.isOpen);
      expect(mine().status, SummonStatus.sent);
      expect(findText('Envoyée'), findsWidgets);

      await app.c
          .read(summonServiceProvider)
          .reply(mine(), SummonStatus.coming);
      await tester.pumpAndSettle();
      expect(findText('En route'), findsWidgets);
      // The banner with the answer leaves by itself.
      await tester.pump(const Duration(seconds: 25));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip("Annuler l'appel").first);
      await tester.pumpAndSettle();
      expect(find.byTooltip("Annuler l'appel"), findsNothing);
    });

    testWidgets('the secretariat is called as a desk, not as a person', (
      tester,
    ) async {
      final app = await _open(tester, 'minister');
      await _tap(tester, _button('Faire venir : Secrétariat').first);
      expect(
        app.c.read(officeSummonsProvider).value!.where((s) => s.toDesk),
        hasLength(1),
      );
    });

    testWidgets('the SG calls their own secretariat and adviser, never the '
        "Minister's people", (tester) async {
      final app = await _open(tester, 'sg@demo.mr');
      final targets = app.c.read(callTargetsProvider);
      expect(targets.first.person, isNull);
      expect(targets.map((t) => t.person?.id).nonNulls, ['p-fs']);
    });
  });

  group('Voice instructions', () {
    Finder stop() => _button("Arrêter").first;
    Finder mic() => _button("Dicter l'instruction").first;

    /// Opens the window, then records [n] times.
    Future<void> speak(WidgetTester tester, int n) async {
      await _tap(tester, findText('Instruction vocale').first);
      for (var i = 0; i < n; i++) {
        await _tap(
          tester,
          i == 0 ? mic() : findText('Ajouter un enregistrement'),
        );
        await tester.tap(stop());
        await tester.pumpAndSettle();
      }
    }

    testWidgets('the microphone waits to be touched; then several recordings '
        'go in one instruction, in order', (tester) async {
      final rec = _FakeRecorder();
      final app = await _open(tester, 'minister', recorder: rec);
      await _tap(tester, findText('Instruction vocale').first);
      expect(find.byType(VoiceBox), findsOneWidget);
      expect(rec.started, 0);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      await speak(tester, 3);
      expect(rec.started, 3);
      expect(find.byType(VoiceBar), findsNWidgets(3));
      // Six people first, the others on demand.
      await _tap(tester, find.textContaining('Afficher').last);
      await _tap(tester, findText('Sidi Mohamed Ould Brahim').last);
      await _tap(tester, findText('Envoyer').last);
      final sent = app.c
          .read(instructionsProvider)
          .value!
          .firstWhere((i) => i.recordings.length == 3);
      expect(sent.title, isEmpty);
      expect(sent.recordings.map((r) => r.seconds), [1, 2, 3]);
      expect(sent.recordings.map((r) => r.file).toSet(), hasLength(3));
    });

    testWidgets('each one can be deleted, and brought back in its place', (
      tester,
    ) async {
      await _open(tester, 'minister', recorder: _FakeRecorder());
      await speak(tester, 3);
      List<int> left() => [
        for (final b in tester.widgetList<VoiceBar>(find.byType(VoiceBar)))
          b.seconds,
      ];
      await _tap(tester, find.byTooltip("Effacer l'enregistrement (2)"));
      expect(left(), [1, 3]);
      await _tap(tester, findText('Rétablir'));
      expect(left(), [1, 2, 3]);
      for (var i = 0; i < 2; i++) {
        await _tap(tester, find.byTooltip("Effacer l'enregistrement (1)"));
      }
      await _tap(tester, find.byTooltip("Effacer l'enregistrement"));
      expect(find.byType(VoiceBar), findsNothing);
      expect(mic(), findsOneWidget);
    });

    testWidgets('one plays at a time, and the microphone silences it', (
      tester,
    ) async {
      final players = <_FakePlayer>[];
      await _open(
        tester,
        'minister',
        recorder: _FakeRecorder(),
        player: () {
          players.add(_FakePlayer());
          return players.last;
        },
      );
      await speak(tester, 2);
      await _tap(tester, _button('Enregistrement 1, Écouter'));
      expect(players.single.on, isTrue);
      await _tap(tester, _button('Enregistrement 2, Écouter'));
      expect([for (final p in players) p.on], [false, true]);
      await _tap(tester, findText('Ajouter un enregistrement'));
      expect([for (final p in players) p.on], [false, false]);
      await tester.tap(stop());
      await tester.pumpAndSettle();
      // Heard again from where it stopped.
      await _tap(tester, _button('Enregistrement 2, Écouter'));
      expect([for (final p in players) p.on], [false, true]);
      expect(players, hasLength(2));
    });

    testWidgets('ten recordings at most', (tester) async {
      await _open(tester, 'minister', recorder: _FakeRecorder());
      await speak(tester, maxRecordings);
      expect(find.byType(VoiceBar), findsNWidgets(maxRecordings));
      expect(findText('Ajouter un enregistrement'), findsNothing);
    });

    testWidgets('a narrow phone, large letters, in Arabic', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await _open(
        tester,
        'minister',
        size: const Size(360, 640),
        recorder: _FakeRecorder(),
      );
      await _tap(tester, findText('Instruction vocale').first);
      await _tap(tester, mic());
      app.c.read(localeProvider.notifier).set(const Locale('ar'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(_button('إيقاف التسجيل').first);
      await tester.pumpAndSettle();
      expect(find.byType(VoiceBar), findsOneWidget);
    });

    test('an instruction sent with one recording is still heard', () {
      final old = Instruction.fromMap('i', {
        'toPersonId': 'p',
        'toName': 'P',
        'createdAt': DateTime(2026),
        'voice': 'files/a',
        'voiceSeconds': 7,
      });
      expect(old.recordings, [(file: 'files/a', seconds: 7)]);
      expect(Instruction.fromMap('i', old.toMap()).recordings, old.recordings);
    });

    testWidgets('a refused microphone says so, and typing still works', (
      tester,
    ) async {
      await _open(tester, 'minister', recorder: _FakeRecorder(allowed: false));
      await _tap(tester, findText('Instruction vocale').first);
      await _tap(tester, mic());
      expect(find.textContaining("Le micro n'est pas autorisé"), findsWidgets);
      expect(find.byType(TextField), findsWidgets);
    });

    testWidgets('closing while recording lets the microphone go', (
      tester,
    ) async {
      final rec = _FakeRecorder();
      await _open(tester, 'minister', recorder: rec);
      await _tap(tester, findText('Instruction vocale').first);
      await _tap(tester, mic());
      await tester.tap(find.byType(SheetClose).last);
      await tester.pumpAndSettle();
      expect(rec.cancelled, isTrue);
    });

    test('the kind of recording is read from the file, not its name', () {
      Uint8List b(String s) => Uint8List.fromList(s.codeUnits);
      expect(soundMime(b('....ftypM4A ')), 'audio/mp4');
      expect(soundMime(b('OggS........')), 'audio/ogg');
      expect(soundMime(b('RIFF........')), 'audio/wav');
      expect(soundMime(b('')), 'audio/webm');
    });
  });

  group('Speeches', () {
    testWidgets('the writer sees what is missing and sends the PDF', (
      tester,
    ) async {
      final app = await _open(
        tester,
        'discours@demo.mr',
        file: (name: 'Accueil.pdf', bytes: _pdf),
      );
      app.go('/speeches');
      await tester.pumpAndSettle();
      expect(find.byType(SpeechesScreen), findsOneWidget);
      expect(findText('À préparer'), findsOneWidget);
      expect(findText('Prêts'), findsOneWidget);
      // Not the rest of the Minister's calendar.
      expect(find.byType(EventRow), findsNWidgets(2));
      await _tap(
        tester,
        findText('Accueil du ministre de la Culture du Sénégal'),
      );
      await _tap(tester, findText('Déposer le discours'));
      await _tap(tester, findText('Choisir le PDF'));
      expect(findText('Accueil.pdf'), findsOneWidget);
      await _tap(tester, findText('Envoyer').last);
      final list = app.c.read(speechesProvider(Office.minister)).value!;
      expect(list.where((s) => s.name == 'Accueil.pdf').single.number, 1);
      expect(app.c.read(missingSpeechesProvider), isEmpty);
    });

    testWidgets('a file that is not a PDF is refused, whatever its name', (
      tester,
    ) async {
      final app = await _open(
        tester,
        'discours@demo.mr',
        file: (name: 'faux.pdf', bytes: Uint8List.fromList('MZ..'.codeUnits)),
      );
      app.go('/speeches');
      await tester.pumpAndSettle();
      await _tap(
        tester,
        findText('Accueil du ministre de la Culture du Sénégal'),
      );
      await _tap(tester, findText('Déposer le discours'));
      await _tap(tester, findText('Choisir le PDF'));
      expect(findText('Choisissez un fichier PDF.'), findsOneWidget);
      final before = app.c.read(speechesProvider(Office.minister)).value!;
      await tester.tap(findText('Envoyer').last, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        app.c.read(speechesProvider(Office.minister)).value!,
        hasLength(before.length),
      );
    });

    testWidgets('protocol adds an event, and sees visits only as busy', (
      tester,
    ) async {
      final app = await _open(tester, 'protocole@demo.mr');
      app.go('/programme');
      await tester.pumpAndSettle();
      expect(find.byType(ProgrammeScreen), findsOneWidget);
      expect(find.byType(BusyRow), findsWidgets);
      final seen = app.c.read(upcomingEventsProvider(Office.minister)).value!;
      expect(
        seen.where((e) => e.title != null && e.kind == EventKind.visit),
        isEmpty,
      );
      await _tap(tester, findText('Ajouter un événement'));
      await tester.enterText(
        find.byType(TextField).first,
        'Visite de la bibliothèque de Ouadane',
      );
      await _tap(tester, findText('Urgente').first);
      await _tap(tester, findText('Enregistrer').last);
      final added = app.c
          .read(upcomingEventsProvider(Office.minister))
          .value!
          .singleWhere(
            (e) => e.title == 'Visite de la bibliothèque de Ouadane',
          );
      expect(added.urgent, isTrue);
      expect(added.kind, EventKind.mission);
      expect(added.editable, isTrue);
    });

    testWidgets('a director without any permission has neither page', (
      tester,
    ) async {
      final app = await _open(tester, 'directeur@demo.mr');
      for (final r in ['/speeches', '/programme']) {
        app.go(r);
        await tester.pumpAndSettle();
        expect(app.c.read(routerProvider).state.uri.path, isNot(r));
      }
    });
  });

  group('Reminders', () {
    Future<void> add(_App app, {bool urgent = false, int inMinutes = 10}) => app
        .c
        .read(agendaRepositoryProvider)
        .save(
          Appointment(
            id: '',
            hostId: 'minister',
            visitorName: 'Remise des prix',
            categoryId: '',
            start: app.now.add(Duration(minutes: inMinutes)),
            minutes: 30,
            kind: EventKind.ceremony,
            urgent: urgent,
            speechWanted: true,
          ),
        );

    testWidgets('ten minutes before: a card with a sound of its own', (
      tester,
    ) async {
      final app = await _open(tester, 'minister');
      expect(find.byType(ReminderCard), findsNothing);
      await add(app);
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsOneWidget);
      expect(findText('Dans 10 min'), findsOneWidget);
      // The speech is expected and nobody sent it.
      expect(findText('Discours manquant'), findsWidgets);
      expect(app.sounds.played.last, AlertType.protocol.sound);

      await tester.tap(findText('Compris'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsNothing);
      // Answered: the next minute does not bring it back.
      app.now = app.now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsNothing);
    });

    testWidgets('too early: nothing; « Rappeler dans 5 min » brings it back', (
      tester,
    ) async {
      final app = await _open(tester, 'minister');
      await add(app, inMinutes: 12);
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsNothing);
      app.now = app.now.add(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsOneWidget);
      await tester.tap(findText('Rappeler dans 5 min'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsNothing);
      for (var i = 0; i < 6; i++) {
        app.now = app.now.add(const Duration(minutes: 1));
        await tester.pump(const Duration(minutes: 1));
      }
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsOneWidget);
    });

    testWidgets('an urgent one uses the urgent sound; silent stays silent', (
      tester,
    ) async {
      final app = await _open(tester, 'minister');
      await app.c
          .read(soundServiceProvider)
          .choose(AlertType.urgent, 'marimba');
      await tester.pumpAndSettle();
      await add(app, urgent: true);
      await tester.pumpAndSettle();
      expect(app.sounds.played.last, 'marimba');

      await app.c
          .read(soundServiceProvider)
          .choose(AlertType.protocol, silentSound);
      await tester.pumpAndSettle();
      final before = app.sounds.played.length;
      await add(app, inMinutes: 9);
      await tester.pumpAndSettle();
      expect(find.byType(ReminderCard), findsNWidgets(2));
      expect(app.sounds.played.length, before);
    });
  });

  testWidgets('sounds: each alert has its own, played when chosen', (
    tester,
  ) async {
    final app = await _open(tester, 'minister');
    app.go('/notifications');
    await tester.pumpAndSettle();
    await _tap(tester, findText('Sons des alertes').first);
    await _tap(tester, findText('Rappel de réunion'));
    await _tap(tester, findText('Marimba').first);
    expect(app.sounds.played.last, 'marimba');
    expect(app.c.read(soundsProvider)[AlertType.meeting], 'marimba');
    expect(
      app.c.read(soundsProvider)[AlertType.urgent],
      AlertType.urgent.sound,
    );
  });

  testWidgets('news on a narrow phone, in large letters: the sounds and '
      '« Tout lu » both fit', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await _open(tester, 'minister', size: const Size(360, 740));
    await app.c
        .read(noticeRepositoryProvider)
        .add(
          Notice(
            id: '',
            kind: NoticeKind.added,
            audience: Role.minister,
            createdAt: app.now,
            visitorName: 'Ould Ahmed',
            from: app.now,
          ),
        );
    app.go('/notifications');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(findText('Sons des alertes'), findsOneWidget);
    expect(findText('Tout lu'), findsOneWidget);
  });

  testWidgets('an alert swiped a little opens its red button, far it goes, '
      '« Rétablir » brings it back, and all go at once', (tester) async {
    final app = await _open(
      tester,
      'secretariat@demo.mr',
      size: const Size(360, 740),
    );
    app.go('/notifications');
    await tester.pumpAndSettle();
    final rows = find.byType(SwipeRow);
    final n = rows.evaluate().length;
    expect(n, greaterThan(2));

    await tester.drag(rows.first, const Offset(-90, 0));
    await tester.pumpAndSettle();
    expect(findText('Supprimer'), findsOneWidget);
    // Elsewhere: it closes, nothing is lost.
    await tester.tapAt(const Offset(180, 725));
    await tester.pumpAndSettle();
    expect(findText('Supprimer'), findsNothing);
    expect(rows, findsNWidgets(n));

    await tester.drag(rows.first, const Offset(-90, 0));
    await tester.pumpAndSettle();
    await tester.tap(findText('Supprimer'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(rows, findsNWidgets(n - 1));
    await tester.tap(findText('Rétablir'));
    await tester.pumpAndSettle();
    expect(rows, findsNWidgets(n));

    await tester.drag(rows.first, const Offset(-280, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(rows, findsNWidgets(n - 1));
    await tester.tap(findText('Tout supprimer'));
    await tester.pumpAndSettle();
    expect(rows, findsNothing);
    expect(findText('Tout est à jour'), findsOneWidget);
    // The requests themselves still wait on their page.
    expect(app.c.read(pendingAudiencesProvider), isNotEmpty);
    await tester.pump(const Duration(seconds: 8));
    expect(findText('Rétablir'), findsNothing);
  });

  testWidgets('the super-admin entrusts speeches to a named person', (
    tester,
  ) async {
    final app = await _open(tester, 'admin@demo.mr');
    final p = DemoData.people.firstWhere((p) => p.id == 'p-sb');
    await app.c.read(speechServiceProvider).saveGrants(p, {
      const Grant(Permission.speeches, Office.sg),
    });
    expect(await app.c.read(grantRepositoryProvider).watchMine(p.id).first, {
      const Grant(Permission.speeches, Office.sg),
    });
  });
}
