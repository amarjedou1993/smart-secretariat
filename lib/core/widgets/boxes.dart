import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// How deep a widget sits in the boxed look: 0 on the page, 1 inside a
/// box, 2 inside a box inside a box.
class BoxLevel extends InheritedWidget {
  const BoxLevel({super.key, required this.level, required super.child});
  final int level;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoxLevel>()?.level ?? 0;

  /// The level below the current one, for what a box holds.
  static Widget inside(BuildContext context, Widget child) =>
      lookBoxed ? BoxLevel(level: of(context) + 1, child: child) : child;

  @override
  bool updateShouldNotify(BoxLevel old) => old.level != level;
}

/// True when this card sits inside a box (boxed look only).
bool isInnerBox(BuildContext context) => lookBoxed && BoxLevel.of(context) >= 1;

/// Title of a section inside a box, as in the mockups: bold, 21 on wide
/// screens and 18 on phones.
TextStyle? boxTitleStyle(BuildContext context) {
  final wide = MediaQuery.sizeOf(context).width >= 1000;
  return Theme.of(context).textTheme.titleLarge?.copyWith(
    fontSize: wide ? 21 : 18,
    fontWeight: FontWeight.w700,
    letterSpacing: Directionality.of(context) == TextDirection.rtl ? null : -.3,
  );
}

/// Corner radius of a card at this place.
double cardRadius(BuildContext context, [double fallback = Radii.card]) {
  if (!lookBoxed) return fallback;
  return isInnerBox(context) ? Radii.inner : Radii.box;
}

/// The fill, edge and shadow of a card. In the boxed look a card on the
/// page is a box, a card inside a box is a lighter inner box with no
/// shadow; otherwise the current card style.
BoxDecoration cardDecoration(
  BuildContext context, {
  double radius = Radii.card,
  Color? borderColor,
  double borderWidth = 1,
  bool shadow = true,
}) {
  if (lookBoxed) {
    final inner = isInnerBox(context);
    return BoxDecoration(
      color: inner ? Palette.boxInner : Palette.boxOuter,
      borderRadius: BorderRadius.circular(inner ? Radii.inner : Radii.box),
      border: inner && borderColor == null
          ? null
          : Border.all(
              color: borderColor ?? Palette.stroke,
              width: borderWidth,
            ),
      boxShadow: inner || !shadow ? null : Elevation.card,
    );
  }
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: borderColor ?? Palette.stroke,
      width: borderWidth,
    ),
    gradient: Elevation.fill,
    boxShadow: shadow ? Elevation.card : null,
  );
}

/// A titled section. In the boxed look the title sits inside a box that
/// holds the section; otherwise the heading stands above its content as
/// before.
class BoxSection extends StatelessWidget {
  const BoxSection({
    super.key,
    required this.heading,
    required this.child,
    this.gap = Space.m,
    this.footer,
  });

  final Widget heading;
  final Widget child;
  final double gap;

  /// A line under the content, inside the box (e.g. « Voir tout »).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    if (!lookBoxed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading,
          SizedBox(height: gap),
          child,
          ?footer,
        ],
      );
    }
    final phone = MediaQuery.sizeOf(context).width < 600;
    final pad = phone ? Space.s : Space.m;
    return DecoratedBox(
      decoration: cardDecoration(context),
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad, pad + Space.xs, pad, pad),
        child: BoxLevel(
          level: BoxLevel.of(context) + 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: Space.xs,
                  end: Space.xs,
                ),
                child: heading,
              ),
              const SizedBox(height: Space.sm),
              child,
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

/// Adapts an existing card decoration to the boxed look: concentric
/// corners, and a card inside a box becomes a flat, lighter inner box
/// (its coloured edge stays). Unchanged when the look is off.
BoxDecoration boxed(BuildContext context, BoxDecoration d) {
  if (!lookBoxed) return d;
  final inner = isInnerBox(context);
  final plainFill = d.gradient == null || d.gradient == Elevation.fill;
  // Inside a box, a plain grey hairline is dropped (mockups: inner rows
  // have no frame); a coloured edge stays.
  final edge = d.border is Border ? (d.border! as Border).top.color : null;
  final plainEdge =
      edge == null || edge == Palette.border || edge == Palette.stroke;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(inner ? Radii.inner : Radii.box),
    border: inner && plainEdge ? null : d.border,
    color: inner || plainFill
        ? (inner ? Palette.boxInner : Palette.boxOuter)
        : null,
    gradient: inner || plainFill ? null : d.gradient,
    boxShadow: inner ? null : d.boxShadow,
  );
}
