import 'package:material_ui/material_ui.dart';

/// When the language changes, a field that is showing an error checks itself
/// again, so its message comes back in the new language instead of staying
/// in the old one. Fields without an error are left alone (no new red text
/// on a form the person has not submitted).
class RelocalizeFormErrors extends StatefulWidget {
  const RelocalizeFormErrors({super.key, required this.child});
  final Widget child;

  @override
  State<RelocalizeFormErrors> createState() => _RelocalizeFormErrorsState();
}

class _RelocalizeFormErrorsState extends State<RelocalizeFormErrors> {
  Locale? _locale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_locale != null && locale != _locale) {
      // After the rebuild, so validators read the new translations.
      WidgetsBinding.instance.addPostFrameCallback((_) => _revalidate());
    }
    _locale = locale;
  }

  void _revalidate() {
    if (!mounted) return;
    // Covers forms in dialogs and sheets too: they live in the navigator's
    // overlay, which is under this widget.
    void visit(Element e) {
      if (e is StatefulElement) {
        final s = e.state;
        if (s is FormFieldState && s.hasError) s.validate();
      }
      e.visitChildren(visit);
    }

    context.visitChildElements(visit);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
