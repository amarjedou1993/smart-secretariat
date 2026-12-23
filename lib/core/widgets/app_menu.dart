import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/tokens.dart';

/// One line of an [AppMenu].
class AppMenuItem {
  const AppMenuItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.dot,
    this.hint,
    this.checked,
    this.destructive = false,
    this.closes = true,
    this.gapAbove = false,
  });

  final String label;
  final VoidCallback onTap;

  /// Before the label, as in Apple's menus.
  final IconData? icon;

  /// A coloured dot before the label (a visitor category).
  final Color? dot;

  /// A second, smaller line.
  final String? hint;

  /// Null when the line is an action; otherwise its tick shows or not.
  final bool? checked;
  final bool destructive;

  /// False for ticks one sets several of in a row.
  final bool closes;

  /// Starts a new group: a thicker gap above.
  final bool gapAbove;
}

/// Apple's pull-down menu: a rounded white box that grows out of the button
/// it belongs to, never over it, with the ticks first, then the icons.
///
/// Every small menu of the app goes through here, so they look and move the
/// same on phones, tablets and the web.
class AppMenu extends StatefulWidget {
  const AppMenu({super.key, required this.items, required this.builder});

  final List<AppMenuItem> items;
  final Widget Function(BuildContext context, VoidCallback toggle) builder;
  @override
  State<AppMenu> createState() => _AppMenuState();
}

class _AppMenuState extends State<AppMenu> with SingleTickerProviderStateMixin {
  final _menu = MenuController();
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 120),
  );
  final _first = FocusNode(debugLabel: 'menu');

  /// Opened with a finger or the mouse: the keyboard starts at the first
  /// line, but none is lit until an arrow is pressed.
  final _box = FocusNode(debugLabel: 'menu box', skipTraversal: true);
  bool _byPointer = false;
  FocusNode? _before;

  @override
  void dispose() {
    _open.dispose();
    _first.dispose();
    _box.dispose();
    super.dispose();
  }

  void _toggle() => _menu.isOpen ? _menu.close() : _menu.open();

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return RawMenuAnchor(
      controller: _menu,
      useRootOverlay: true,
      consumeOutsideTaps: true,
      onOpen: () {
        _before = FocusManager.instance.primaryFocus;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_menu.isOpen) return;
          (_byPointer ? _box : _first).requestFocus();
          _byPointer = false;
        });
      },
      onClose: () {
        if (_before?.context?.mounted ?? false) _before!.requestFocus();
        _before = null;
      },
      onOpenRequested: (_, show) {
        show();
        still ? _open.value = 1 : _open.forward();
      },
      onCloseRequested: (hide) {
        if (still) {
          _open.value = 0;
          hide();
          return;
        }
        _open.reverse().whenComplete(() {
          if (mounted) hide();
        });
      },
      overlayBuilder: (context, info) =>
          _MenuBox(info: info, state: this, open: _open),
      builder: (context, _, _) => Listener(
        onPointerDown: (_) => _byPointer = true,
        child: widget.builder(context, _toggle),
      ),
    );
  }
}

class _MenuBox extends StatelessWidget {
  const _MenuBox({required this.info, required this.state, required this.open});
  final RawMenuOverlayInfo info;
  final _AppMenuState state;
  final Animation<double> open;

  static const _margin = 12.0;

