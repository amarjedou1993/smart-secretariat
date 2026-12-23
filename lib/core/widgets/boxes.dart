import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart'
    show
        BoxHitTestResult,
        BoxParentData,
        ContainerBoxParentData,
        ContainerRenderObjectMixin,
        RenderBoxContainerDefaultsMixin,
        RenderShiftedBox,
        ViewportOffset;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart' show AppScrollBehavior;
import '../theme/tokens.dart';
import 'split.dart';
import 'modal.dart' show isPhoneWidth, isRoomyScreen;
import 'ui.dart'
    show
        TrueLines,
        arabicWide,
        ChipLines,
        headLine,
        readLine,
        Choice,
        LinkButton,
        isArabic,
        titleTracking,
        isolate,
        Seat;

export '../theme/scheme.dart' show BoxTone;

/// How deep a widget sits in the boxed look: 0 on the page, 1 inside a
/// box, 2 inside a box inside a box.
class BoxLevel extends InheritedWidget {
  const BoxLevel({
    super.key,
    required this.level,
    this.rows = false,
    required super.child,
  });
  final int level;

  /// The box holds plain rows rather than cards (see [groupedRows]).
  final bool rows;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BoxLevel>()?.level ?? 0;

  /// The level below the current one, for what a box holds.
  static Widget inside(BuildContext context, Widget child) =>
      lookBoxed ? BoxLevel(level: of(context) + 1, child: child) : child;

  @override
  bool updateShouldNotify(BoxLevel old) =>
      old.level != level || old.rows != rows;
}

/// True when this card sits inside a box (boxed look only).
bool isInnerBox(BuildContext context) => lookBoxed && BoxLevel.of(context) >= 1;

/// Title of a section inside a box, as in the mockups: bold, 21 on wide
/// screens and 18 on phones.
TextStyle? boxTitleStyle(BuildContext context) {
  final wide = MediaQuery.sizeOf(context).width >= 1000;
  return titleTracking(
    context,
    Theme.of(context).textTheme.titleLarge?.copyWith(
      fontSize: wide ? 21 : 18,
      fontWeight: FontWeight.w700,
      letterSpacing: Directionality.of(context) == TextDirection.rtl
          ? null
          : (wide ? -.42 : -.34),
    ),
    -.02,
  );
}

/// A box's list, as in Apple Mail and Settings: plain rows on the white
/// box, split by hairlines. A box never holds another box: two layers only,
/// the grey page and its white boxes.
bool groupedRows(BuildContext context) =>
    lookBoxed &&
    (context.dependOnInheritedWidgetOfExactType<BoxLevel>()?.rows ?? false);

/// The flat row look for an inner card on phones; a coloured edge (the
/// current item, an urgent one) becomes a faint tint of that colour.
BoxDecoration _rowDecoration(Color? edge) => BoxDecoration(
  color: edge?.withValues(alpha: .07),
  borderRadius: BorderRadius.circular(Radii.inner),
);

/// One item of a list inside a box. On phones a hairline (inset from the
/// start, as in Apple Mail) splits it from the item before; elsewhere it
/// keeps the usual gap below.
class GroupedItem extends StatelessWidget {
  const GroupedItem({
    super.key,
    required this.index,
    required this.child,
    this.gap = Space.m,
    this.gapAbove = false,
    this.indent = 17,
  });

  /// Where the line over a row starts and ends.
  final double indent;

  final int index;
  final Widget child;
  final double gap;

  /// The gap goes above every item but the first (lists that end flush).
  final bool gapAbove;

  @override
  Widget build(BuildContext context) {
    if (!groupedRows(context)) {
      return Padding(
        padding: gapAbove
            ? EdgeInsets.only(top: index == 0 ? 0 : gap)
            : EdgeInsets.only(bottom: gap),
        child: child,
      );
    }
    return index == 0
        ? child
        : Hairline(indent: indent, endIndent: indent, child: child);
  }
}

/// A row under a hairline, which takes no room of its own.
class Hairline extends StatelessWidget {
  const Hairline({
    super.key,
    required this.child,
    this.shown = true,
    this.indent = 17,
    this.endIndent = 17,
  });
  final Widget child;

  /// False for the first row of a box.
  final bool shown;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) => Stack(
    // The row keeps the width it is given.
    fit: StackFit.passthrough,
    children: [
      child,
      if (shown)
        PositionedDirectional(
          start: indent,
          end: endIndent,
          top: 0,
          height: 1,
          child: IgnorePointer(child: ColoredBox(color: Palette.line)),
        ),
    ],
  );
}

/// Corner radius of a card at this place.
double cardRadius(BuildContext context, [double fallback = Radii.card]) {
  if (!lookBoxed) return fallback;
  if (isInnerBox(context)) return Radii.inner;
  return isPhoneWidth(context) ? Radii.boxPhone : Radii.box;
}

