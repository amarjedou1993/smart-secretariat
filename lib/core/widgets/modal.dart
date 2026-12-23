import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart' show AppScrollBehavior;
import '../theme/tokens.dart';
import 'boxes.dart' show floatDecoration;
import 'ui.dart' show PillButton, PillKind, TrueLines, headLine, readLine;

/// Every window opens over one light, even veil, as on iPhone: the page
/// behind stays readable, only quieter. No blur and no second shade.
abstract final class Modal {
  static Color get scrim => Palette.scrim;
}

/// Under this width a window becomes a bottom sheet.
bool isPhoneWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 600;

/// A big tablet or a computer: the side menu stays, texts and buttons are a
/// size up.
bool isRoomyScreen(BuildContext context) {
  final s = MediaQuery.sizeOf(context);
  return s.width >= 1000 && s.height >= 700;
}

/// A phone lying on its side: little height, so bars are slim and whatever
/// can sits side by side.
bool isLowScreen(BuildContext context) {
  final s = MediaQuery.sizeOf(context);
  return s.height < 500 && s.width >= 560 && s.width < 1000;
}

/// The frame of every window: a centred card on wide screens; on phones a
/// sheet that rises from the bottom, takes the full width, follows the
/// finger down and closes when it is let go low or fast, as on iPhone.
///
/// Its ground is Apple's grouped grey ([Palette.sheet]), so the white
/// fields and boxes inside stand out.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.onClose,
    this.handle = true,
  });

  /// The small bar on top, left out where a search field stands there.
  final bool handle;
  final Widget child;
  final double maxWidth;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    if (!isPhoneWidth(context)) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        // The sheet below draws its own edge: the theme's would be a second
        // line, off at the corners.
        shape: const RoundedRectangleBorder(),
        insetPadding: const EdgeInsets.all(20),
        child: ScrollConfiguration(
          behavior: const AppScrollBehavior(),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: 860),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.sheet),
                boxShadow: Elevation.lifted,
              ),
              child: Material(
                color: Palette.sheet,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.sheet),
                  side: BorderSide(color: Palette.edge),
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
    }
    final media = MediaQuery.of(context);
    return _PullSheet(
      onClose: onClose,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          // Rides above the keyboard.
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (media.size.height - media.viewInsets.bottom) * .94,
            ),
            child: Material(
              color: Palette.sheet,
              shape: RoundedRectangleBorder(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Radii.sheet),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: Scheme.current.isDark ? 1 : 0,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                  // By night a rim over the dimmed page, along the top only:
                  // it thins out where the corners meet the screen's sides.
                  if (Scheme.current.isDark)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(Radii.sheet),
                            ),
                            border: Border(
                              top: BorderSide(color: Palette.edge),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Handle: shows the sheet can be pulled down.
                  if (handle)
                    Positioned(
                      top: 6,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Palette.placeholder.withValues(alpha: .6),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets a sheet follow the finger: by its header or any still part, and by
/// its list once that list is at the top.
class _PullSheet extends StatefulWidget {
  const _PullSheet({required this.child, this.onClose});
  final Widget child;
  final VoidCallback? onClose;

  @override
  State<_PullSheet> createState() => _PullSheetState();
}

class _PullSheetState extends State<_PullSheet>
    with SingleTickerProviderStateMixin {
  late final _down = AnimationController.unbounded(vsync: this, value: 0);
  bool _closing = false;

  @override
  void dispose() {
    _down.dispose();
    super.dispose();
  }

  void _pull(double dy) {
    if (_closing) return;
    _down.value = math.max(0, _down.value + dy);
  }

  Future<void> _release(double velocity) async {
    if (_closing || _down.value == 0) return;
    if (velocity > 700 || (_down.value > 140 && velocity > -200)) {
      _closing = true;
      final close = widget.onClose;
      if (close != null) {
        close();
      } else {
        await Navigator.of(context).maybePop();
      }
      if (!mounted) return;
      // Refused (unsaved text, say): the sheet comes back up.
      if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
      _closing = false;
    }
    _down.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Motion.sheet,
    );
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    switch (n) {
      case OverscrollNotification(:final dragDetails?, :final overscroll)
          when overscroll < 0:
        if (dragDetails.primaryDelta != null) _pull(-overscroll);
      case ScrollUpdateNotification(:final dragDetails?, :final scrollDelta?)
          when dragDetails.primaryDelta != null:
        if (_down.value > 0) {
          _pull(-scrollDelta);
        } else if (n.metrics.pixels < -100) {
          // Lists that bounce (iPhone): a long pull closes the sheet.
          _down.value = 141;
          _release(0);
        }
      case ScrollEndNotification(:final dragDetails):
        _release(dragDetails?.primaryVelocity ?? 0);
      default:
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ScrollConfiguration(
          // The sheet itself moves at the top edge: no stretch on top of it.
          behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
          child: AnimatedBuilder(
            animation: _down,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _down.value),
              child: child,
            ),
            child: GestureDetector(
              excludeFromSemantics: true,
              onVerticalDragUpdate: (d) => _pull(d.delta.dy),
              onVerticalDragEnd: (d) => _release(d.primaryVelocity ?? 0),
              child: widget.child,
            ),
          ),
        ),
      );
}

