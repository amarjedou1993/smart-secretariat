import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_secretariat/core/frame_meter.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart';

void main() {
  testWidgets(
    'five taps on the title of the menu show and hide the smoothness meter',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: FrameMeter(
            child: Scaffold(
              body: Center(child: MeterTap(child: Text('Menu'))),
            ),
          ),
        ),
      );
      expect(find.textContaining('img/s'), findsNothing);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Menu'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('img/s'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Menu'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('img/s'), findsNothing);
    },
  );
}