/// The fill, edge and shadow of a card. In the boxed look a card on the
/// page is a box, a card inside a box is a lighter inner box with no
/// shadow; otherwise the current card style. A [tile] stands on the page
/// among others and has their smaller corners.
BoxDecoration cardDecoration(
  BuildContext context, {
  double radius = Radii.card,
  Color? borderColor,
  double borderWidth = 1,
  bool shadow = true,
  bool tile = false,
}) {
  if (lookBoxed) {
    final inner = isInnerBox(context);
    if (inner) return _rowDecoration(borderColor);
    return BoxDecoration(
      color: Palette.boxOuter,
      borderRadius: BorderRadius.circular(
        tile ? Radii.inner : cardRadius(context),
      ),
      // By day the white alone sets it apart, as on Apple's screens; by
      // night a hairline helps on the black page.
      border: boxEdge(borderColor, borderWidth),
      boxShadow: shadow ? Elevation.card : null,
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

Border? boxEdge([Color? color, double width = 1]) =>
    color == null && !Scheme.current.isDark
    ? null
    : Rim(BorderSide(color: color ?? Palette.boxEdge, width: width));

/// An edge drawn over the box: it takes no room, so that a box is as tall
/// by night, with its edge, as by day without.
class Rim extends Border {
  const Rim(super.side) : super.fromBorderSide();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;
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
    this.note,
    this.rows = false,
    this.tallHeading = false,
  });

  /// The heading holds a 48 px link, which brings its own air.
  final bool tallHeading;

  /// The box holds a list of [GroupedItem]s: on phones they run edge to
  /// edge in the box (their own padding is the inset), Apple-list style.
  final bool rows;

  final Widget heading;
  final Widget child;
  final double gap;

  /// A line under the content, inside the box (e.g. « Voir tout »).
  final Widget? footer;

  /// Grey words of help on the page, under the box.
  final String? note;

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
    // The title always stands on the page, over its white box, as in
    // Apple's Reminders; the box holds only its rows.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(Space.m, 0, Space.m, 10),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: isPhoneWidth(context) ? 40 : 36,
            ),
            child: heading,
          ),
        ),
        if (rows)
          Container(
            decoration: cardDecoration(context),
            clipBehavior: Clip.antiAlias,
            // The place of the frame, which only shows at night.
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: BoxLevel(
              level: BoxLevel.of(context) + 1,
              rows: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [child, ?footer],
              ),
            ),
          )
        else ...[
          child,
          ?footer,
        ],
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.m, 10, Space.m, 1),
            child: Text(
              note!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(height: 1.4, color: Palette.muted),
            ),
          ),
      ],
    );
  }
}

/// What floats over the page (round buttons, their capsules, the tab bar):
/// white, a hairline, a small shade.
BoxDecoration floatDecoration({List<BoxShadow>? shadow}) => BoxDecoration(
  color: Palette.floating,
  borderRadius: BorderRadius.circular(Radii.chip),
  border: Border.all(color: Palette.edge),
  boxShadow: shadow ?? Elevation.floating,
);

/// Adapts an existing card decoration to the boxed look: concentric
/// corners, and a card inside a box becomes a flat, lighter inner box
/// (its coloured edge stays). Unchanged when the look is off.
BoxDecoration boxed(BuildContext context, BoxDecoration d) {
  if (!lookBoxed) return d;
  final edge = d.border is Border ? (d.border! as Border).top.color : null;
  final plainEdge =
      edge == null || edge == Palette.border || edge == Palette.stroke;
  if (isInnerBox(context)) return _rowDecoration(plainEdge ? null : edge);
  final plainFill = d.gradient == null || d.gradient == Elevation.fill;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(cardRadius(context)),
    border: plainEdge ? boxEdge() : d.border,
    color: plainFill ? Palette.boxOuter : null,
    gradient: plainFill ? null : d.gradient,
    boxShadow: d.boxShadow,
  );
}

/// The line a title stands on, over its box: 40 on a phone, then 10 of air.
class HeadingLine extends StatelessWidget {
  const HeadingLine(this.child, {super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneWidth(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, 10),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: phone ? 40 : 36),
        child: child,
      ),
    );
  }
}

/// A box's title leads everything written inside it: 18 on phones over
/// rows at 15 and 13, 21 on wider screens over rows at 18, 16 and 13.
/// Only a big figure or a time may be larger (test/type_order_test.dart).
double boxTitleSize(BuildContext context, {bool small = false}) =>
    isPhoneWidth(context) ? (small ? 15 : 18) : (small ? 16 : 21);

/// The coloured squircle of a subject, with its white icon.
class ToneIcon extends StatelessWidget {
  const ToneIcon(
    this.icon,
    this.tone, {
    super.key,
    this.size = 28,
    this.iconSize,
  });

