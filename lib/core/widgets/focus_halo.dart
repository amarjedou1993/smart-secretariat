import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// A soft ring that fades in around a field while it has focus, as on
/// Apple's and Airbnb's forms. Purely visual: focus stays with the field.
class FocusHalo extends StatefulWidget {
  const FocusHalo({super.key, required this.child});
  final Widget child;

  @override
  State<FocusHalo> createState() => _FocusHaloState();
}

class _FocusHaloState extends State<FocusHalo> {
  bool _on = false;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (v) => setState(() => _on = v),
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.field + 2),
          boxShadow: [
            BoxShadow(
              color: Palette.ink.withValues(alpha: _on ? .10 : 0),
              spreadRadius: _on ? 4 : 0,
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}
