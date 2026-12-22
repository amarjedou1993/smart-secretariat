import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/widgets/app_shell.dart'
    show PrincipalNavPref;
import 'package:material_ui/material_ui.dart';

/// A filter of the directory: its name, then how many it holds.
Finder findFilter(String name) => find.byWidgetPredicate((w) {
  if (w is! Row || w.mainAxisSize != MainAxisSize.min) return false;
  final first = w.children.firstOrNull;
  return first is Text && first.data == name;
});

/// Like find.text, but ignores the invisible direction isolates the app puts
/// around names and notes typed by people (see isolate() in ui.dart).
Finder findText(String text, {bool skipOffstage = true}) =>
    find.byWidgetPredicate((w) {
      String? data;
      if (w is Text) data = w.data ?? w.textSpan?.toPlainText();
      if (w is EditableText) data = w.controller.text;
      if (data == null) return false;
      return data.replaceAll(RegExp('[\\u2068\\u2069]'), '') == text;
    }, skipOffstage: skipOffstage);

/// The minister or SG with « Tout afficher » on: every page in the menu,
/// as before the simple mode. Call before pumping the app.
void showAllPages() {
  PrincipalNavPref.full = true;
  addTearDown(() => PrincipalNavPref.full = false);
}