  /// Six tenths of the square, unless said.
  final double? iconSize;
  final IconData icon;
  final BoxTone tone;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: ShapeDecoration(
      color: tone.fill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(size * .32),
      ),
    ),
    child: Icon(icon, size: iconSize ?? size * .6, color: BoxTone.onFill),
  );
}

/// Title of a box in its subject's colour, with its icon: « Programme du
/// jour » in red, « Attente » in teal. See [tonedTitles].
class ToneTitle extends StatelessWidget {
  const ToneTitle({
    super.key,
    required this.label,
    required this.tone,
    required this.icon,
    this.trailing,
    this.small = false,
    this.size,
    this.iconSize,
    this.iconShown = true,
  });

  /// False: its place stays, empty.
  final bool iconShown;

  /// Letters of another size than usual.
  final double? size;
  final double? iconSize;
  final String label;
  final BoxTone tone;
  final IconData icon;
  final Widget? trailing;

  /// For narrow tiles.
  final bool small;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Opacity(
        opacity: iconShown ? 1 : 0,
        child: ToneIcon(
          icon,
          tone,
          size: iconSize ?? (isPhoneWidth(context) ? 24 : 32),
        ),
      ),
      Padding(
        padding: EdgeInsetsDirectional.only(
          end: isPhoneWidth(context) ? 8 : 10,
        ),
      ),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            label,
            // One word is never cut in two.
            maxLines: label.contains(' ') ? 2 : 1,
            softWrap: label.contains(' '),
            overflow: TextOverflow.ellipsis,
            style: titleTracking(
              context,
              Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: size ?? boxTitleSize(context, small: small),
                height: headLine(context, small ? 1.3 : 1.25),
                letterSpacing: Directionality.of(context) == TextDirection.rtl
                    ? 0
                    : -.022 * (size ?? boxTitleSize(context, small: small)),
                fontWeight: FontWeight.w700,
                color: tone.ink,
              ),
              -.02,
            ),
          ),
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: Space.s),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * .45,
          ),
          child: trailing is LinkButton
              ? Bleed(
                  vertical: isPhoneWidth(context) ? 4 : 6,
                  end: Space.s,
                  child: trailing!,
                )
              : trailing,
        ),
      ],
    ],
  );
}

/// A control whose finger area runs past the place it takes: the line it
/// stands on keeps its height, and its words line up with the box's edge.
class Bleed extends SingleChildRenderObjectWidget {
  const Bleed({
    super.key,
    this.vertical = 0,
    this.start = 0,
    this.end = 0,
    required Widget super.child,
  });
  final double vertical;
  final double start;
  final double end;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBleed(
    _insets(context),
    Directionality.of(context) == TextDirection.rtl,
  );

  EdgeInsets _insets(BuildContext context) => EdgeInsetsDirectional.only(
    top: vertical,
    bottom: vertical,
    start: start,
    end: end,
  ).resolve(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderBleed)
        ..insets = _insets(context)
        ..rtl = Directionality.of(context) == TextDirection.rtl;
}

class _RenderBleed extends RenderShiftedBox {
  _RenderBleed(this._insets, this._rtl) : super(null);

  /// A child narrower than its room stands where the reading starts.
  bool _rtl;
  set rtl(bool v) {
    if (v == _rtl) return;
    _rtl = v;
    markNeedsLayout();
  }

  EdgeInsets _insets;
  set insets(EdgeInsets v) {
    if (v == _insets) return;
    _insets = v;
    markNeedsLayout();
  }

  BoxConstraints _outer(BoxConstraints c) => BoxConstraints(
    maxWidth: c.maxWidth + _insets.horizontal,
    maxHeight: c.maxHeight + _insets.vertical,
  );

  Size _own(BoxConstraints c, Size s) => c.constrain(
    Size(s.width - _insets.horizontal, s.height - _insets.vertical),
  );

  @override
  double computeMinIntrinsicWidth(double height) =>
      (super.computeMinIntrinsicWidth(height) - _insets.horizontal).clamp(
        0,
        double.infinity,
      );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (super.computeMaxIntrinsicWidth(height) - _insets.horizontal).clamp(
        0,
        double.infinity,
      );

  @override
  double computeMinIntrinsicHeight(double width) =>
      (super.computeMinIntrinsicHeight(width) - _insets.vertical).clamp(
        0,
        double.infinity,
      );

  @override
  double computeMaxIntrinsicHeight(double width) =>
      (super.computeMaxIntrinsicHeight(width) - _insets.vertical).clamp(
        0,
        double.infinity,
      );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _own(constraints, child!.getDryLayout(_outer(constraints)));

