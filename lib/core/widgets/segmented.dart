import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'modal.dart' show isPhoneWidth;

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
    this.height,
  });

  final T value;
  final List<Segment<T>> segments;
  final ValueChanged<T> onChanged;

  /// Icons only (narrow places); the label stays as a tooltip and for
  /// screen readers.
  final bool iconsOnly;
  final double? height;

  /// With its hairline, as on the web.
  static const _height = 48.0;

  @override
  Widget build(BuildContext context) {
    final height = this.height ?? _height;
    // The track has no padding: each segment's tap area is the full
    // height (48 px). One lifted thumb slides under the chosen segment,
    // the way iOS segmented controls move (a fade when motion is reduced).
    final index = segments.indexWhere((s) => s.value == value);
    final still = MediaQuery.disableAnimationsOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        // Apple's segmented control: a white capsule with a hairline, and a
        // grey capsule under the chosen word.
        color: Palette.floating,
        borderRadius: BorderRadius.circular(Radii.chip),
        border: Border.all(color: Palette.edge),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - 8) / segments.length;
          final (size, icons, tight) = _fit(context, w);
          return Stack(
            children: [
              if (index >= 0 && box.maxWidth.isFinite)
                AnimatedPositionedDirectional(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  start: index * w + 4,
                  top: 4,
                  width: w,
                  height: height - 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.chip),
                      color: Scheme.current.isDark
                          ? Palette.thumb
                          : Palette.innerHigh,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    for (final s in segments)
                      Expanded(
                        child: _segment(
                          context,
                          s,
                          s.value == value,
                          size,
                          icons,
                          tight,
                          height,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// One size for the whole control: a long label makes them all a little
  /// smaller, then drops every icon, and only then wraps on two lines. The
  /// icons stay or go together.
  (double, bool, bool) _fit(BuildContext context, double width) {
    if (iconsOnly || !width.isFinite) return (14, true, false);
    final phone = isPhoneWidth(context);
    final scale = MediaQuery.textScalerOf(context);
    for (final (size, icons, tight) in const [
      (14.0, true, false),
      (13.0, true, false),
      (13.0, true, true),
      (14.0, false, false),
      (13.0, false, false),
    ]) {
      if (phone && size > 13) continue;
      var fits = true;
      for (final s in segments) {
        final p = TextPainter(
          text: TextSpan(
            text: s.short ?? s.label,
            style: DefaultTextStyle.of(context).style.copyWith(
              fontFamily: s.fontFamily,
              fontSize: size,
              fontWeight: FontWeight.w600,
            ),
          ),
          textDirection: Directionality.of(context),
          textScaler: scale,
          maxLines: 1,
        )..layout();
        final icon = s.icon == null || !icons ? 0 : (tight ? 14 + 4 : 16 + 7);
        final room = width - 6 - 2 * (tight ? Space.xs : Space.s);
        if (p.width + icon > room) fits = false;
        p.dispose();
      }
      if (fits) return (size, icons, tight);
    }
    return (13, false, false);
  }

  Widget _segment(
    BuildContext context,
    Segment<T> s,
    bool on,
    double size,
    bool icons,
    bool tight,
    double height,
  ) {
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
                horizontal: iconsOnly || tight || s.short != null
                    ? Space.xs
                    : Space.s,
              ),
              alignment: Alignment.center,
              child: ExcludeSemantics(
                child: _Fit(
                  shrink: iconsOnly || s.short != null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (s.icon != null && icons)
                        Icon(s.icon, size: tight ? 14 : 16, color: color),
                      if (s.icon != null && icons && !iconsOnly)
                        Padding(padding: EdgeInsets.only(left: tight ? 4 : 7)),
                      if (!iconsOnly || s.icon == null)
                        _Grow(
                          grow: !iconsOnly && s.short == null,
                          child: Text(
                            s.short ?? s.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: s.fontFamily,
                              fontSize: size,
                              height: 1.2,
                              fontWeight: on
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: color,
                            ),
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

/// Short labels may shrink; long ones wrap instead (see [_Grow]).
class _Fit extends StatelessWidget {
  const _Fit({required this.shrink, required this.child});
  final bool shrink;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      shrink ? FittedBox(fit: BoxFit.scaleDown, child: child) : child;
}

class _Grow extends StatelessWidget {
  const _Grow({required this.grow, required this.child});
  final bool grow;
  final Widget child;

  @override
  Widget build(BuildContext context) => grow ? Flexible(child: child) : child;
}
