import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';
import '../theme/tokens.dart';

/// Every modal in the app opens over a frosted, dimmed backdrop so the eye
/// goes straight to it: the page behind blurs and darkens as it rises.
abstract final class Modal {
  static Color get scrim => Palette.scrim;
  static const blur = 18.0;
}

/// Whether modals may blur the page behind them: only on desktop-class
/// screens (web or desktop, 1000 px and wider), where the GPU has room.
bool frostedBackdrop(BuildContext context) {
  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return !mobile && MediaQuery.sizeOf(context).width >= 1000;
}

class _Vignette extends StatelessWidget {
  const _Vignette();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        radius: 1.1,
        colors: [
          Colors.black.withValues(alpha: 0.0),
          Palette.scrim.withValues(alpha: .25),
        ],
      ),
    ),
    child: SizedBox.expand(),
  );
}

/// Under this width a window becomes a bottom sheet.
bool isPhoneWidth(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 600;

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
  });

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
        insetPadding: const EdgeInsets.all(16),
        // No rail lane in a window: it left a 14 px gap beside the card.
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.sheet),
                boxShadow: Elevation.lifted,
              ),
              child: Material(
                color: Palette.sheet,
                clipBehavior: Clip.antiAlias,
                shape: RoundedSuperellipseBorder(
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
              shape: RoundedSuperellipseBorder(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(Radii.sheet),
                ),
                // By night the sheet needs its own rim over the dimmed page.
                side: Scheme.current.isDark
                    ? BorderSide(color: Palette.edge)
                    : BorderSide.none,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: SafeArea(top: false, child: child),
                  ),
                  // Handle: shows the sheet can be pulled down.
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

/// The round grey ✕ of every window.
class SheetClose extends StatelessWidget {
  const SheetClose({super.key, this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    constraints: const BoxConstraints.tightFor(width: 48, height: 48),
    padding: EdgeInsets.zero,
    onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    icon: Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Palette.innerHigh,
      ),
      child: Icon(PhosphorIconsBold.x, size: 16, color: Palette.muted),
    ),
  );
}

/// Top of a window: its title and the round ✕, always in view.
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    this.leading,
    this.onClose,
  });

  /// Empty when the content opens with its own title.
  final String title;
  final Widget? leading;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneWidth(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        phone ? Space.m : Space.l,
        phone ? 16 : Space.sm,
        phone ? Space.xs : Space.sm,
        Space.xs,
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: Space.sm)],
          Expanded(
            child: Semantics(
              header: title.isNotEmpty,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 21,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: Directionality.of(context) == TextDirection.rtl
                      ? 0
                      : -.4,
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          SheetClose(onPressed: onClose),
        ],
      ),
    );
  }
}

/// A detail in a sheet (phones) or a centred window: the round ✕ stays in
/// view over [child], which scrolls.
Future<T?> showDetailSheet<T>({
  required BuildContext context,
  required Widget child,
  double maxWidth = 560,
  String title = '',
}) => showAppDialog<T>(
  context: context,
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

/// A question that must be answered: Apple's small centred alert, on every
/// screen. The safe answer comes last.
Future<T?> showAppAlert<T>({
  required BuildContext context,
  required String title,
  required String message,
  required List<AlertAction<T>> actions,
}) {
  final nav = Navigator.of(context, rootNavigator: true);
  return nav.push<T>(
    _FrostedDialogRoute<T>(
      context: context,
      alert: true,
      barrierDismissible: true,
      barrierColor: Modal.scrim,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: nav.context),
      builder: (_) =>
          _AppAlert<T>(title: title, message: message, actions: actions),
    ),
  );
}

