import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/core/frame_meter.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart';

void main() {
  testWidgets('five taps on the version show and hide the smoothness meter', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FrameMeter(
          child: Scaffold(body: Center(child: BuildTag())),
        ),
      ),
    );
    expect(find.textContaining('img/s'), findsNothing);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.textContaining('Version'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('img/s'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.textContaining('Version'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('img/s'), findsNothing);
  });
}
