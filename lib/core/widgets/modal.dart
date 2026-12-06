import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// Every modal in the app opens over a frosted, dimmed backdrop so the eye
/// goes straight to it: the page behind blurs and darkens as it rises.
abstract final class Modal {
  static const scrim = Color(0x9E03130E);
  static const blur = 18.0;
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
  Duration get transitionDuration => const Duration(milliseconds: 220);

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
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween(begin: .96, end: 1.0).animate(curved),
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
    final s = Modal.blur * t;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: s, sigmaY: s, tileMode: TileMode.clamp),
      child: const DecoratedBox(
        // A soft vignette so the modal's centre reads brightest.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            radius: 1.1,
            colors: [Color(0x00000000), Color(0x55010A07)],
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
  Duration get transitionDuration => const Duration(milliseconds: 480);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 360);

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
