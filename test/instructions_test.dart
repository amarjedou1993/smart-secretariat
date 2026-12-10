import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/core/theme/phosphor.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/staff/instructions_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<(ProviderContainer, SilentAnnouncer)> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn, {
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final announcer = SilentAnnouncer();
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => _clock),
      announcerProvider.overrideWithValue(announcer),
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
  return (container, announcer);
}

Future<void> _director(FakeAuthRepository a) =>
    a.signInWithEmail('directeur@demo.mr', 'demo1234');

Future<void> _minister(FakeAuthRepository a) =>
    a.signInWithPin(DemoData.ministerProfile, '1234');

void main() {
  testWidgets('the minister follows instructions and sends a new one', (
    tester,
  ) async {
    showAllPages();
    final (container, _) = await _pump(tester, _minister);
    // The sidebar opens the page (scrolled into view: it grew with Appels).
    await tester.ensureVisible(
      findText('Instructions', skipOffstage: false).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(findText('Instructions').first);
    await tester.pumpAndSettle();
    expect(find.byType(InstructionsScreen), findsOneWidget);
    expect(find.byType(InstructionCard), findsWidgets);

    // The back arrow returns to the previous screen, then comes back.
    await tester.tap(find.byIcon(PhosphorIconsBold.arrowLeft));
    await tester.pumpAndSettle();
    expect(find.byType(InstructionsScreen), findsNothing);
    expect(find.byIcon(PhosphorIconsBold.arrowLeft), findsNothing);
    await tester.ensureVisible(
      findText('Instructions', skipOffstage: false).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(findText('Instructions').first);
    await tester.pumpAndSettle();

    final sb = DemoData.people.firstWhere((p) => p.id == 'p-sb');
    await container
        .read(staffServiceProvider)
        .sendInstruction(
          to: [sb],
          title: 'Inventaire des manuscrits de Chinguetti',
          priority: InstructionPriority.high,
        );
    await tester.pumpAndSettle();
    final all = container.read(instructionsProvider).value!;
    final sent = all.firstWhere((i) => i.title.startsWith('Inventaire'));
    expect(sent.status, InstructionStatus.sent);
    expect(sent.toPersonId, 'p-sb');
    expect(
      find.textContaining('Inventaire des manuscrits de Chinguetti'),
      findsOneWidget,
    );
  });

  testWidgets('a director is alerted, acknowledges and reports done', (
    tester,
  ) async {
    final (container, announcer) = await _pump(tester, _director);
    expect(findText('Mes instructions', skipOffstage: false), findsWidgets);

    // A new instruction arrives while the director is signed in.
    await container.read(instructionRepositoryProvider).send([
      Instruction(
        id: 'ins-new',
        groupId: 'g-new',
        title: 'Note sur la saison culturelle',
        toPersonId: 'p-sb',
        toName: 'Sidi Mohamed Ould Brahim',
        fromName: 'Monsieur le Ministre',
        priority: InstructionPriority.urgent,
        createdAt: _clock,
        status: InstructionStatus.sent,
      ),
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      findText('Nouvelle instruction du Ministre'.toUpperCase()),
      findsOneWidget,
    );
    expect(announcer.chimes, greaterThan(0));
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();

    final svc = container.read(staffServiceProvider);
    Instruction mine() => container
        .read(myInstructionsProvider)
        .value!
        .firstWhere((i) => i.groupId == 'g-new');
    await svc.report(mine(), InstructionStatus.acknowledged);
    await tester.pumpAndSettle();
    expect(mine().status, InstructionStatus.acknowledged);
    await svc.report(mine(), InstructionStatus.done, note: 'Note remise.');
    await tester.pumpAndSettle();
    expect(mine().status, InstructionStatus.done);
    expect(mine().progressNote, 'Note remise.');
  });

  testWidgets('the minister validates or sends back a finished instruction', (
    tester,
  ) async {
    final (container, _) = await _pump(tester, _minister);
    final svc = container.read(staffServiceProvider);
    Instruction get(String id) => container
        .read(instructionsProvider)
        .value!
        .firstWhere((i) => i.id == id);
    expect(get('ins-d3').status, InstructionStatus.done);
    await svc.sendBack(get('ins-d3'), 'Ajoutez le budget.');
    await tester.pumpAndSettle();
    expect(get('ins-d3').status, InstructionStatus.inProgress);
    expect(get('ins-d3').reviewNote, 'Ajoutez le budget.');
    await svc.report(get('ins-d3'), InstructionStatus.done);
    await svc.validate(get('ins-d3'));
    await tester.pumpAndSettle();
    expect(get('ins-d3').status, InstructionStatus.validated);
    expect(get('ins-d3').isOpen, isFalse);
  });
}