  @override
  void performLayout() {
    child!.layout(_outer(constraints), parentUsesSize: true);
    size = _own(constraints, child!.size);
    (child!.parentData! as BoxParentData).offset = Offset(
      _rtl ? size.width - child!.size.width + _insets.right : -_insets.left,
      -_insets.top,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      _insets.inflateRect(Offset.zero & size).contains(position) &&
      hitTestChildren(result, position: position);
}

/// Between two sections of a page: 14 on a phone, [wide] elsewhere.
double sectionGap(BuildContext context, [double wide = Space.card]) =>
    isPhoneWidth(context)
    ? 14
    : MediaQuery.sizeOf(context).width < 1000
    ? Space.card
    : wide;

/// The title of a card that stands alone: the size of a name on a phone, a
/// size up elsewhere.
double cardTitleSize(BuildContext context) => isPhoneWidth(context) ? 15 : 17;

/// Its line height.
double cardTitleHeight(BuildContext context) =>
    headLine(context, isPhoneWidth(context) ? 1.375 : 1.35);

/// Between two groups of cards on a page, each under its own heading.
double groupGap(BuildContext context) => 25;

/// A day as a calendar leaf: its month over its number.
class DateLeaf extends StatelessWidget {
  const DateLeaf({
    super.key,
    required this.month,
    required this.day,
    this.quiet = false,
    this.width = 60,
  });
  final double width;
  final String month;
  final int day;

  /// A day gone by.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = quiet ? Palette.muted : Palette.text;
    return Container(
      width: width,
      padding: EdgeInsets.only(
        top: 9,
        bottom: isRoomyScreen(context) ? 7.5 : 8.6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Palette.inner,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            month.toUpperCase(),
            maxLines: 1,
            style: text.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: .9,
              height: 1.1,
              color: color,
            ),
          ),
          const Padding(padding: EdgeInsets.only(top: 1.8)),
          Text(
            '$day',
            style: text.titleLarge?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Title above a group of boxes on the page: a month, a day, a rank of the
/// directory. Same size as a box's own title, so groups read before rows.
class GroupTitle extends StatelessWidget {
  const GroupTitle(this.label, {super.key, this.count, this.trailing});
  final String label;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: titleTracking(
                context,
                text.titleMedium?.copyWith(
                  fontSize: boxTitleSize(context),
                  height: headLine(context, 1.25),
                  letterSpacing: Directionality.of(context) == TextDirection.rtl
                      ? 0
                      : -.022 * boxTitleSize(context),
                  fontWeight: FontWeight.w700,
                ),
                -.02,
              ),
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: Space.s),
          Text(
            '$count',
            style: text.titleSmall?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Palette.muted,
            ),
          ),
        ],
        if (trailing != null) ...[const SizedBox(width: Space.s), trailing!],
      ],
    );
  }
}

/// How many lines a box holds, at the end of its title.
class BoxCount extends StatelessWidget {
  const BoxCount(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.xs),
    child: Text(
      '$count',
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: Palette.muted,
      ),
    ),
  );
}

/// True where boxes carry their subject's colour.
bool tonedTitles(BuildContext context) => lookBoxed;

/// A small box with one big figure, that opens its page.
class ToneTile extends StatelessWidget {
  const ToneTile({
    super.key,
    required this.label,
    required this.tone,
    required this.icon,
    required this.value,
    this.unit,
    this.detail,
    this.side,
    this.onTap,
    this.narrow = false,
  });

  /// Three tiles on a row: less air at the sides.
  final bool narrow;
  final String label;
  final BoxTone tone;
  final IconData icon;
  final String value;
  final String? unit;

  /// Under the figure.
  final Widget? detail;

  /// Beside the figure (a ring).
  final Widget? side;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final figure = Seat(
      phone: narrow ? 0 : 1.4,
      upright: narrow ? 0 : 1.3,
      big: narrow ? 0 : 1.2,
      child: Text.rich(
        TextSpan(
          text: value,
          style: text.displaySmall?.copyWith(
            fontSize: isPhoneWidth(context)
                ? 30
                : narrow
                ? 34
                : 38,
            // Three on a row keep one height, whatever the text size.
            height: narrow && !isPhoneWidth(context)
                ? 37.4 / MediaQuery.textScalerOf(context).scale(34)
                : 1.1,
            letterSpacing: isPhoneWidth(context) ? -.8 : null,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: Palette.text,
          ),
          children: [
            if (unit != null)
              TextSpan(
                text: ' $unit',
                style: text.bodyMedium?.copyWith(
                  fontSize: isPhoneWidth(context) ? 13 : null,
                  fontWeight: FontWeight.w600,
                  color: Palette.muted,
                ),
              ),
          ],
        ),
      ),
    );
    final box = Container(
      padding: narrow
          ? (isPhoneWidth(context)
                ? const EdgeInsets.fromLTRB(13, 14, 13, 13)
                : EdgeInsets.fromLTRB(
                    19,
                    13,
                    19,
                    isRoomyScreen(context) ? 16.4 : 15,
                  ))
          : EdgeInsetsDirectional.fromSTEB(19, 17, 12, 17),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Three on a row: the icon and the figure on top, the name under
          // them at one size, as in Apple's Reminders.
          if (narrow) ...[
            Row(
              children: [
                ToneIcon(icon, tone, size: isPhoneWidth(context) ? 28 : 32),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FittedBox(fit: BoxFit.scaleDown, child: figure),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(top: isPhoneWidth(context) ? 7 : 14),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.titleMedium?.copyWith(
                fontSize: isPhoneWidth(context) ? 14 : 16,
                fontWeight: FontWeight.w700,
                height: headLine(context, 1.3),
                color: tone.ink,
              ),
            ),
            ?detail,
          ] else ...[
            ToneTitle(
              label: label,
              tone: tone,
              icon: icon,
              small: true,
              iconSize: isPhoneWidth(context) ? 24 : 28,
            ),
            Padding(
              padding: EdgeInsets.only(
                top: !isPhoneWidth(context)
                    ? (unit == null && side == null && detail != null ? 12 : 8)
                    : 12,
              ),
            ),
          ],
          if (narrow)
            const SizedBox.shrink()
          else if (side == null) ...[
            figure,
            ?detail,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                side!,
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [figure, ?detail],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
    return onTap == null
        ? box
        : Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: box,
            ),
          );
  }
}