/// The round ✕ of every window: white, 44 to the eye, 48 to the finger.
class SheetClose extends StatelessWidget {
  const SheetClose({super.key, this.onPressed});

  static double size(BuildContext context) => SheetRound.size(context);
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SheetRound(
    icon: AppIcons.x,
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
  );
}

/// A white round button at the top of a window.
class SheetRound extends StatelessWidget {
  const SheetRound({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconSize = 18,
  });

  /// The white round; the finger gets 48 at least.
  static double size(BuildContext context) => isRoomyScreen(context) ? 50 : 44;
  final IconData icon;
  final double iconSize;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    constraints: BoxConstraints.tight(Size.square(math.max(48, size(context)))),
    padding: EdgeInsets.zero,
    onPressed: onPressed,
    icon: Container(
      width: size(context),
      height: size(context),
      decoration: floatDecoration(),
      child: Icon(icon, size: iconSize, color: Palette.text),
    ),
  );
}

/// Top of a window, always in view: the round ✕ first and the title in the
/// middle, as in Apple's own sheets.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.onClose, this.end});

  /// Empty when the content opens with its own title.
  final String title;
  final VoidCallback? onClose;

  /// A round button of the ✕'s own size, at the other end.
  final Widget? end;

  static double _side(BuildContext context) => isPhoneWidth(context)
      ? 14
      : isRoomyScreen(context)
      ? 17
      : 15;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      _side(context),
      isPhoneWidth(context) ? 16 : _side(context),
      _side(context),
      isPhoneWidth(context) ? 8 : (isRoomyScreen(context) ? 12 : 10),
    ),
    child: Row(
      children: [
        SheetClose(onPressed: onClose),
        const SizedBox(width: Space.s),
        Expanded(
          child: Semantics(
            header: title.isNotEmpty,
            child: BalancedText(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 17,
                height: headLine(context, 1.25),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        // As wide as the ✕, so the title is in the true middle.
        SizedBox(
          width: Space.sm + SheetClose.size(context),
          child: end == null
              ? null
              : Align(alignment: AlignmentDirectional.centerEnd, child: end),
        ),
      ],
    ),
  );
}

/// A centred title of one or two lines of nearly the same length, like the
/// web's « text-wrap: balance »: never one lonely word on the second line.
class BalancedText extends StatelessWidget {
  const BalancedText(this.data, {super.key, this.style});
  final String data;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final p = TextPainter(
        text: TextSpan(
          text: data,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 2,
      )..layout(maxWidth: box.maxWidth);
      var width = box.maxWidth;
      if (p.computeLineMetrics().length == 2 && !p.didExceedMaxLines) {
        // The narrowest width that still holds it on two lines.
        var low = box.maxWidth / 2;
        while (width - low > 1) {
          final mid = (low + width) / 2;
          p.layout(maxWidth: mid);
          if (p.didExceedMaxLines) {
            low = mid;
          } else {
            width = mid;
          }
        }
      }
      p.dispose();
      return Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width.ceilToDouble()),
          child: Text(
            data,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      );
    },
  );
}

