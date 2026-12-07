import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';
import '../theme/tokens.dart';
import 'modal.dart';
import 'ui.dart';

/// One choice of an [AppSelect]: a label, an optional second line and an
/// optional leading picture (avatar, coloured dot, icon).
class SelectOption<T> {
  const SelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
  });
  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;
}

/// The app's select field. Looks like the other fields; a tap opens the
/// choices as a card under the field (wide screens) or a sheet (phones),
/// with a search box when the list is long and a check on the current
/// choice. Works inside a [Form] (validator, reset).
class AppSelect<T> extends FormField<T> {
  AppSelect({
    super.key,
    required String label,
    required List<SelectOption<T>> options,
    super.initialValue,
    ValueChanged<T>? onChanged,
    super.validator,
    IconData? icon,
    String? searchHint,
    bool dense = false,
  }) : super(
         builder: (field) => _SelectField<T>(
           field: field,
           label: label,
           options: options,
           onChanged: onChanged,
           icon: icon,
           searchHint: searchHint,
           dense: dense,
         ),
       );
}

class _SelectField<T> extends StatefulWidget {
  const _SelectField({
    required this.field,
    required this.label,
    required this.options,
    required this.onChanged,
    required this.icon,
    required this.searchHint,
    required this.dense,
  });
  final FormFieldState<T> field;
  final String label;
  final List<SelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final IconData? icon;
  final String? searchHint;
  final bool dense;

  @override
  State<_SelectField<T>> createState() => _SelectFieldState<T>();
}

class _SelectFieldState<T> extends State<_SelectField<T>> {
  final _menu = OverlayPortalController();
  final _link = LayerLink();
  final _group = Object();
  double _width = 320;

  SelectOption<T>? get _current =>
      widget.options.where((o) => o.value == widget.field.value).firstOrNull;

  void _pick(T value) {
    HapticFeedback.selectionClick();
    widget.field.didChange(value);
    widget.onChanged?.call(value);
  }

  Future<void> _open() async {
    if (isPhoneWidth(context)) {
      final chosen = await showAppDialog<_Choice<T>>(
        context: context,
        builder: (_) => SheetFrame(
          child: _OptionList<T>(
            title: widget.label,
            options: widget.options,
            selected: widget.field.value,
            searchHint: widget.searchHint,
            onPick: (v) =>
                Navigator.of(context, rootNavigator: true).pop(_Choice(v)),
          ),
        ),
      );
      if (chosen != null) _pick(chosen.value);
      return;
    }
    setState(_menu.show);
  }