/// [ToneTile]s side by side at one height; two per row (or one) when large
/// letters leave no room.
class ToneTileRow extends StatelessWidget {
  const ToneTileRow({super.key, required this.tiles, this.perRow = 2});
  final List<Widget> tiles;
  final int perRow;

  @override
  Widget build(BuildContext context) {
    final big = MediaQuery.textScalerOf(context).scale(10) > 11.5;
    final n = big ? 1 : perRow;
    return Column(
      spacing: 14,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < tiles.length; r += n) ...[
          IntrinsicHeight(
            child: Row(
              spacing: perRow > 2 && isPhoneWidth(context) ? Space.s : 14,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = r; i < tiles.length && i < r + n; i++) ...[
                  Expanded(child: tiles[i]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Room round the content of a detail: under the ✕ of a window, or inside
/// the pane beside a list.
EdgeInsets detailPadding(BuildContext context) => isInnerBox(context)
    ? const EdgeInsets.all(Space.l)
    // Beside its list the detail takes the whole column.
    : inDetailPane(context)
    ? const EdgeInsets.only(bottom: Space.m)
    : EdgeInsets.fromLTRB(
        isPhoneWidth(context) ? Space.m : 25,
        0,
        isPhoneWidth(context) ? Space.m : 25,
        isPhoneWidth(context) ? Space.l : 21,
      );

/// A box of a window: a title when it has one, then rows split by hairlines
/// (Apple's grouped list). White on the grey of a sheet; a small inner box
/// in the pane beside a list.
class DetailBox extends StatelessWidget {
  const DetailBox({
    super.key,
    this.title,
    this.count,
    this.rows = const [],
    this.child,
    this.indent = 17,
    this.small = false,
  });

  /// A smaller name, over the groups of a search.
  final bool small;
  final String? title;
  final int? count;
  final List<Widget> rows;
  final Widget? child;

  /// Where the hairlines start (after the portrait of a contact).
  final double indent;

  bool get _facts =>
      rows.isNotEmpty && (title != null || rows.first is DetailFact);

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty && child == null) return const SizedBox.shrink();
    final box = Container(
      clipBehavior: Clip.antiAlias,
      decoration: cardDecoration(context),
      // The edge stays white around a line that is lit.
      foregroundDecoration: small && boxEdge() == null
          ? cardDecoration(context).copyWith(
              color: Colors.transparent,
              border: Border.all(color: Palette.card),
            )
          : null,
      child: BoxLevel(
        level: BoxLevel.of(context) + 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Facts keep one more above and below, like the web's own edge.
            if (_facts) const Padding(padding: EdgeInsets.only(top: 1)),
            for (final (i, r) in rows.indexed)
              Hairline(shown: i > 0, indent: indent, child: r),
            if (_facts) const Padding(padding: EdgeInsets.only(top: 1)),
            ?child,
          ],
        ),
      ),
    );
    if (title == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: small
              ? const EdgeInsets.fromLTRB(16, 14, 16, 8)
              : inDetailPane(context)
              ? const EdgeInsets.fromLTRB(16, 9.2, 16, 10.2)
              : const EdgeInsets.fromLTRB(16, 9, 16, 10.2),
          child: BoxLabel(title!, count: count, small: small),
        ),
        box,
      ],
    );
  }
}

/// The quiet grey name over a box of a window or of the settings.
class BoxLabel extends StatelessWidget {
  const BoxLabel(this.label, {super.key, this.count, this.small = false});
  final bool small;
  final String label;
  final int? count;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: TrueLines(
      size: small ? 15 : 17,
      height: headLine(context, 1.25),
      child: Text(
        count == null ? label : '$label  $count',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: small ? 15 : 17,
          height: headLine(context, 1.25),
          fontWeight: FontWeight.w600,
          color: Palette.muted,
        ),
      ),
    ),
  );
}

