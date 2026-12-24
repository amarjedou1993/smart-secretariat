import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/spoken/button.dart';
import 'package:smart_secretariat/features/spoken/ear.dart';

import 'helpers.dart';

/// Hears what the test says.
class _Ear implements Ear {
  EarEvents? on;

  @override
  Future<void> listen(EarEvents events) async => on = events;
  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async => on = null;
}

Future<(ProviderContainer, _Ear)> _pump(
  WidgetTester tester, {
  Size size = const Size(360, 800),
  Role role = Role.minister,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  if (role == Role.minister) {
    auth.profile = DemoData.ministerProfile;
    await auth.signInWithPin(DemoData.ministerProfile, '1234');
  } else {
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
  }
  final ear = _Ear();
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
      announcerProvider.overrideWithValue(SilentAnnouncer()),
      earProvider.overrideWithValue(ear),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SmartSecretariatApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (container, ear);
}

/// Opens the panel, which hears [say].
Future<void> _speak(WidgetTester tester, _Ear ear, String say) async {
  await tester.tapAt(tester.getCenter(_round));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  expect(findText('Je vous écoute'), findsOneWidget);
  ear.on!.onEnd([say]);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Finder get _round => find.descendant(
  of: find.byType(SpokenButton),
  matching: find.bySemanticsLabel('Parler'),
);

void main() {
  testWidgets('only the Minister and the SG have the button', (tester) async {
    await _pump(tester, role: Role.secretariat);
    expect(find.byType(SpokenButton), findsNothing);
  });

  testWidgets('a question is answered in the panel', (tester) async {
    final (container, ear) = await _pump(tester);
    await _speak(tester, ear, 'Qui attend ?');
    final waiting = container.read(waitingVisitsProvider);
    expect(waiting, isNotEmpty);
    expect(findText('${waiting.length} personnes attendent'), findsOneWidget);
    expect(findText(waiting.first.visitorName), findsWidgets);
    await tester.tap(findText('Ouvrir'));
    await tester.pumpAndSettle();
    expect(findText("Je vous écoute"), findsNothing);
  });

  testWidgets('a simple order starts by itself after three seconds', (
    tester,
  ) async {
    final (container, ear) = await _pump(tester);
    final first = container.read(waitingVisitsProvider).first;
    await _speak(tester, ear, 'Fais entrer le visiteur');
    expect(findText('Maintenant'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(container.read(waitingVisitsProvider).first.id, first.id);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      findText('Le secrétariat fait entrer ${first.visitorName}'),
      findsOneWidget,
    );
    expect(
      container.read(waitingVisitsProvider).any((v) => v.id == first.id),
      isFalse,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(findText('« Fais entrer le visiteur »'), findsNothing);
  });

  testWidgets('cancelled in time, nothing happens', (tester) async {
    final (container, ear) = await _pump(tester);
    final before = container.read(waitingVisitsProvider).length;
    await _speak(tester, ear, 'Fais entrer le visiteur');
    await tester.tap(findText('Annuler'));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(container.read(waitingVisitsProvider).length, before);
  });

  testWidgets('an important order waits for « Confirmer »', (tester) async {
    final (_, ear) = await _pump(tester);
    await _speak(
      tester,
      ear,
      'Ajoute un rendez-vous avec le Wali demain à 10 heures',
    );
    await tester.pump(const Duration(seconds: 6));
    expect(findText('Confirmer'), findsOneWidget);
    await tester.tap(findText('Modifier'));
    await tester.pumpAndSettle();
    // The form goes on with what was said.
    expect(findText('Wali'), findsOneWidget);
  });

  testWidgets('without a microphone one can write', (tester) async {
    final (_, ear) = await _pump(tester);
    await tester.tapAt(tester.getCenter(_round));
    await tester.pump(const Duration(milliseconds: 600));
    ear.on!.onFail(Deaf.refused);
    await tester.pump(const Duration(milliseconds: 400));
    expect(findText("Le micro n'est pas autorisé"), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Qui attend ?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('personnes attendent'), findsOneWidget);
  });

  testWidgets('dragged, it stays at the edge; near its place, it goes back', (
    tester,
  ) async {
    final (container, _) = await _pump(tester);
    final home = tester.getCenter(_round);
    Future<void> drag(Offset by) async {
      final g = await tester.startGesture(tester.getCenter(_round));
      for (var i = 0; i < 10; i++) {
        await g.moveBy(by / 10);
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
    }

    await drag(const Offset(-220, -400));
    expect(container.read(spokenSpotProvider)?.left, isTrue);
    expect(tester.getTopLeft(_round).dx, 16);
    expect(findText('Je vous écoute'), findsNothing);
    await drag(home - tester.getCenter(_round) + const Offset(-10, -20));
    expect(container.read(spokenSpotProvider), isNull);
    expect(tester.getCenter(_round), home);
  });

  for (final size in const [Size(780, 360), Size(820, 1180), Size(1366, 860)]) {
    testWidgets('fits in ${size.width.round()} x ${size.height.round()}', (
      tester,
    ) async {
      final (_, ear) = await _pump(tester, size: size);
      for (final say in [
        'Appelle le Secrétaire général',
        'Qui attend ?',
        'Aide',
        'bla bla',
      ]) {
        await _speak(tester, ear, say);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Fermer'));
        await tester.pumpAndSettle();
      }
    });
  }
}
