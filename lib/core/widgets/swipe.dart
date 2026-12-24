import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/cleared.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/tokens.dart';
import 'modal.dart' show isPhoneWidth;

/// A row one can swipe away, as in the iPhone's Mail and as on the web
/// (ui/Swipe.tsx): a little opens the red button, far or fast removes it. A
/// mouse gets a small round button on the row.
class SwipeRow extends ConsumerStatefulWidget {
  SwipeRow({
    required this.clear,
    required this.child,
    this.free = false,
    this.radius = 0,
    this.gapBelow = 0,
  }) : super(key: ValueKey('swipe-${clear?.key}'));

  /// Without it, a plain row.
  final Clearable? clear;
  final Widget child;

  /// A card of its own: the red is a capsule beside it.
  final bool free;
  final double radius;

  /// The room under the card that belongs to the list, left out of the red.
  final double gapBelow;

  @override
  ConsumerState<SwipeRow> createState() => _SwipeRowState();
}

class _SwipeRowState extends ConsumerState<SwipeRow>
    with TickerProviderStateMixin {
  /// How far a row stays open, on its red button.
  static const _rest = 84.0;

  /// Only one row is open at a time.
  static _SwipeRowState? _opened;

  late final _by = AnimationController.unbounded(vsync: this);
  late final _fold = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 260),
  );
  final _group = Object();
  double _width = 1;
  bool _open = false;
  bool _hover = false;
  bool _far = false;

  @override
  void dispose() {
    if (_opened == this) _opened = null;
    _by.dispose();
    _fold.dispose();
    super.dispose();
  }

  Future<void> _slide(double to) => MediaQuery.disableAnimationsOf(context)
      ? Future.sync(() => _by.value = to)
      : _by.animateTo(
          to,
          duration: const Duration(milliseconds: 380),
          curve: const Cubic(.32, .72, 0, 1),
        );

  void _close() {
    if (_opened == this) _opened = null;
    if (!mounted) return;
    setState(() => _open = false);
    unawaited(_slide(0));
  }

  Future<void> _remove() async {
    final what = widget.clear;
    if (what == null) return;
    HapticFeedback.mediumImpact();
    if (_opened == this) _opened = null;
    final service = ref.read(clearServiceProvider);
    final l = AppLocalizations.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    setState(() => _open = false);
    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(_slide(_width));
      await Future<void>.delayed(const Duration(milliseconds: 160));
      if (mounted) await _fold.reverse().orCancel.catchError((_) {});
    }
    try {
      await clearWithUndo(overlay, service, l, [what]);
    } catch (_) {
      if (mounted) {
        _by.value = 0;
        _fold.value = 1;
      }
      rethrow;
    }
    // Put back while still here (« Rétablir »).
    if (mounted) {
      _by.value = 0;
      _fold.value = 1;
    }
  }

  void _end(double speed) {
    final by = _by.value;
    _far = false;
    if (by > _width * .5 || (by > _rest && speed > 900)) {
      unawaited(_remove());
    } else if (by > _rest * .6 || (by > 20 && speed > 400)) {
      if (_opened != this) _opened?._close();
      _opened = this;
      setState(() => _open = true);
      unawaited(_slide(_rest));
    } else {
      _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.clear == null) return widget.child;
    final l = AppLocalizations.of(context);
    final way = Directionality.of(context) == TextDirection.rtl ? 1.0 : -1.0;
    final gap = widget.free ? 8.0 : 0.0;
    return SizeTransition(
      sizeFactor: _fold,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: _fold,
        child: Semantics(
          customSemanticsActions: {
            CustomSemanticsAction(label: l.remove): _remove,
          },
          child: TapRegion(
            groupId: _group,
            enabled: _open,
            onTapOutside: (_) => _close(),
            child: MouseRegion(
              onEnter: (e) {
                if (e.kind == PointerDeviceKind.mouse) {
                  setState(() => _hover = true);
                }
              },
              onExit: (_) => setState(() => _hover = false),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) {
                  if (_opened != this) _opened?._close();
                  _by.stop();
                },
                onHorizontalDragUpdate: (d) {
                  final by = (_by.value + d.primaryDelta! * way).clamp(
                    0.0,
                    _width,
                  );
                  // A tap in the hand where letting go removes it.
                  if ((by > _width * .5) != _far) {
                    _far = !_far;
                    HapticFeedback.selectionClick();
                  }
                  _by.value = by;
                },
                onHorizontalDragEnd: (d) =>
                    _end((d.primaryVelocity ?? 0) * way),
                onHorizontalDragCancel: () {
                  if (!_open && _by.value > 0) _close();
                },
                child: LayoutBuilder(
                  builder: (context, box) {
                    if (box.maxWidth.isFinite) _width = box.maxWidth;
                    return AnimatedBuilder(
                      animation: _by,
                      child: widget.child,
                      builder: (context, child) {
                        final by = _by.value;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(
                            by == 0 ? 0 : widget.radius,
                          ),
                          clipBehavior: by == 0 ? Clip.none : Clip.antiAlias,
                          child: Stack(
                            clipBehavior: Clip.none,
                            fit: StackFit.passthrough,
                            children: [
                              Transform.translate(
                                offset: Offset(by * way, 0),
                                // Open, a tap on the row closes it.
                                child: GestureDetector(
                                  onTap: _open ? _close : null,
                                  child: AbsorbPointer(
                                    absorbing: _open,
                                    child: child,
                                  ),
                                ),
                              ),
                              if (by > gap)
                                PositionedDirectional(
                                  end: 0,
                                  top: 0,
                                  bottom: widget.gapBelow,
                                  width: by - gap,
                                  child: _Red(
                                    label: l.remove,
                                    width: _rest - gap,
                                    radius: widget.free ? 22 : widget.radius,
                                    onTap: _remove,
                                  ),
                                ),
                              if (_hover && by == 0)
                                PositionedDirectional(
                                  start: 5,
                                  top: 5,
                                  child: _Round(
                                    label: l.remove,
                                    onTap: _remove,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Red extends StatelessWidget {
  const _Red({
    required this.label,
    required this.width,
    required this.radius,
    required this.onTap,
  });
  final String label;
  final double width;
  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Palette.redFill,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          minWidth: width,
          minHeight: 0,
          maxWidth: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.trash, size: 20, color: Palette.onRed),
              const Padding(padding: EdgeInsets.only(top: 3)),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: Palette.onRed,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// With a mouse, as on a Mac.
class _Round extends StatelessWidget {
  const _Round({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.card,
          border: Border.all(color: Palette.edge),
          boxShadow: Elevation.lifted,
        ),
        child: Icon(AppIcons.trash, size: 15, color: Palette.urgent),
      ),
    ),
  );
}

/// Takes [items] out of this account's lists, then says so with a way back.
Future<void> clearWithUndo(
  OverlayState overlay,
  ClearService service,
  AppLocalizations l,
  List<Clearable> items,
) async {
  await service.clear(items);
  if (!overlay.mounted) return;
  _UndoToast.show(
    overlay,
    text: l.removedToast(items.length),
    action: l.undo,
    onAction: () => service.putBack(items),
  );
}

/// The web's message, dark by day and light by night, above any open panel.
class _UndoToast extends StatefulWidget {
  const _UndoToast({
    super.key,
    required this.text,
    required this.action,
    required this.onAction,
    required this.onDone,
  });
  final String text;
  final String action;
  final VoidCallback onAction;
  final VoidCallback onDone;

  static OverlayEntry? _shown;

  static void show(
    OverlayState overlay, {
    required String text,
    required String action,
    required VoidCallback onAction,
  }) {
    _hide(_shown);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _UndoToast(
        key: ObjectKey(entry),
        text: text,
        action: action,
        onAction: onAction,
        onDone: () => _hide(entry),
      ),
    );
    _shown = entry;
    overlay.insert(entry);
  }

  static void _hide(OverlayEntry? e) {
    if (e == null || _shown != e) return;
    _shown = null;
    if (e.mounted) e.remove();
    e.dispose();
  }

  @override
  State<_UndoToast> createState() => _UndoToastState();
}

class _UndoToastState extends State<_UndoToast> {
  late final _timer = Timer(const Duration(seconds: 7), widget.onDone);

  @override
  void initState() {
    super.initState();
    _timer.isActive;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return PositionedDirectional(
      start: 16,
      end: 16,
      bottom: MediaQuery.paddingOf(context).bottom + (wide ? 28 : 92),
      child: Center(
        heightFactor: 1,
        child: TapRegion(
          // « Undo » belongs to the panel that is open.
          groupId: undoTapGroup,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 300),
            curve: Motion.out,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - t)),
                child: child,
              ),
            ),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Material(
                color: Scheme.current.ink,
                borderRadius: BorderRadius.circular(14),
                shadowColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 18, end: 18),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          widget.text,
                          style: TextStyle(
                            fontSize: isPhoneWidth(context) ? 15 : 16,
                            fontWeight: FontWeight.w500,
                            color: Scheme.current.onInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: () {
                          widget.onAction();
                          widget.onDone();
                        },
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 64),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: Color.lerp(
                            Palette.gold,
                            Scheme.current.onInk,
                            .55,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(widget.action),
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

/// Panels that close at a tap outside share this group with the message.
const undoTapGroup = 'undo';