/// One fact of a [DetailBox]: a small grey name over its value, as on an
/// Apple contact card.
class DetailFact extends StatelessWidget {
  const DetailFact({
    super.key,
    required this.label,
    required this.value,
    this.tint,
    this.trailing,
  });
  final String label;
  final String value;
  final Color? tint;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          17,
          11,
          17,
          (inDetailPane(context) ? 9.9 : 11) - arabicWide(context, 2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.bodySmall),
                  Padding(
                    padding: EdgeInsets.only(
                      top: inDetailPane(context) ? 3 : 1,
                    ),
                  ),
                  Text(
                    value,
                    style: text.bodyLarge?.copyWith(
                      fontSize: 16,
                      height: 1.4,
                      color: tint ?? Palette.text,
                      fontWeight: tint == null
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// The name of the thing a window is about (« .detail-title » of the web).
class DetailTitle extends StatelessWidget {
  const DetailTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Seat(
    big: 1.3,
    child: Text(
      isolate(title),
      style: titleTracking(
        context,
        Theme.of(context).textTheme.titleLarge?.copyWith(
          fontSize: isPhoneWidth(context) ? 17 : 18,
          height: headLine(context, 1.35),
          letterSpacing: isArabic(context) ? 0 : -.35,
          fontWeight: Weights.name,
        ),
        -.0205,
      ),
    ),
  );
}

/// Clips a scrolling page above and below only: the boxes' shadows may run
/// into the page's side margins. A plain list cuts them at its own edge,
/// which flattens every box.
class _SideRoom extends CustomClipper<Rect> {
  const _SideRoom();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-Space.l, -4, size.width + Space.l, size.height);

  @override
  bool shouldReclip(_SideRoom oldClipper) => false;
}

/// What a page shows of its list. Its first picture draws only what is on
/// the screen, so a page answers the finger at once; what lies just below
/// is made ready right after.
class _PageViewport extends StatefulWidget {
  const _PageViewport({
    required this.offset,
    required this.axisDirection,
    required this.slivers,
  });
  final ViewportOffset offset;
  final AxisDirection axisDirection;
  final List<Widget> slivers;

  @override
  State<_PageViewport> createState() => _PageViewportState();
}

class _PageViewportState extends State<_PageViewport> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _open = true);
    });
  }

  @override
  Widget build(BuildContext context) => Viewport(
    offset: widget.offset,
    axisDirection: widget.axisDirection,
    slivers: widget.slivers,
    clipBehavior: Clip.none,
    scrollCacheExtent: ScrollCacheExtent.pixels(_open ? 400 : 0),
  );
}

/// The scrolling list of a page: a [ListView] that keeps its boxes' shadows
/// whole at the sides.
class PageListView extends ListView {
  PageListView({super.key, super.padding, super.shrinkWrap, super.children})
    : super(clipBehavior: Clip.none);

  PageListView.separated({
    super.key,
    super.padding,
    required super.itemCount,
    required super.itemBuilder,
    required super.separatorBuilder,
  }) : super.separated(clipBehavior: Clip.none);

  @override
  Widget buildViewport(
    BuildContext context,
    ViewportOffset offset,
    AxisDirection axisDirection,
    List<Widget> slivers,
  ) => shrinkWrap
      ? super.buildViewport(context, offset, axisDirection, slivers)
      : _PageViewport(
          offset: offset,
          axisDirection: axisDirection,
          slivers: slivers,
        );

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: const _SideRoom(),
    child: ScrollConfiguration(
      behavior: const AppScrollBehavior(outside: true),
      child: super.build(context),
    ),
  );
}

/// [PageListView] for pages made of slivers.
class PageScrollView extends CustomScrollView {
  const PageScrollView({super.key, super.slivers})
    : super(clipBehavior: Clip.none);

  @override
  Widget buildViewport(
    BuildContext context,
    ViewportOffset offset,
    AxisDirection axisDirection,
    List<Widget> slivers,
  ) => shrinkWrap
      ? super.buildViewport(context, offset, axisDirection, slivers)
      : _PageViewport(
          offset: offset,
          axisDirection: axisDirection,
          slivers: slivers,
        );

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: const _SideRoom(),
    child: ScrollConfiguration(
      behavior: const AppScrollBehavior(outside: true),
      child: super.build(context),
    ),
  );
}