/// A detail in a sheet (phones) or a centred window: the round ✕ stays in
/// view over [child], which scrolls.
Future<T?> showDetailSheet<T>({
  required BuildContext context,
  required Widget child,
  double maxWidth = 560,
  String title = '',
  bool instead = false,
}) => showAppDialog<T>(
  context: context,
  instead: instead,
  builder: (_) => SheetFrame(
    maxWidth: maxWidth,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(title: title),
        Flexible(child: child),
      ],
    ),
  ),
);

/// One answer of an [showAppAlert].
class AlertAction<T> {
  const AlertAction(
    this.label,
    this.value, {
    this.main = false,
    this.destructive = false,
  });
  final String label;
  final T? value;
  final bool main;
  final bool destructive;
}

/// A question that must be answered, in the same window as everything else:
/// a sheet on phones, a centred box elsewhere. Its close button is the « no »,
/// so [actions] only holds what can be done.
Future<T?> showAppAlert<T>({
  required BuildContext context,
  required String title,
  required String message,
  String? detail,
  required List<AlertAction<T>> actions,
  bool instead = false,
}) => showDetailSheet<T>(
  context: context,
  title: title,
  maxWidth: 460,
  instead: instead,
  child: _AppAlert<T>(message: message, detail: detail, actions: actions),
);

class _AppAlert<T> extends StatelessWidget {
  const _AppAlert({
    required this.message,
    required this.detail,
    required this.actions,
  });
  final String message;

  /// A quieter line under the question.
  final String? detail;
  final List<AlertAction<T>> actions;

  static Widget _answer<T>(BuildContext context, AlertAction<T> a) =>
      PillButton(
        label: a.label,
        expand: true,
        height: 52,
        kind: a.destructive ? PillKind.danger : PillKind.gold,
        onPressed: () => Navigator.of(context).pop(a.value),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final phone = isPhoneWidth(context);
    return SingleChildScrollView(
      padding: phone
          ? const EdgeInsets.fromLTRB(Space.m, 8, Space.m, 14)
          : const EdgeInsets.fromLTRB(25, 9.5, 25, 25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrueLines(
            size: 15,
            height: readLine(context),
            child: Text(
              message,
              style: text.bodyLarge?.copyWith(
                fontSize: 15,
                height: readLine(context),
              ),
            ),
          ),
          if (detail case final d?)
            TrueLines(
              size: 15,
              height: readLine(context),
              child: Text(
                d,
                style: text.bodyLarge?.copyWith(
                  fontSize: 15,
                  height: readLine(context),
                  color: Palette.muted,
                ),
              ),
            ),
          Padding(padding: EdgeInsets.only(top: phone ? 26 : 28.5)),
          if (phone)
            for (final (i, a) in actions.indexed) ...[
              if (i > 0) const Padding(padding: EdgeInsets.only(top: 10)),
              _answer(context, a),
            ]
          else
            // Side by side, the main answer last.
            Row(
              spacing: 10,
              children: [
                for (final a in actions.reversed)
                  Expanded(child: _answer(context, a)),
              ],
            ),
        ],
      ),
    );
  }
}

/// The window that opened last, and from where.
(WeakReference<BuildContext>, ModalRoute<Object?>)? _opening;