  void _close() {
    if (_menu.isShowing) setState(_menu.hide);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = _current;
    final open = _menu.isShowing;

    final field = InputDecorator(
      isFocused: open,
      isEmpty: current == null,
      decoration: InputDecoration(
        labelText: widget.dense ? null : widget.label,
        errorText: widget.field.errorText,
        prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 20),
        suffixIcon: AnimatedRotation(
          turns: open ? .5 : 0,
          duration: const Duration(milliseconds: 200),
          child: const Icon(PhosphorIconsLight.caretDown, size: 18),
        ),
        contentPadding: widget.dense
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
            : null,
      ),
      child: current == null
          ? const SizedBox(height: 24)
          : Row(
              children: [
                if (current.leading != null) ...[
                  SizedBox(
                    height: 22,
                    child: FittedBox(child: current.leading),
                  ),
                  const SizedBox(width: Space.s),
                ],
                Expanded(
                  child: Text(
                    isolate(current.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge?.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth.isFinite ? box.maxWidth : 320;
        return CompositedTransformTarget(
          link: _link,
          child: OverlayPortal(
            controller: _menu,
            overlayChildBuilder: (_) => _dropdown(context),
            child: TapRegion(
              groupId: _group,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => open ? _close() : _open(),
                  child: Semantics(
                    button: true,
                    label: widget.label,
                    value: current?.label,
                    child: field,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _dropdown(BuildContext context) {
    // Opens downwards, or upwards when the field sits low on the screen.
    final box = this.context.findRenderObject() as RenderBox?;
    final screen = MediaQuery.sizeOf(context);
    final top = box?.localToGlobal(Offset.zero).dy ?? 0;
    final fieldHeight = box?.size.height ?? 56;
    final below = screen.height - top - fieldHeight - 16;
    final up = below < 260 && top > below;
    final maxHeight = ((up ? top : below) - 16).clamp(160.0, 380.0);

    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: up ? Alignment.topLeft : Alignment.bottomLeft,
        followerAnchor: up ? Alignment.bottomLeft : Alignment.topLeft,
        offset: Offset(0, up ? -8 : 8),
        child: TapRegion(
          groupId: _group,
          onTapOutside: (_) => _close(),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): _close,
            },
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (up ? 6 : -6) * (1 - t)),
                  child: child,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: _width,
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D3125),
                    borderRadius: BorderRadius.circular(Radii.field + 2),
                    border: Border.all(color: Palette.cardBorder),
                    boxShadow: Elevation.lifted,
                  ),
                  child: _OptionList<T>(
                    options: widget.options,
                    selected: widget.field.value,
                    searchHint: widget.searchHint,
                    onPick: (v) {
                      _close();
                      _pick(v);
                    },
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

/// Wraps a picked value, so that picking `null` ("none") differs from
/// closing the sheet.
class _Choice<T> {
  const _Choice(this.value);
  final T value;
}

class _OptionList<T> extends StatefulWidget {
  const _OptionList({
    required this.options,
    required this.selected,
    required this.onPick,
    this.title,
    this.searchHint,
  });
  final List<SelectOption<T>> options;
  final T? selected;
  final ValueChanged<T> onPick;
  final String? title;
  final String? searchHint;

  @override
  State<_OptionList<T>> createState() => _OptionListState<T>();
}

class _OptionListState<T> extends State<_OptionList<T>> {
  String _query = '';

  static String _fold(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[àâä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[îï]'), 'i')
      .replaceAll(RegExp('[ôö]'), 'o')
      .replaceAll(RegExp('[ûüù]'), 'u')
      .replaceAll(RegExp('[أإآ]'), 'ا');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final searchable = widget.options.length > 7;
    final q = _fold(_query.trim());
    final shown = q.isEmpty
        ? widget.options
        : widget.options
              .where(
                (o) =>
                    _fold(o.label).contains(q) ||
                    _fold(o.subtitle ?? '').contains(q),
              )
              .toList();
    final sheet = widget.title != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sheet)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.card,
              Space.xl2,
              Space.card,
              Space.s,
            ),
            child: Text(widget.title!, style: text.headlineSmall),
          ),
        if (searchable)
          Padding(
            padding: EdgeInsets.fromLTRB(
              sheet ? Space.card : Space.s,
              sheet ? Space.s : Space.s,
              sheet ? Space.card : Space.s,
              Space.xs,
            ),
            child: TextField(
              autofocus: !sheet,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                isDense: true,
                prefixIcon: const Icon(
                  PhosphorIconsLight.magnifyingGlass,
                  size: 18,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.symmetric(
              vertical: Space.s,
              horizontal: sheet ? Space.sm : Space.s,
            ),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final o = shown[i];
              final on = o.value == widget.selected;
              return Pressable(
                radius: 12,
                onTap: () => widget.onPick(o.value),
                semanticLabel: o.label,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: EdgeInsets.symmetric(
                    horizontal: Space.sm,
                    vertical: sheet ? Space.sm + 2 : Space.sm - 2,
                  ),
                  decoration: BoxDecoration(
                    color: on ? Palette.selected : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      if (o.leading != null) ...[
                        o.leading!,
                        const SizedBox(width: Space.sm),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isolate(o.label),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyLarge?.copyWith(
                                height: 1.3,
                                color: on ? Palette.goldLight : null,
                                fontWeight: on ? FontWeight.w600 : null,
                              ),
                            ),
                            if (o.subtitle != null)
                              Text(
                                isolate(o.subtitle!),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: on ? 1 : 0,
                        duration: const Duration(milliseconds: 160),
                        child: const Icon(
                          PhosphorIconsBold.check,
                          size: 18,
                          color: Palette.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