/// Fields that belong together in one white box, a hairline between them,
/// as in Apple's Contacts and Calendar forms.
class FieldGroup extends StatelessWidget {
  const FieldGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final edge = boxEdge();
    return Container(
      decoration: cardDecoration(context),
      // Over the fields, whose colour would hide it.
      foregroundDecoration: edge == null
          ? null
          : BoxDecoration(
              borderRadius: BorderRadius.circular(cardRadius(context)),
              border: edge,
            ),
      padding: const EdgeInsets.symmetric(vertical: 1),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(
          inputDecorationTheme: theme.inputDecorationTheme.copyWith(
            contentPadding: isPhoneWidth(context)
                ? const EdgeInsets.fromLTRB(13, 15, 13, 9)
                : isRoomyScreen(context)
                ? const EdgeInsets.fromLTRB(13, 12.7, 13, 6.6)
                : const EdgeInsets.fromLTRB(13, 14, 13, 7.9),
            // The field one writes in is a shade darker than its neighbours.
            fillColor: WidgetStateColor.resolveWith(
              (s) => s.contains(WidgetState.focused)
                  ? Palette.fieldFocus
                  : Palette.card,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, c) in children.indexed) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Palette.line,
                  indent: 17, // where the fields' text starts
                  endIndent: 17,
                ),
              c,
            ],
          ],
        ),
      ),
    );
  }
}

/// The name of a field: large inside an empty field, small above what is
/// written, a little higher than Flutter puts it so both can breathe.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, this.area = false});
  final String label;

  /// A field of several lines keeps its name at the top.
  final bool area;

  @override
  Widget build(BuildContext context) {
    // The field animates the letters of its name between these two sizes.
    const rest = 13 * 1.18, floating = 13 / .75;
    final size = DefaultTextStyle.of(context).style.fontSize ?? rest;
    final t = ((size - rest) / (floating - rest)).clamp(0.0, 1.0);
    final still = area ? -11.0 : -1.0;
    return Transform.translate(
      offset: Offset(0, still + (-6 - still) * t),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// The blocks of a form, one rhythm in every window: 20 between two blocks,
/// a heading or a [Near] close to what it belongs to. A block that shows
/// nothing for now takes no room.
class FormStack extends MultiChildRenderObjectWidget {
  FormStack({super.key, required super.children})
    : _kinds = [for (final c in children) _kind(c)];

  static FormBlock _kind(Widget w) => switch (w) {
    FormLabel() => FormBlock.label,
    FormBlocks(:final formBlock) => formBlock,
    FormStack() => FormBlock.plain,
    Near(:final child) =>
      _kind(child) == FormBlock.chips ? FormBlock.nearChips : FormBlock.near,
    Wrap(:final children) || ChipLines(:final children) =>
      children.any(
            (c) => c is Choice || c is RawChip || c is InputChip || c is Bleed,
          )
          ? FormBlock.chips
          : FormBlock.plain,
    Bleed(:final child?) => _kind(child),
    _ => FormBlock.plain,
  };

  final List<FormBlock> _kinds;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _FormStackBox(_kinds);

  @override
  void updateRenderObject(BuildContext context, _FormStackBox renderObject) =>
      renderObject.kinds = _kinds;
}

/// What a block of a [FormStack] is, for the room round it.
enum FormBlock {
  plain,
  label,
  near,

  /// Chips have 4 px of tap area over and under what one sees.
  chips,
  nearChips,

  /// A heading and its chips in one block.
  labelledChips;

  bool get _loose => this == chips || this == nearChips;

  /// The room between two blocks that are both shown.
  static double between(FormBlock above, FormBlock below) =>
      (above == label
          ? 10.0
          : below == near || below == nearChips
          ? 8.0
          : 20.0) -
      (above._loose || above == labelledChips ? 4 : 0) -
      (below._loose ? 4 : 0);
}

/// A widget that knows which kind of block it makes.
abstract interface class FormBlocks {
  FormBlock get formBlock;
}

/// A block of a [FormStack] that goes with the one above it.
class Near extends StatelessWidget {
  const Near({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class _FormStackData extends ContainerBoxParentData<RenderBox> {}

class _FormStackBox extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FormStackData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FormStackData> {
  _FormStackBox(this._kinds);

  List<FormBlock> _kinds;
  set kinds(List<FormBlock> v) {
    if (listEquals(v, _kinds)) return;
    _kinds = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FormStackData) {
      child.parentData = _FormStackData();
    }
  }

  double _run(
    double Function(RenderBox child) height, [
    void Function(RenderBox child, double y)? place,
  ]) {
    // Chips have their tap area over and under what one sees.
    var y = _kinds.isNotEmpty && _kinds.first._loose ? -4.0 : 0.0;
    var i = 0;
    FormBlock? above;
    for (var c = firstChild; c != null; c = childAfter(c), i++) {
      final h = height(c);
      if (h > 0) {
        if (above != null) y += FormBlock.between(above, _kinds[i]);
        above = _kinds[i];
      }
      place?.call(c, y);
      y += h;
    }
    // What follows the form stands under the chips one sees.
    return above != null && above._loose ? y - 4 : y;
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    final inner = BoxConstraints.tightFor(width: w);
    final h = _run((c) {
      c.layout(inner, parentUsesSize: true);
      return c.size.height;
    }, (c, y) => (c.parentData! as _FormStackData).offset = Offset(0, y));
    size = constraints.constrain(Size(w, h));
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final w = constraints.maxWidth;
    final inner = BoxConstraints.tightFor(width: w);
    return constraints.constrain(
      Size(w, _run((c) => c.getDryLayout(inner).height)),
    );
  }

  double _widest(double Function(RenderBox c) of) {
    var w = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      w = math.max(w, of(c));
    }
    return w;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _widest((c) => c.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widest((c) => c.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _run((c) => c.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _run((c) => c.getMaxIntrinsicHeight(width));

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// A switch of a form in its own white box, as in Apple's Settings.
class SwitchBox extends StatelessWidget {
  const SwitchBox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.icon,
  });
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String? subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: cardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: SwitchRow(
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
          minHeight: 56,
          value: value,
          onChanged: onChanged,
          secondary: icon == null ? null : Icon(icon, color: Palette.text),
          title: Text(
            title,
            style: text.titleMedium?.copyWith(
              fontSize: 15,
              height: readLine(context),
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(subtitle!, style: text.bodySmall?.copyWith(height: 1.67)),
        ),
      ),
    );
  }
}

/// A line with Apple's switch at its end; the whole line turns it.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.secondary,
    this.padding = const EdgeInsets.symmetric(vertical: Space.sm),
    this.minHeight = 52,
  });
  final double minHeight;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: InkWell(
        onTap: onChanged == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onChanged!(!value);
              },
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                if (secondary != null) ...[
                  secondary!,
                  const Padding(padding: EdgeInsets.only(left: 14)),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      if (subtitle != null) ...[subtitle!],
                    ],
                  ),
                ),
                const Padding(padding: EdgeInsets.only(left: 14)),
                AppSwitch(value: value, enabled: onChanged != null),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Apple's switch: a wide white knob in a green capsule. The green and the
/// grey are deeper than Apple's, so both states show at 3:1.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, this.enabled = true});
  final bool value;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final time = still ? Duration.zero : const Duration(milliseconds: 280);
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: AnimatedContainer(
        duration: time,
        width: 56,
        height: 28,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? Palette.switchOn : Palette.switchOff,
          borderRadius: BorderRadius.circular(Radii.chip),
        ),
        child: AnimatedAlign(
          duration: time,
          curve: Motion.glide,
          alignment: value
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Container(
            width: 34,
            height: 24,
            decoration: BoxDecoration(
              color: BoxTone.onFill,
              borderRadius: BorderRadius.circular(Radii.chip),
              boxShadow: Elevation.floating,
            ),
          ),
        ),
      ),
    );
  }
}

