import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/widgets/animated_items.dart';

Widget _host(List<String> ids, {bool still = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Scaffold(
      body: AnimatedItems(
        gap: 8,
        children: [
          for (final id in ids)
            SizedBox(key: ValueKey(id), height: 40, child: Text(id)),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets('a leaving item folds away, then is gone', (t) async {
    await t.pumpWidget(_host(['a', 'b', 'c']));
    await t.pumpWidget(_host(['a', 'c']));
    await t.pump(const Duration(milliseconds: 80));
    expect(find.text('b'), findsOneWidget);
    // Kept in its place while it folds.
    expect(
      t.getTopLeft(find.text('b')).dy,
      lessThan(t.getTopLeft(find.text('c')).dy),
    );
    await t.pumpAndSettle();
    expect(find.text('b'), findsNothing);
    expect(find.text('c'), findsOneWidget);
  });

  testWidgets('a new item unfolds in order', (t) async {
    await t.pumpWidget(_host(['a', 'c']));
    await t.pumpWidget(_host(['a', 'b', 'c']));
    await t.pump(const Duration(milliseconds: 60));
    final mid = t.getSize(find.byKey(const ValueKey('b')).last).height;
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.text('b')).dy,
      lessThan(t.getTopLeft(find.text('c')).dy),
    );
    expect(mid, 40); // the child keeps its size; its slot grows around it.
  });

  testWidgets('reduced motion drops at once', (t) async {
    await t.pumpWidget(_host(['a', 'b'], still: true));
    await t.pumpWidget(_host(['a'], still: true));
    await t.pump();
    expect(find.text('b'), findsNothing);
  });
}
