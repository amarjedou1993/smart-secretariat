import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/brief.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/weekly_report.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/folders/folders_screen.dart';

import 'helpers.dart';

final _clock = DateTime(2026, 12, 7, 10, 47);

Future<(ProviderContainer, SilentAnnouncer)> _pump(
  WidgetTester tester,
  Future<void> Function(FakeAuthRepository) signIn, {
  Size size = const Size(1440, 900),
  DateTime? at,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = FakeAuthRepository();
  await signIn(auth);
  final announcer = SilentAnnouncer();
  final when = at ?? _clock;
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => when),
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

Future<void> _minister(FakeAuthRepository a) =>
    a.signInWithPin(DemoData.ministerProfile, '1234');
Future<void> _secretariat(FakeAuthRepository a) =>
    a.signInWithEmail('secretariat@demo.mr', 'demo1234');
Future<void> _director(FakeAuthRepository a) =>
    a.signInWithEmail('directeur@demo.mr', 'demo1234');

Future<SignFolder> _folder(ProviderContainer c, String id) async =>
    (await c.read(folderRepositoryProvider).watchAll().first).firstWhere(
      (f) => f.id == id,
    );

void main() {
  test('the most pressing folder comes first', () {
    SignFolder f(String id, FolderPriority p, {DateTime? due, int ago = 0}) =>
        SignFolder(
          id: id,
          subject: id,
          fromDirectorateId: 'arts',
          fromNameFr: 'Arts',
          fromNameAr: 'الفنون',
          priority: p,
          dueAt: due,
          receivedAt: _clock.subtract(Duration(hours: ago)),
          receivedBy: 'x',
        );
    final list = [
      f('normal-old', FolderPriority.normal, ago: 80),
      f('urgent', FolderPriority.urgent, ago: 1),
      f('very', FolderPriority.veryUrgent),
      f('urgent-due', FolderPriority.urgent, due: _clock, ago: 1),
    ]..sort(compareFolders);
    expect(list.map((e) => e.id), [
      'very',
      'urgent-due',
      'urgent',
      'normal-old',
    ]);
  });

  test('the brief and the weekly report count the folders', () {
    final folders = [
      for (final f in DemoData.folders(_clock))
        if (f.hostId == 'minister') f,
    ];
    final brief = buildBrief(
      now: _clock,
      agenda: const [],
      categories: const {},
      meetings: const [],
      audiences: const [],
      instructions: const [],
      folders: folders,
    );
    expect(brief.folders, hasLength(5));
    expect(brief.folders.first.priority, FolderPriority.veryUrgent);
    expect(brief.veryUrgentFolders, 1);
    expect(brief.calm, isFalse);

    final week = buildWeeklyStats(
      now: _clock,
      agenda: const [],
      upcoming: const [],
      categories: const {},
      visits: const [],
      meetings: const [],
      instructions: const [],
      audiences: const [],
      summons: const [],
      folders: folders,
    );
    expect(week.foldersReceived, greaterThan(0));
    expect(week.oldFolders.every((f) => f.isWaiting), isTrue);
  });

  testWidgets('the minister signs a folder, and can take it back', (
    tester,
  ) async {
    final (c, _) = await _pump(tester, _minister);
    c.read(routerProvider).go('/folders');
    await tester.pumpAndSettle();
    expect(find.byType(FoldersScreen), findsOneWidget);
    expect(
      findText('Convention de restauration des manuscrits de Chinguetti'),
      findsWidgets, // in the list and in the detail pane
    );
    await tester.tap(findText('Marquer signé').first);
    await tester.pumpAndSettle();
    expect((await _folder(c, 'fol-d1')).status, FolderStatus.signed);
    await tester.tap(findText('Rétablir'));
    await tester.pumpAndSettle();
    expect((await _folder(c, 'fol-d1')).status, FolderStatus.waiting);

    // « Apportez-le moi » flags it for the secretariat.
    await tester.ensureVisible(findText('Apportez-le moi').first);
    await tester.pumpAndSettle();
    await tester.tap(findText('Apportez-le moi').first);
    await tester.pumpAndSettle();
    expect((await _folder(c, 'fol-d1')).isWanted, isTrue);
  });

  testWidgets('a very urgent folder is spoken on the minister\'s tablet', (
    tester,
  ) async {
    final (c, announcer) = await _pump(tester, _minister);
    final now = c.read(clockProvider)();
    await c
        .read(folderRepositoryProvider)
        .save(
          SignFolder(
            id: 'fol-new',
            subject: 'Décret de nomination',
            fromDirectorateId: 'arts',
            fromNameFr: 'Direction des Arts',
            fromNameAr: 'مديرية الفنون',
            priority: FolderPriority.veryUrgent,
            receivedAt: now,
            receivedBy: 'secretariat',
          ),
        );
    await tester.pump(const Duration(milliseconds: 500));
    expect(announcer.spoken.last, 'fr:folder_very_urgent');
    expect(findText('PARAPHEUR TRÈS URGENT'), findsOneWidget);
    await tester.pump(const Duration(seconds: 41));
    await tester.pumpAndSettle();
  });

  testWidgets('the secretariat form names what is missing', (tester) async {
    final (c, _) = await _pump(tester, _secretariat);
    c.read(routerProvider).go('/folders');
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer un parapheur'));
    await tester.pumpAndSettle();
    await tester.tap(findText('Enregistrer').last);
    await tester.pumpAndSettle();
    expect(findText("Indiquez l'objet du parapheur"), findsOneWidget);
    expect(findText("Choisissez la direction qui l'envoie"), findsOneWidget);
  });

  testWidgets('a director follows their folders in Mon espace', (tester) async {
    final (c, _) = await _pump(tester, _director);
    c.read(routerProvider).go('/');
    await tester.pumpAndSettle();
    expect(find.byType(MyFolders, skipOffstage: false), findsOneWidget);
    expect(
      findText(
        'Convention de restauration des manuscrits de Chinguetti',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });
}