/// A line of a box that opens something: a coloured icon, its name, a word
/// of help or its current [value], and the chevron.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.tone,
    this.subtitle,
    this.value,
  });
  final String title;
  final VoidCallback? onTap;
  final IconData? icon;
  final BoxTone? tone;
  final String? subtitle;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.m,
                  vertical: Space.sm,
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      ToneIcon(
                        icon!,
                        tone ?? BoxTone.progress,
                        size: subtitle == null ? 28 : 40,
                      ),
                      const SizedBox(width: Space.sm),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: text.titleMedium?.copyWith(
                              fontWeight: subtitle == null
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: Space.xs),
                            Text(subtitle!, style: text.bodySmall),
                          ],
                        ],
                      ),
                    ),
                    if (value != null) ...[
                      const SizedBox(width: Space.sm),
                      ValuePill(value!),
                    ],
                    if (value == null) ...[
                      const SizedBox(width: Space.sm),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? AppIcons.caretLeft
                            : AppIcons.caretRight,
                        size: 16,
                        color: Palette.placeholder,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A date or a time one can change, in its grey pill (Apple's Calendar).
class ValuePill extends StatelessWidget {
  const ValuePill(this.value, {super.key, this.color});
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    height: isPhoneWidth(context) ? 32 : (isRoomyScreen(context) ? 36.5 : 34),
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(horizontal: isPhoneWidth(context) ? 11 : 13),
    decoration: BoxDecoration(
      color: Palette.innerHigh,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      value,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontSize: isPhoneWidth(context) ? 15 : 16,
        fontWeight: FontWeight.w400,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

/// The name over a field or a row of choices of a form, set in like the
/// words inside the box below it.
class FormLabel extends StatelessWidget {
  const FormLabel(this.label, {super.key, this.count, this.group = false});
  final String label;
  final int? count;

  /// Over a list or several blocks, a little closer than over one field.
  final bool group;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(Space.m, 0, Space.m, group ? 0 : 1.2),
    child: BoxLabel(label, count: count),
  );
}

/// A heading that stands on the page over its boxes.
class PageHeading extends StatelessWidget {
  const PageHeading(this.child, {super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Space.m),
    child: child,
  );
}
