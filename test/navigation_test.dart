import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart';
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/features/agenda/agenda_screen.dart';
import 'package:smart_secretariat/features/auth/login_screen.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/staff/instructions_screen.dart';
import 'package:smart_secretariat/features/notifications/notification_center.dart';

import 'helpers.dart';

Future<ProviderContainer> _start(
  WidgetTester tester,
  FakeAuthRepository auth, {
  Size size = const Size(1440, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      surfaceProvider.overrideWithValue(Surface.dashboard),
      authRepositoryProvider.overrideWithValue(auth),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10, 47)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SmartSecretariatApp(),
    ),
  );
  return container;
}

void main() {
  testWidgets('reload on a page: no login flash, the same page comes back', (
    tester,
  ) async {
    // The browser address after a reload.
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/agenda';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    auth.restoreLater(const Duration(milliseconds: 900));

    await _start(tester, auth);
    // Frame by frame while the session is restored: never the login page.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LoginScreen), findsNothing, reason: 'frame $i');
    }
    await tester.pumpAndSettle();
    expect(find.byType(AgendaScreen), findsOneWidget);
  });

  testWidgets('no saved session: the login page, without a detour', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await _start(tester, auth);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('phone menu: switching language relabels every link', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    await _start(tester, auth, size: const Size(390, 844));
    await tester.pumpAndSettle();
    await tester.tap(findText('Menu'));
    await tester.pumpAndSettle();
    expect(findText('Annuaire'), findsOneWidget);
    // Five taps on the title name the running build, five more hide it.
    for (final shown in [true, false]) {
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byType(MeterTap).last);
      }
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.textContaining('Version dev'),
        shown ? findsOneWidget : findsNothing,
      );
    }
    // The language switch sits at the end of the menu: scroll to it.
    await tester.ensureVisible(findText('العربية'));
    await tester.pumpAndSettle();
    await tester.tap(findText('العربية'));
    await tester.pumpAndSettle();
    expect(findText('Annuaire'), findsNothing);
    expect(findText('الدليل'), findsOneWidget);
    // The tab and the title of the open menu.
    expect(findText('القائمة'), findsNWidgets(2));
  });

  testWidgets('phone: a line opens the person sheet, a fling closes it', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final container = await _start(tester, auth, size: const Size(390, 844));
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/directory');
    await tester.pumpAndSettle();
    await tester.tap(findText('Ahmed Salem Ould Mohamed').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(findText('Bureau 201'), findsOneWidget);
    await tester.fling(findText('Bureau 201'), const Offset(0, 400), 1500);
    await tester.pumpAndSettle();
    expect(findText('Bureau 201'), findsNothing);
  });

  testWidgets('home: tapping an appointment opens that appointment', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final container = await _start(tester, auth);
    await tester.pumpAndSettle();
    final now = DateTime(2026, 12, 7, 10, 47);
    final next =
        (container.read(todayAgendaProvider).value ?? const <Appointment>[])
            .where(
              (a) =>
                  a.status == AppointmentStatus.scheduled &&
                  a.start.add(Duration(minutes: a.minutes)).isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
    expect(next, isNotEmpty);
    final name = findText(next.first.visitorName).first;
    await tester.ensureVisible(name);
    await tester.pumpAndSettle();
    await tester.tap(name);
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentDetails), findsOneWidget);
    expect(container.read(routerProvider).state.uri.path, '/');
  });

  testWidgets('phone: swiping a visitor admits them', (tester) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final container = await _start(tester, auth, size: const Size(390, 844));
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/visitors');
    await tester.pumpAndSettle();
    final second = findText('Khadijetou Mint Saleck');
    expect(second, findsOneWidget);
    await tester.drag(second, const Offset(320, 0));
    // The "with the minister" card keeps a live animation: pump, not settle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final queue = container.read(todayVisitsProvider).value!;
    expect(
      queue.firstWhere((v) => v.visitorName == 'Khadijetou Mint Saleck').status,
      isNot(VisitStatus.waiting),
    );
  });

  testWidgets('phone: swiping a new instruction acknowledges it', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('directeur@demo.mr', 'demo1234');
    final container = await _start(tester, auth, size: const Size(390, 844));
    await tester.pumpAndSettle();
    final card = find.byType(InstructionCard);
    await tester.dragUntilVisible(
      card,
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    await tester.drag(card.first, const Offset(320, 0));
    await tester.pumpAndSettle();
    final mine = container.read(myInstructionsProvider).value!;
    expect(mine.first.status, InstructionStatus.acknowledged);
  });

  testWidgets('phone: the line of a visitor opens the full visitor', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final container = await _start(tester, auth, size: const Size(390, 844));
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/visitors');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final card = findText('Khadijetou Mint Saleck');
    await tester.tap(card);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Landed: the full visitor, with every action.
    expect(findText('Invitation au vernissage'), findsWidgets);
    expect(findText('Donner un rendez-vous'), findsOneWidget);
  });

  testWidgets('bell: a panel, not a window; a tap goes to the request', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final container = await _start(tester, auth);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // One barrier per navigator (the app's and the page frame's).
    final barriers = find.byType(ModalBarrier).evaluate().length;
    await tester.tap(find.byType(NoticeBell).first);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final request = findText('Ahmed Salem Ould Mohamed demande une audience');
    expect(request, findsOneWidget);
    // The page under it stays: no modal route was pushed.
    expect(find.byType(ModalBarrier), findsNWidgets(barriers));
    await tester.tap(request);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(container.read(routerProvider).state.uri.toString(), '/audiences');
    expect(request, findsNothing);
  });

  testWidgets('phone bell opens the notifications over the page', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signInWithEmail('secretariat@demo.mr', 'demo1234');
    final container = await _start(tester, auth, size: const Size(390, 844));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byType(NoticeBell).first);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(container.read(routerProvider).state.uri.toString(), '/');
    expect(
      findText('Ahmed Salem Ould Mohamed demande une audience'),
      findsOneWidget,
    );
  });

  testWidgets('phone: an arrival banner never blocks the page', (tester) async {
    final auth = FakeAuthRepository();
    auth.profile = DemoData.ministerProfile;
    await auth.signInWithPin(DemoData.ministerProfile, '1234');
    final container = await _start(tester, auth, size: const Size(390, 844));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (final name in ['Visiteur Un', 'Visiteur Deux']) {
      await container
          .read(receptionProvider)
          .registerVisit(visitorName: name, categoryId: 'citizen');
    }
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // One banner at a time on a phone.
    expect(find.textContaining('Visiteur Deux'), findsWidgets);
    expect(find.textContaining('Visiteur Un'), findsNothing);
    expect(find.byType(Dismissible), findsWidgets);
    // A swipe up on it puts it away.
    await tester.fling(
      find.textContaining('Visiteur Deux').first,
      const Offset(0, -300),
      1500,
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Visiteur Deux'), findsNothing);
  });
}
