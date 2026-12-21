import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// One choice of a [Segmented] control.
class Segment<T> {
  const Segment(
    this.value,
    this.label, {
    this.icon,
    this.fontFamily,
    this.short,
  });

  final T value;
  final String label;

  /// Shown instead of [label] where room is short (« FR »); the full
  /// label stays for screen readers and the tooltip.
  final String? short;
  final IconData? icon;
  final String? fontFamily;
}

/// The one segmented control of the app, like Apple's: a soft track with
/// the chosen segment lifted as a white box (a dark box at night).
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.value,
    required this.segments,
    required this.onChanged,
    this.iconsOnly = false,
    this.height = 48,
  });

  final T value;
  final List<Segment<T>> segments;
  final ValueChanged<T> onChanged;

  /// Icons only (narrow places); the label stays as a tooltip and for
  /// screen readers.
  final bool iconsOnly;
  final double height;

  @override
  Widget build(BuildContext context) {
    // The track has no padding: each segment's tap area is the full
    // height (48 px), and its lifted box is inset inside it.
    return Container(
      decoration: BoxDecoration(
        color: Palette.inner,
        borderRadius: BorderRadius.circular(Radii.button + 1),
        border: Border.all(color: Palette.border),
      ),
      child: Row(
        children: [
          for (final s in segments)
            Expanded(child: _segment(context, s, s.value == value)),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, Segment<T> s, bool on) {
    final color = on ? Palette.text : Palette.muted;
    return Semantics(
      button: true,
      selected: on,
      label: s.label,
      child: Tooltip(
        message: iconsOnly || s.short != null ? s.label : '',
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.button),
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            onChanged(s.value);
          },
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              height: height - 6,
              padding: EdgeInsets.symmetric(
                horizontal: iconsOnly || s.short != null ? Space.xs : Space.s,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.button - 2),
                color: on ? Palette.card : Colors.transparent,
                boxShadow: on ? Elevation.card : null,
              ),
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (s.icon != null) Icon(s.icon, size: 16, color: color),
                      if (s.icon != null && !iconsOnly)
                        const SizedBox(width: Space.xs),
                      if (!iconsOnly || s.icon == null)
                        Text(
                          s.short ?? s.label,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: s.fontFamily,
                            fontSize: 14,
                            fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                            color: color,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