/// [showDialog] with the frosted backdrop and a gentle rise.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  // Kept so call sites read like showDialog; the scrim is the app's own.
  Color? barrierColor,

  /// A next step takes the place of the window it comes from, which is back
  /// if one gives up and [back] is true.
  bool instead = false,
  bool back = true,
}) {
  // Two quick taps on the same card open one window, not two veils.
  final last = _opening?.$2;
  if (identical(_opening?.$1.target, context) &&
      last!.isActive &&
      last.animation?.status == AnimationStatus.forward) {
    return Future.value();
  }
  final nav = Navigator.of(context, rootNavigator: true);
  final under = instead ? ModalRoute.of(context) : null;
  final before = under is _FrostedDialogRoute ? under : null;
  final route = _FrostedDialogRoute<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
    barrierColor: before == null ? Modal.scrim : Colors.transparent,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    themes: InheritedTheme.capture(from: context, to: nav.context),
  );
  _opening = (WeakReference(context), route);
  if (before == null) return nav.push<T>(route);
  before.aside.value = true;
  return nav.push<T>(route).then((v) {
    if (v == null && back) {
      before.aside.value = false;
    } else if (before.isCurrent) {
      // The step is done: nothing to come back to.
      nav.pop();
    } else if (before.isActive) {
      nav.removeRoute(before);
    }
    return v;
  });
}

class _FrostedDialogRoute<T> extends DialogRoute<T> {
  _FrostedDialogRoute({
    required super.context,
    required super.builder,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
    super.themes,
  });

  bool get _sheet => isPhoneWidth(navigator!.context);

  /// Out of sight while its next step is open.
  final aside = ValueNotifier(false);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => ValueListenableBuilder(
    valueListenable: aside,
    builder: (context, away, child) => IgnorePointer(
      ignoring: away,
      child: AnimatedOpacity(
        opacity: away ? 0 : 1,
        duration: const Duration(milliseconds: 180),
        child: child,
      ),
    ),
    child: super.buildPage(context, animation, secondaryAnimation),
  );

  @override
  void dispose() {
    aside.dispose();
    super.dispose();
  }

  @override
  Duration get transitionDuration => Duration(milliseconds: _sheet ? 460 : 380);

  /// Leaving is quicker than arriving.
  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: _sheet ? 300 : 200);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Motion.out,
      reverseCurve: Curves.easeInCubic,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: curved, child: child);
    }
    // Phones: the window is a sheet, so it rises from the bottom edge on
    // Apple's sheet curve: fast, then a long soft landing, no bounce.
    if (isPhoneWidth(context)) {
      return SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: Motion.sheet,
            reverseCurve: Motion.sheetAway.flipped,
          ),
        ),
        child: child,
      );
    }
    // Wider screens: the window grows out of the card or button that was
    // tapped (Apple's card-to-detail), and shrinks back into it.
    final size = MediaQuery.sizeOf(context);
    final from = TapOrigin.recent;
    final alignment = from == null
        ? Alignment.center
        : Alignment(
            (from.dx / size.width * 2 - 1).clamp(-1.0, 1.0),
            (from.dy / size.height * 2 - 1).clamp(-1.0, 1.0),
          );
    final grow = CurvedAnimation(
      parent: animation,
      curve: Motion.spring,
      reverseCurve: Motion.away.flipped,
    );
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: const Interval(0, .53, curve: Curves.easeOut),
        reverseCurve: Motion.away.flipped,
      ),
      child: ScaleTransition(
        alignment: alignment,
        scale: Tween(begin: from == null ? .94 : .82, end: 1.0).animate(grow),
        child: child,
      ),
    );
  }
}

/// Where the last tap landed, so a window can grow out of the card that
/// opened it. Fed by [TapOriginRecorder] at the app's root.
abstract final class TapOrigin {
  static Offset? _at;
  static DateTime? _when;

  /// The tap, if it happened in the last half second.
  static Offset? get recent {
    final w = _when;
    if (w == null || DateTime.now().difference(w).inMilliseconds > 600) {
      return null;
    }
    return _at;
  }

  static void record(Offset p) {
    _at = p;
    _when = DateTime.now();
  }
}

/// Records every pointer down without taking part in hit testing.
class TapOriginRecorder extends StatelessWidget {
  const TapOriginRecorder({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (e) => TapOrigin.record(e.localPosition),
    child: child,
  );
}
