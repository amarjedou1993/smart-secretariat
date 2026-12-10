import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:smart_secretariat/app/app.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/router.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/core/announcer.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';

void main() {
  testWidgets(
    'a list that cannot be read says so and retries, never "nothing"',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = FakeAuthRepository();
      await auth.signInWithPin(DemoData.ministerProfile, '1234');
      var fail = true;
      var reads = 0;
      final container = ProviderContainer(
        overrides: [
          surfaceProvider.overrideWithValue(Surface.dashboard),
          authRepositoryProvider.overrideWithValue(auth),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10)),
          announcerProvider.overrideWithValue(SilentAnnouncer()),
          instructionsProvider.overrideWith((ref) {
            reads++;
            return fail
                ? Stream<List<Instruction>>.error(StateError('refused'))
                : Stream.value(const <Instruction>[]);
          }),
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
      container.read(routerProvider).go('/instructions');
      await tester.pumpAndSettle();

      expect(find.text('Impossible de charger ces données'), findsOneWidget);
      fail = false;
      final before = reads;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(reads, greaterThan(before));
      expect(find.text('Impossible de charger ces données'), findsNothing);
    },
  );
}
