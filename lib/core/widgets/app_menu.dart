import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';
import '../theme/tokens.dart';
import 'modal.dart' show Motion;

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

  /// At the end of the line, as on iPhone.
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
/// it belongs to, never over it, with the ticks first and the icons last.
///
/// Every small menu of the app goes through here, so they look and move the
/// same on phones, tablets and the web.
class AppMenu extends StatefulWidget {
  const AppMenu({
    super.key,
    required this.items,
    required this.builder,
    this.width = 272,
  });

  final List<AppMenuItem> items;
  final Widget Function(BuildContext context, VoidCallback toggle) builder;
  final double width;

  @override
  State<AppMenu> createState() => _AppMenuState();
}

class _AppMenuState extends State<AppMenu> with SingleTickerProviderStateMixin {
  final _menu = MenuController();
  late final _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 160),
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

  @override
  Widget build(BuildContext context) {
    final items = state.widget.items;
    final at = info.anchorRect;
    final size = info.overlaySize;
    final pad = MediaQuery.paddingOf(context);
    final guess = items.fold<double>(
      0,
      (h, i) => h + (i.hint == null ? 52 : 72) + (i.gapAbove ? 8 : 0),
    );
    final below = size.height - pad.bottom - _margin - at.bottom;
    final above = at.top - pad.top - _margin;
    final up = below < guess + 8 && above > below;
    final right = at.center.dx > size.width / 2;
    final width = math.min(state.widget.width, size.width - 2 * _margin);
    final left = (right ? at.right - width : at.left).clamp(
      _margin,
      math.max(_margin, size.width - _margin - width),
    );
    // Grows from the middle of its button.
    final origin = Alignment(
      (((at.center.dx - left) / width) * 2 - 1).clamp(-1.0, 1.0),
      up ? 1 : -1,
    );
    final ticks = items.any((i) => i.checked != null);
    final box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.menu),
        boxShadow: Elevation.lifted,
      ),
      child: Material(
        color: Scheme.current.isDark ? Palette.inner : Palette.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(Radii.menu),
          side: BorderSide(color: Palette.edge),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, item) in items.indexed) ...[
                if (i > 0)
                  item.gapAbove
                      ? ColoredBox(
                          color: Palette.fill,
                          child: const SizedBox(height: 8),
                        )
                      : Divider(
                          height: 1,
                          thickness: 1,
                          color: Palette.line,
                          indent: Space.card,
                        ),
                _MenuLine(
                  item: item,
                  ticks: ticks,
                  focus: i == 0 ? state._first : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (item.closes) state._menu.close();
                    item.onTap();
                  },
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
          top: up ? null : at.bottom + 8,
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
                    child: FadeTransition(
                      opacity: CurvedAnimation(
                        parent: open,
                        curve: const Interval(0, .5, curve: Curves.easeOut),
                        reverseCurve: Curves.easeIn,
                      ),
                      child: ScaleTransition(
                        alignment: origin,
                        scale: Tween(begin: .35, end: 1.0).animate(
                          CurvedAnimation(
                            parent: open,
                            curve: Motion.spring,
                            reverseCurve: Curves.easeInCubic,
                          ),
                        ),
                        child: box,
                      ),
                    ),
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

class _MenuLine extends StatelessWidget {
  const _MenuLine({
    required this.item,
    required this.ticks,
    required this.onTap,
    this.focus,
  });
  final AppMenuItem item;
  final bool ticks;
  final VoidCallback onTap;
  final FocusNode? focus;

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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              Space.card,
              Space.sm,
              Space.card,
              Space.sm,
            ),
            child: Row(
              children: [
                if (ticks) ...[
                  SizedBox(
                    width: 18,
                    child: (item.checked ?? false)
                        ? Icon(
                            PhosphorIconsBold.check,
                            size: 16,
                            color: Palette.text,
                          )
                        : null,
                  ),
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
                        style: text.bodyLarge?.copyWith(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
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
                if (item.icon != null) ...[
                  const SizedBox(width: Space.sm),
                  Icon(item.icon, size: 20, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
