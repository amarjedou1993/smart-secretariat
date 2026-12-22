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
    // height (48 px). One lifted thumb slides under the chosen segment,
    // the way iOS segmented controls move (a fade when motion is reduced).
    final index = segments.indexWhere((s) => s.value == value);
    final still = MediaQuery.disableAnimationsOf(context);
    return Container(
      decoration: BoxDecoration(
        // Apple's segmented control: a grey track one step off the page,
        // and a thumb lighter than it by day and by night.
        color: Scheme.current.isDark ? Palette.inner : Palette.innerHigh,
        borderRadius: BorderRadius.circular(Radii.button + 1),
        border: Border.all(color: Palette.border),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / segments.length;
          return Stack(
            children: [
              if (index >= 0 && box.maxWidth.isFinite)
                AnimatedPositionedDirectional(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  start: index * w + 3,
                  top: 3,
                  width: w - 6,
                  height: height - 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.button - 2),
                      color: Scheme.current.isDark
                          ? Palette.thumb
                          : Palette.card,
                      boxShadow: Elevation.card,
                    ),
                  ),
                ),
              Row(
                children: [
                  for (final s in segments)
                    Expanded(child: _segment(context, s, s.value == value)),
                ],
              ),
            ],
          );
        },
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
            child: Container(
              height: height - 6,
              padding: EdgeInsets.symmetric(
                horizontal: iconsOnly || s.short != null ? Space.xs : Space.s,
              ),
              alignment: Alignment.center,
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
