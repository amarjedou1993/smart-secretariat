import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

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
/// sheet that rises from the bottom, takes the full width, shows a handle
/// and closes with a downward fling, the way native apps do.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.decorate = true,
    this.onClose,
    this.heroTag,
  });

  final Widget child;
  final double maxWidth;

  /// On phones, the tapped card (wrapped in [cardHero] with the same tag)
  /// grows into this sheet. Open it with [showCardSheet].
  final Object? heroTag;

  /// False when [child] draws its own card (it is then only placed).
  final bool decorate;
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
            child: decorate
                ? Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Palette.card,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Palette.text.withValues(alpha: 0.08),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 40,
                          offset: Offset(0, 18),
                        ),
                      ],
                    ),
                    child: child,
                  )
                : child,
          ),
        ),
      );
    }
    const radius = BorderRadius.vertical(top: Radius.circular(28));
    final media = MediaQuery.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        // Rides above the keyboard.
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (media.size.height - media.viewInsets.bottom) * .94,
          ),
          child: _maybeHero(
            heroTag,
            Material(
              color: Palette.card,
              shape: const RoundedRectangleBorder(borderRadius: radius),
              clipBehavior: Clip.antiAlias,
              elevation: 0,
              child: Stack(
                children: [
                  MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: SafeArea(
                      top: false,
                      child: heroTag == null ? child : _LateFade(child: child),
                    ),
                  ),
                  // Handle: shows the sheet can be pulled down.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 28,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onVerticalDragEnd: (d) {
                        if ((d.primaryVelocity ?? 0) > 300) {
                          (onClose ?? () => Navigator.of(context).maybePop())();
                        }
                      },
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Palette.text.withValues(alpha: 0.35),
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

Color get _sheetColor => Palette.card;
const _sheetTop = BorderRadius.vertical(top: Radius.circular(28));

Widget _maybeHero(Object? tag, Widget child) => tag == null
    ? child
    : Hero(tag: tag, flightShuttleBuilder: _surfaceShuttle(null), child: child);

/// While a card flies into its sheet (or back), only its surface travels:
/// a night-green panel whose corners morph between card and sheet, like
/// the container transform of native apps. The content fades in after.
HeroFlightShuttleBuilder _surfaceShuttle(double? cardRadius) =>
    (context, animation, direction, from, to) {
      final card = (direction == HeroFlightDirection.push ? from : to).widget;
      final r =
          cardRadius ??
          (card is Hero && card.child is _CardRadius
              ? (card.child as _CardRadius).radius
              : 24.0);
      return AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(animation.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(Palette.innerHigh, _sheetColor, t),
              borderRadius: BorderRadius.lerp(
                BorderRadius.circular(r),
                _sheetTop,
                t,
              ),
              border: Border.all(color: Palette.text.withValues(alpha: 0.14)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 40,
                  offset: Offset(0, 18),
                ),
              ],
            ),
          );
        },
      );
    };

/// Marks a list card as the start of a card-to-sheet transition.
Widget cardHero({
  required Object tag,
  required Widget child,
  double radius = 24,
}) => Hero(
  tag: tag,
  flightShuttleBuilder: _surfaceShuttle(radius),
  // Keeps the card visually in place while the route above is built.
  child: _CardRadius(
    radius,
    child: Material(type: MaterialType.transparency, child: child),
  ),
);

class _CardRadius extends StatelessWidget {
  const _CardRadius(this.radius, {required this.child});
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Opens [builder] in a [SheetFrame]. On phones the card wrapped in
/// [cardHero] with [tag] grows into the sheet; elsewhere a centred window.
Future<T?> showCardSheet<T>({
  required BuildContext context,
  required Object tag,
  required Widget Function(BuildContext context, Object? heroTag) builder,
}) {
  if (!isPhoneWidth(context)) {
    return showAppDialog<T>(
      context: context,
      builder: (context) => builder(context, null),
    );
  }
  return showHeroSheet<T>(
    context: context,
    builder: (context, _) => builder(context, tag),
  );
}

/// A detail in a sheet: grown from its list card when [heroTag] names a
/// [cardHero] on screen (phones), else a plain sheet or centred window.
Future<T?> showDetailSheet<T>({
  required BuildContext context,
  required Widget child,
  Object? heroTag,
  double maxWidth = 560,
}) {
  if (heroTag == null) {
    return showAppDialog<T>(
      context: context,
      builder: (_) => SheetFrame(maxWidth: maxWidth, child: child),
    );
  }
  return showCardSheet<T>(
    context: context,
    tag: heroTag,
    builder: (_, tag) =>
        SheetFrame(heroTag: tag, maxWidth: maxWidth, child: child),
  );
}

/// Content of a hero sheet: appears once the surface has landed.
class _LateFade extends StatelessWidget {
  const _LateFade({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 620),
    curve: const Interval(.62, 1, curve: Curves.easeOut),
    builder: (context, v, child) => Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: child),
    ),
    child: child,
  );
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

/// [showModalBottomSheet] with the frosted backdrop.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  ShapeBorder? shape,
  bool isScrollControlled = false,
}) {
  final nav = Navigator.of(context, rootNavigator: true);
  return nav.push<T>(
    _FrostedSheetRoute<T>(
      builder: builder,
      capturedThemes: InheritedTheme.capture(from: context, to: nav.context),
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      backgroundColor: backgroundColor,
      shape: shape,
      modalBarrierColor: Modal.scrim,
      isScrollControlled: isScrollControlled,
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
  });

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);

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
    // Phones: the window is a sheet, so it rises from the bottom edge, on
    // a soft spring.
    if (isPhoneWidth(context)) {
      return SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: Motion.spring,
            reverseCurve: Curves.easeInCubic,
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

class _FrostedSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _FrostedSheetRoute({
    required super.builder,
    super.capturedThemes,
    super.barrierLabel,
    super.backgroundColor,
    super.shape,
    super.modalBarrierColor,
    required super.isScrollControlled,
  });

  @override
  Widget buildModalBarrier() => _frosted(animation!, super.buildModalBarrier());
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

/// A sheet that a [Hero] can fly into: the tapped photo card grows into the
/// sheet's header while the page behind frosts over. (Popup routes such as
/// [showAppSheet] cannot host heroes, page routes can.)
Future<T?> showHeroSheet<T>({
  required BuildContext context,
  required Widget Function(BuildContext context, Animation<double> animation)
  builder,
}) => Navigator.of(context).push<T>(
  _HeroSheetRoute<T>(
    builder: builder,
    barrierLabel: MaterialLocalizations.of(context).scrimLabel,
  ),
);

class _HeroSheetRoute<T> extends PageRoute<T> {
  _HeroSheetRoute({required this.builder, required this.barrierLabel});

  final Widget Function(BuildContext, Animation<double>) builder;

  @override
  final String barrierLabel;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => Modal.scrim;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => Duration(milliseconds: 480);

  @override
  Duration get reverseTransitionDuration => Duration(milliseconds: 360);

  @override
  Widget buildModalBarrier() => _frosted(animation!, super.buildModalBarrier());

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context, animation);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

/// Motion tokens shared by sheets, dialogs and cards.
abstract final class Motion {
  /// A soft spring: quick out, a hair of overshoot, settles (≈ iOS
  /// default spring, damping 0.85).
  static const Curve spring = Cubic(.2, .9, .25, 1.04);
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