  /// As wide as its longest line, between 230 and 320.
  static double _width(BuildContext context, List<AppMenuItem> items) {
    var w = 0.0;
    for (final i in items) {
      final p = TextPainter(
        text: TextSpan(text: i.label, style: _MenuLine.words(context)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      w = math.max(
        w,
        p.width +
            46 +
            (i.checked == null ? 0 : 30) +
            (i.icon == null ? 0 : 32) +
            (i.dot == null ? 0 : 24),
      );
      p.dispose();
    }
    return w.clamp(230, items.any((i) => i.hint != null) ? 272 : 320);
  }

  @override
  Widget build(BuildContext context) {
    final items = state.widget.items;
    final at = info.anchorRect;
    final size = info.overlaySize;
    final pad = MediaQuery.paddingOf(context);
    final guess = items.fold<double>(
      0,
      (h, i) => h + (i.hint == null ? 48 : 68) + (i.gapAbove ? 17 : 0),
    );
    final below = size.height - pad.bottom - _margin - at.bottom;
    final above = at.top - pad.top - _margin;
    final up = below < guess + 8 && above > below;
    final right = at.center.dx > size.width / 2;
    final width = math.min(_width(context, items), size.width - 2 * _margin);
    final left = (right ? at.right - 2 - width : at.left).clamp(
      _margin,
      math.max(_margin, size.width - _margin - width),
    );
    final box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.menu),
        boxShadow: Elevation.menu,
      ),
      child: Material(
        color: Scheme.current.isDark ? Palette.inner : Palette.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.menu),
          side: BorderSide(color: Palette.edge),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, item) in items.indexed) ...[
                // Only groups are split; lines of a group sit together.
                if (i > 0 && item.gapAbove)
                  Divider(
                    height: 17,
                    thickness: 1,
                    color: Palette.line,
                    indent: 22,
                    endIndent: 22,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: _MenuLine(
                    item: item,
                    focus: i == 0 ? state._first : null,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      if (item.closes) state._menu.close();
                      item.onTap();
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned(
          left: left.toDouble(),
          width: width,
          top: up ? null : at.bottom + 5.5,
          bottom: up ? size.height - at.top + 8 : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.max(96, (up ? above : below) - 8),
            ),
            child: TapRegion(
              groupId: info.tapRegionGroupId,
              onTapOutside: (_) => state._menu.close(),
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape):
                      state._menu.close,
                  const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                      state._box.hasPrimaryFocus
                      ? state._first.requestFocus()
                      : FocusManager.instance.primaryFocus?.nextFocus(),
                  const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                      FocusManager.instance.primaryFocus?.previousFocus(),
                },
                child: Focus(
                  focusNode: state._box,
                  child: FocusTraversalGroup(
                    child: PopIn(animation: open, child: box),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// How the web app's panels open (`@keyframes pop`): six pixels down into
/// place, hardly smaller at first. They leave with a short fade.
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> {
  late final _t = CurvedAnimation(
    parent: widget.animation,
    curve: Motion.out,
    reverseCurve: Curves.easeOut,
  );

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _t,
    child: AnimatedBuilder(
      animation: _t,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * (1 - _t.value)),
        child: Transform.scale(scale: .98 + .02 * _t.value, child: child),
      ),
      child: widget.child,
    ),
  );
}

class _MenuLine extends StatelessWidget {
  const _MenuLine({required this.item, required this.onTap, this.focus});
  final AppMenuItem item;
  final VoidCallback onTap;
  final FocusNode? focus;

  static TextStyle? words(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge
          ?.copyWith(fontSize: 16, height: 1.3, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ink = item.destructive ? Palette.urgent : Palette.text;
    return Semantics(
      button: true,
      checked: item.checked,
      child: InkWell(
        focusNode: focus,
        onTap: onTap,
        // The pressed line is a rounded band inside the box.
        borderRadius: BorderRadius.circular(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                if (item.checked != null) ...[
                  SizedBox(
                    width: 18,
                    child: (item.checked ?? false)
                        ? Icon(AppIcons.check, size: 16, color: Palette.text)
                        : null,
                  ),
                  const Padding(padding: EdgeInsetsDirectional.only(end: 10)),
                ],
                if (item.icon != null) ...[
                  Icon(item.icon, size: 20, color: ink),
                  const SizedBox(width: Space.sm),
                ],
                if (item.dot != null) ...[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: item.dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: words(context)?.copyWith(color: ink),
                      ),
                      if (item.hint != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.hint!,
                          style: text.bodySmall?.copyWith(height: 1.35),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