class _AppAlert<T> extends StatelessWidget {
  const _AppAlert({
    required this.title,
    required this.message,
    required this.actions,
  });
  final String title;
  final String message;
  final List<AlertAction<T>> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(Space.l),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.sheet),
            boxShadow: Elevation.lifted,
          ),
          child: Material(
            color: Palette.card,
            clipBehavior: Clip.antiAlias,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(Radii.sheet),
              side: BorderSide(color: Palette.edge),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Space.m,
                Space.l,
                Space.m,
                Space.m,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: text.titleLarge?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      fontSize: 15,
                      color: Palette.muted,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  for (final (i, a) in actions.indexed) ...[
                    if (i > 0) const SizedBox(height: Space.s),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: a.destructive
                            ? Palette.urgentSoft
                            : a.main
                            ? Palette.ink
                            : Palette.fill,
                        foregroundColor: a.destructive
                            ? Palette.urgent
                            : a.main
                            ? Palette.onInk
                            : Palette.text,
                        textStyle: text.labelLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: a.main || a.destructive
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radii.button),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(a.value),
                      child: Text(a.label, textAlign: TextAlign.center),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [showDialog] with the frosted backdrop and a gentle rise.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  // Kept so call sites read like showDialog; the scrim is the app's own.
  Color? barrierColor,
}) {
  final nav = Navigator.of(context, rootNavigator: true);
  return nav.push<T>(
    _FrostedDialogRoute<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
      barrierColor: Modal.scrim,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: nav.context),
    ),
  );
}

class _FrostedDialogRoute<T> extends DialogRoute<T> {
  _FrostedDialogRoute({
    required super.context,
    required super.builder,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
    super.themes,
    this.alert = false,
  });

  /// A small centred question ([showAppAlert]) rather than a window.
  final bool alert;

  bool get _sheet => !alert && isPhoneWidth(navigator!.context);

  @override
  Duration get transitionDuration => Duration(
    milliseconds: alert
        ? 260
        : _sheet
        ? 460
        : 380,
  );

  /// Leaving is quicker than arriving.
  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: _sheet ? 300 : 200);

  @override
  Widget buildModalBarrier() => _frosted(animation!, super.buildModalBarrier());

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: curved, child: child);
    }
    // Alerts settle from a touch larger, as on iPhone.
    if (alert) {
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: animation.status == AnimationStatus.reverse
              ? const AlwaysStoppedAnimation(1)
              : Tween(begin: 1.12, end: 1.0).animate(curved),
          child: child,
        ),
      );
    }
    // Phones: the window is a sheet, so it rises from the bottom edge on
    // Apple's sheet curve: fast, then a long soft landing, no bounce.
    if (isPhoneWidth(context)) {
      return SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: Motion.sheet,
            reverseCurve: Motion.sheet.flipped,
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
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: const Interval(0, .6, curve: Curves.easeOut),
        reverseCurve: Curves.easeIn,
      ),
      child: ScaleTransition(
        alignment: alignment,
        scale: Tween(begin: from == null ? .94 : .82, end: 1.0).animate(grow),
        child: child,
      ),
    );
  }
}

Widget _frosted(Animation<double> animation, Widget barrier) => Stack(
  fit: StackFit.expand,
  children: [
    IgnorePointer(child: _Blur(animation)),
    barrier,
  ],
);

class _Blur extends AnimatedWidget {
  const _Blur(Animation<double> animation) : super(listenable: animation);

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeOut.transform(
      (listenable as Animation<double>).value.clamp(0.0, 1.0),
    );
    if (t == 0) return const SizedBox.expand();
    // Phones and tablets: a live blur of the whole page costs a full-screen
    // offscreen pass on every frame of the sheet's rise (the frame meter
    // showed 40-60 ms frames). The deep scrim alone isolates the modal.
    if (!frostedBackdrop(context)) {
      return Opacity(opacity: t, child: const _Vignette());
    }
    final s = Modal.blur * t;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.clamp),
      child: DecoratedBox(
        // A soft vignette so the modal's centre reads brightest.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.1,
            colors: [
              Colors.black.withValues(alpha: 0.0),
              Palette.scrim.withValues(alpha: .25),
            ],
          ),
        ),
        child: SizedBox.expand(),
      ),
    );
  }
}

/// Motion tokens shared by sheets, dialogs and cards.
abstract final class Motion {
  /// A soft spring: quick out, a hair of overshoot, settles (≈ iOS
  /// default spring, damping 0.85).
  static const Curve spring = Cubic(.2, .9, .25, 1.04);

  /// iPhone's sheet: quick start, long soft landing, never past the end.
  static const Curve sheet = Cubic(.32, .72, 0, 1);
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
    onPointerDown: (e) => TapOrigin.record(e.position),
    child: child,
  );
}
