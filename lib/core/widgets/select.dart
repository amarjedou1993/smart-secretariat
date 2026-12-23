import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/tokens.dart';
import '../../l10n/app_localizations.dart';
import '../../features/reception/reception_ui.dart' show EmptyState;
import 'app_shell.dart' show SearchField;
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
    bool dense = false,
  }) : super(
         builder: (field) => _SelectField<T>(
           field: field,
           label: label,
           options: options,
           onChanged: onChanged,
           icon: icon,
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
    required this.dense,
  });
  final FormFieldState<T> field;
  final String label;
  final List<SelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final IconData? icon;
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

  /// The height of a written line, as in the text fields beside it.
  static double _line(BuildContext context) => isPhoneWidth(context)
      ? 21
      : isRoomyScreen(context)
      ? 25.6
      : 22;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = _current;
    final open = _menu.isShowing;

    final field = InputDecorator(
      // With a search in it, the list has the hand.
      isFocused: open && widget.options.length <= 7,
      isEmpty: current == null,
      decoration: InputDecoration(
        label: widget.dense ? null : FieldLabel(widget.label),
        errorText: widget.field.errorText,
        prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 20),
        suffixIcon: Padding(
          padding: EdgeInsetsDirectional.only(end: widget.dense ? 13.5 : 1.5),
          child: AnimatedRotation(
            turns: open ? .5 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(AppIcons.caretUpDown, size: 18),
          ),
        ),
        // Narrow: long roles are read whole.
        suffixIconConstraints: widget.dense
            ? const BoxConstraints(minWidth: 36, minHeight: 48)
            : null,
        contentPadding: widget.dense
            ? const EdgeInsets.fromLTRB(13, 11, 13, 11)
            : null,
      ),
      child: current == null
          ? Padding(padding: EdgeInsets.only(top: _line(context)))
          : Row(
              children: [
                // As tall as an empty field, so that they line up.
                Padding(padding: EdgeInsets.only(top: _line(context))),
                Expanded(
                  child: Text(
                    isolate(current.label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge?.copyWith(
                      height: 1.4,
                      fontSize: widget.dense ? 15 : null,
                      fontWeight: widget.dense ? FontWeight.w500 : null,
                    ),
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
    final top =
        box
            ?.localToGlobal(
              Offset.zero,
              // The screen as laid out, before a wall screen enlarges it.
              ancestor: Overlay.of(
                context,
                rootOverlay: true,
              ).context.findRenderObject(),
            )
            .dy ??
        0;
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
              duration: const Duration(milliseconds: 240),
              curve: Motion.spring,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0, 1),
                child: Transform.scale(
                  scale: .94 + .06 * t,
                  alignment: up ? Alignment.bottomCenter : Alignment.topCenter,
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
                    color: Scheme.current.isDark ? Palette.inner : Palette.card,
                    borderRadius: BorderRadius.circular(Radii.menu),
                    border: Border.all(color: Palette.edge),
                    boxShadow: Elevation.menu,
                  ),
                  child: _OptionList<T>(
                    options: widget.options,
                    selected: widget.field.value,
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
  });
  final List<SelectOption<T>> options;
  final T? selected;
  final ValueChanged<T> onPick;
  final String? title;

  @override
  State<_OptionList<T>> createState() => _OptionListState<T>();
}

class _OptionListState<T> extends State<_OptionList<T>> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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

    final list = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sheet) SheetHeader(title: widget.title!),
        if (searchable)
          Padding(
            padding: sheet
                ? const EdgeInsets.fromLTRB(Space.m, 10, Space.m, 4)
                : const EdgeInsets.fromLTRB(Space.s, Space.s, Space.s, 17.5),
            child: SearchField(
              controller: _search,
              autofocus: !sheet,
              tall: !sheet,
              trim: sheet ? 0 : 1,
              width: double.infinity,
              hint: AppLocalizations.of(context).searchButton,
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, 24),
            child: EmptyState(
              icon: AppIcons.magnifyingGlass,
              message: AppLocalizations.of(context)
                  .searchNoResult(_query.trim()),
            ),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: sheet
                  ? EdgeInsets.fromLTRB(
                      Space.m,
                      searchable ? 12 : 10,
                      Space.m,
                      24,
                    )
                  : EdgeInsets.zero,
              itemCount: sheet ? 1 : shown.length,
              itemBuilder: (context, i) => sheet
                  ? Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: cardDecoration(context),
                      padding: const EdgeInsets.all(1),
                      child: Column(
                        children: [
                          for (final (i, o) in shown.indexed)
                            _line(text, o, i > 0 ? shown[i - 1] : null),
                        ],
                      ),
                    )
                  : _line(text, shown[i], i > 0 ? shown[i - 1] : null),
            ),
          ),
      ],
    );
    if (!sheet || !searchable) return list;
    // A long list keeps its height while one searches it.
    return SizedBox(height: MediaQuery.sizeOf(context).height, child: list);
  }

  /// One choice: its picture, its name, and a tick when it is the one.
  Widget _line(TextTheme text, SelectOption<T> o, SelectOption<T>? above) {
    final on = o.value == widget.selected;
    final line = Semantics(
      selected: on,
      child: Pressable(
        radius: 0,
        onTap: () => widget.onPick(o.value),
        semanticLabel: o.label,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          color: Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: 10,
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
                    TrueLines(
                      size: 16,
                      height: 1.3,
                      child: Text(
                        isolate(o.label),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge?.copyWith(
                          fontSize: 16,
                          height: 1.3,
                          fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (o.subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: TrueLines(
                          size: 13,
                          height: 1.35,
                          child: Text(
                            isolate(o.subtitle!),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(height: 1.35),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (on) ...[
                const SizedBox(width: Space.sm),
                Icon(AppIcons.check, size: 18, color: Palette.gold),
              ],
            ],
          ),
        ),
      ),
    );
    if (above == null) return line;
    // The line is drawn over the row and takes no room of its own.
    return Stack(
      children: [
        line,
        PositionedDirectional(
          top: 0,
          start: above.leading == null ? Space.m : 68,
          end: Space.m,
          child: Container(height: 1, color: Palette.line),
        ),
      ],
    );
  }
}
