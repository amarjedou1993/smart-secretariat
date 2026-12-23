import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/tokens.dart';

/// What the detail pane shows: one item, by id.
class SplitDetail {
  const SplitDetail(this.id, this.builder);
  final String id;
  final WidgetBuilder builder;
}

/// List on the start side, the chosen item's detail on the end side, on
/// wide windows (like a mail app). Below [minWidth] it is just the list,
/// and items open in sheets as before.
///
/// Cards inside the list ask [compactCards]; detail openers call
/// [openDetail] first and fall back to their sheet when it answers false.
class SplitPane extends StatefulWidget {
  const SplitPane({
    super.key,
    required this.list,
    this.initial,
    this.placeholder,
    this.minWidth = 720,
    this.detailTop = 0,
  });

  /// Space above the detail pane, so it starts level with the first card
  /// when the list opens with a section heading.
  final double detailTop;

  /// The scrolling list (usually a ListView).
  final Widget list;

  /// Shown until the person picks an item: usually the first one, so the
  /// pane is never empty when there is something to show.
  final SplitDetail? initial;

  /// Shown when there is nothing at all.
  final Widget? placeholder;
  final double minWidth;

  @override
  State<SplitPane> createState() => _SplitPaneState();
}

class _SplitPaneState extends State<SplitPane> {
  final _picked = ValueNotifier<SplitDetail?>(null);

  @override
  void dispose() {
    _picked.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // An upright tablet keeps the list whole.
        if (box.maxWidth < widget.minWidth ||
            MediaQuery.sizeOf(context).width < 1000) {
          return widget.list;
        }
        final paneWidth = ((box.maxWidth - 38) / 2.34).clamp(320.0, 720.0);
        return ValueListenableBuilder<SplitDetail?>(
          valueListenable: _picked,
          builder: (context, picked, _) {
            final shown = picked ?? widget.initial;
            // Nothing to show beside it: the list takes the whole page.
            if (shown == null && widget.placeholder == null) {
              return widget.list;
            }
            return _SplitScope(
              picked: _picked,
              selectedId: shown?.id,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: widget.list),
                  const Padding(padding: EdgeInsetsDirectional.only(end: 38)),
                  Container(
                    width: paneWidth,
                    padding: EdgeInsets.only(top: widget.detailTop),
                    child: _Pane(
                      detail: shown,
                      placeholder: widget.placeholder,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SplitScope extends InheritedWidget {
  const _SplitScope({
    required this.picked,
    required this.selectedId,
    required super.child,
  });
  final ValueNotifier<SplitDetail?> picked;
  final String? selectedId;

  @override
  bool updateShouldNotify(_SplitScope old) =>
      old.selectedId != selectedId || old.picked != picked;
}

/// Inside a split list: the detail lives in the pane, so list cards stay
/// light, like on a phone. An upright tablet reads the same cards.
bool compactCards(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 1000 ||
    context.dependOnInheritedWidgetOfExactType<_SplitScope>() != null;

/// The id of the item shown in the pane, to highlight its card.
String? splitSelectedId(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<_SplitScope>()?.selectedId;

/// Shows [builder] in the pane when there is one. False when the caller
/// should open its sheet instead.
bool openDetail(BuildContext context, String id, WidgetBuilder builder) {
  final scope = context.getInheritedWidgetOfExactType<_SplitScope>();
  if (scope == null) return false;
  HapticFeedback.selectionClick();
  scope.picked.value = SplitDetail(id, builder);
  return true;
}

/// A gold ring around the card whose item is in the pane.
class SplitSelectable extends StatelessWidget {
  const SplitSelectable({
    super.key,
    required this.id,
    required this.child,
    this.radius = 24,
  });
  final String id;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final on = splitSelectedId(context) == id;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: on ? Palette.gold.withValues(alpha: .7) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: child,
    );
  }
}

class _Pane extends StatelessWidget {
  const _Pane({required this.detail, this.placeholder});
  final SplitDetail? detail;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .015),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
      child: d == null
          ? KeyedSubtree(
              key: const ValueKey('_empty'),
              child: placeholder ?? const _NothingPicked(),
            )
          : KeyedSubtree(
              key: ValueKey(d.id),
              child: _InPane(child: Builder(builder: d.builder)),
            ),
    );
  }
}

class _NothingPicked extends StatelessWidget {
  const _NothingPicked();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xl),
    child: Icon(
      AppIcons.cursorClick,
      size: 40,
      color: Palette.muted.withValues(alpha: .4),
    ),
  );
}

class _InPane extends InheritedWidget {
  const _InPane({required super.child});
  @override
  bool updateShouldNotify(_InPane old) => false;
}

/// True inside the detail pane (no sheet around it to close).
bool inDetailPane(BuildContext context) =>
    context.getInheritedWidgetOfExactType<_InPane>() != null;

/// Closes the sheet the detail sits in; nothing to close in the pane.
void closeDetail(BuildContext context) {
  if (!inDetailPane(context)) Navigator.of(context).pop();
}
