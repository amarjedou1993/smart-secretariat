import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';
import '../directory/people_pick.dart' show RoundTick;

import '../../core/theme/app_icons.dart';

import '../../app/admin.dart';
import '../../app/providers.dart';
import '../../app/reception.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';
import '../../core/widgets/modal.dart';

/// Super-admin: visitor categories, their priority in the queue and the
/// alert the minister gets when such a visitor arrives.
class VisitorCategoriesScreen extends ConsumerWidget {
  const VisitorCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final items = ref.watch(visitorCategoriesProvider).value ?? const [];

    final phone = isPhoneWidth(context);
    final add = PillButton(
      label: l.addVisitorCategory,
      icon: const Icon(AppIcons.plus, size: 20),
      onPressed: () => _edit(context, null),
    );
    return AppShell(
      location: '/admin/visitor-categories',
      title: l.visitorCategoriesTitle,
      subtitle: l.visitorCategoriesSubtitle,
      actions: phone ? const [] : [add],
      child: phone
          ? PageListView(
              padding: EdgeInsets.only(bottom: pageEndPadding(context)),
              children: [
                PageTools([add]),
                BoxSection(
                  rows: true,
                  heading: SectionHeading(
                    label: l.categoriesTab,
                    count: items.length,
                    tone: BoxTone.waiting,
                    icon: AppIconsFill.identificationBadge,
                  ),
                  child: Column(
                    children: [
                      for (final (i, c) in items.indexed)
                        GroupedItem(
                          index: i,
                          child: _PhoneCategory(
                            category: c,
                            onTap: () => _edit(context, c),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            )
          : TableFrame(
              columns: [
                TCol(l.colCategory, flex: 3),
                TCol(l.priorityLabel, flex: 2, minWidth: 520),
                TCol(l.alertLabel, flex: 2),
                TCol(l.colOptions, flex: 3, minWidth: 820),
              ],
              rowCount: items.length,
              onTapRow: (r) => _edit(context, items[r]),
              cell: (context, r, c) {
                final cat = items[r];
                return switch (c) {
                  0 => Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: categoryColor(cat).withValues(alpha: .14),
                          border: Border.all(
                            color: categoryColor(cat).withValues(alpha: .6),
                          ),
                        ),
                        child: Icon(
                          categoryIcon(cat),
                          size: 20,
                          color: categoryColor(cat),
                        ),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(cat.nameFr, style: text.titleMedium),
                            Text(
                              cat.nameAr,
                              style: text.bodySmall?.copyWith(
                                fontFamily: Fonts.arabic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  1 => PriorityDots(value: cat.priority),
                  2 => Pill(
                    label: alertName(l, cat.alert),
                    color: categoryColor(cat),
                    filled: cat.alert == AlertStyle.special,
                  ),
                  _ => Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (cat.bypassDoNotDisturb)
                        Pill(
                          label: l.bypassDndShort,
                          icon: AppIcons.bellSimpleSlash,
                          color: Palette.muted,
                        ),
                      if (cat.notifySecretariatOnReschedule)
                        Pill(
                          label: l.notifyRescheduleShort,
                          icon: AppIcons.clockClockwise,
                          color: Palette.muted,
                        ),
                    ],
                  ),
                };
              },
            ),
    );
  }

  void _edit(BuildContext context, VisitorCategory? c) => showAppDialog<void>(
    context: context,
    builder: (_) => _Editor(existing: c),
  );
}

class _PhoneCategory extends StatelessWidget {
  const _PhoneCategory({required this.category, required this.onTap});
  final VisitorCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final c = category;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(categoryIcon(c), color: categoryColor(c), size: 40),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic(context) ? c.nameAr : c.nameFr,
                        style: text.titleMedium?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: Space.xs),
                      PriorityDots(value: c.priority),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                Pill(label: alertName(l, c.alert), color: categoryColor(c)),
              ],
            ),
            if (c.notifySecretariatOnReschedule) ...[
              const SizedBox(height: Space.sm),
              Row(
                children: [
                  Icon(
                    AppIcons.arrowsLeftRight,
                    size: 16,
                    color: Palette.muted,
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(l.notifyRescheduleShort, style: text.bodySmall),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String alertName(AppLocalizations l, AlertStyle a) => switch (a) {
  AlertStyle.standard => l.alertStandard,
  AlertStyle.priority => l.alertPriority,
  AlertStyle.special => l.alertSpecial,
};

/// Five gold dots, [value] of them lit.
class PriorityDots extends StatelessWidget {
  const PriorityDots({super.key, required this.value});
  final int value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value / 5',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsetsDirectional.only(end: 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i <= value ? Palette.ink : Palette.border,
            ),
          ),
      ],
    ),
  );
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({required this.existing});
  final VisitorCategory? existing;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final _form = GlobalKey<FormState>();
  late final _fr = TextEditingController(text: widget.existing?.nameFr);
  late final _ar = TextEditingController(text: widget.existing?.nameAr);
  late int _priority = widget.existing?.priority ?? 3;
  late AlertStyle _alert = widget.existing?.alert ?? AlertStyle.standard;
  late bool _bypass = widget.existing?.bypassDoNotDisturb ?? false;
  late bool _notify = widget.existing?.notifySecretariatOnReschedule ?? false;

  @override
  void dispose() {
    _fr.dispose();
    _ar.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final id =
        widget.existing?.id ??
        _fr.text
            .trim()
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
            .replaceAll(RegExp(r'^-|-$'), '');
    ref.read(auditProvider).record(AuditAction.categorySaved, _fr.text.trim());
    await ref
        .read(visitorCategoryRepositoryProvider)
        .save(
          VisitorCategory(
            id: id.isEmpty
                ? 'cat-${DateTime.now().millisecondsSinceEpoch}'
                : id,
            nameFr: _fr.text.trim(),
            nameAr: _ar.text.trim(),
            priority: _priority,
            alert: _alert,
            sound: widget.existing?.sound ?? 'standard',
            bypassDoNotDisturb: _bypass,
            notifySecretariatOnReschedule: _notify,
            needsDetail: widget.existing?.needsDetail ?? false,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await ref
        .read(visitorCategoryRepositoryProvider)
        .delete(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Each field says what it is missing.
    String? Function(String?) need(String message) =>
        (v) => (v == null || v.trim().isEmpty) ? message : null;
    final preview = VisitorCategory(
      id: '',
      nameFr: _fr.text,
      nameAr: _ar.text,
      priority: _priority,
      alert: _alert,
    );

    return FormDialog(
      title: widget.existing == null
          ? l.addVisitorCategory
          : l.editVisitorCategory,
      icon: AppIcons.identificationBadge,
      maxWidth: 600,
      actions: [
        if (widget.existing != null)
          TextButton(
            onPressed: _delete,
            style: TextButton.styleFrom(foregroundColor: Palette.alert),
            child: Text(l.deleteCategory),
          ),
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          height: 46,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(label: l.save, height: 46, onPressed: _save),
      ],
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldGroup(
              children: [
                TextFormField(
                  controller: _fr,
                  decoration: InputDecoration(labelText: l.nameFrLabel),
                  validator: need(l.errNameFr),
                  onChanged: (_) => setState(() {}),
                ),
                TextFormField(
                  controller: _ar,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(labelText: l.nameArLabel),
                  validator: need(l.errNameAr),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            Row(
              children: [
                FormLabel(l.priorityLabel),
                const Spacer(),
                PriorityDots(value: _priority),
              ],
            ),
            Slider(
              value: _priority.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: '$_priority',
              onChanged: (v) => setState(() => _priority = v.round()),
            ),
            const SizedBox(height: Space.m),
            FormLabel(l.alertLabel),
            const SizedBox(height: Space.s),
            Container(
              decoration: cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final a in AlertStyle.values) ...[
                    if (a.index > 0)
                      Divider(
                        height: 1,
                        color: Palette.line,
                        indent: Space.m,
                        endIndent: Space.m,
                      ),
                    _AlertOption(
                      style: a,
                      selected: _alert == a,
                      onTap: () => setState(() {
                        _alert = a;
                        if (a == AlertStyle.special) {
                          _bypass = true;
                          _notify = true;
                        }
                      }),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Space.s),
            FieldGroup(
              children: [
                SwitchRow(
                  value: _bypass,
                  onChanged: (v) => setState(() => _bypass = v),
                  title: Text(l.bypassDndLabel),
                  padding: const EdgeInsets.all(Space.m),
                ),
                SwitchRow(
                  value: _notify,
                  onChanged: (v) => setState(() => _notify = v),
                  title: Text(l.notifyRescheduleLabel),
                  padding: const EdgeInsets.all(Space.m),
                ),
              ],
            ),
            // What the badge will look like, once it has a name.
            if (categoryName(context, preview).trim().isNotEmpty) ...[
              const SizedBox(height: Space.m),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: CategoryPill(category: preview),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlertOption extends StatelessWidget {
  const _AlertOption({
    required this.style,
    required this.selected,
    required this.onTap,
  });
  final AlertStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final sample = VisitorCategory(
      id: '',
      nameFr: '',
      nameAr: '',
      priority: 1,
      alert: style,
    );
    final color = categoryColor(sample);
    final help = switch (style) {
      AlertStyle.standard => l.alertStandardHelp,
      AlertStyle.priority => l.alertPriorityHelp,
      AlertStyle.special => l.alertSpecialHelp,
    };
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.sm,
          ),
          child: Row(
            children: [
              Icon(categoryIcon(sample), color: color, size: 20),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alertName(l, style),
                      style: text.titleMedium?.copyWith(
                        fontSize: 15,
                        height: 1.3,
                      ),
                    ),
                    Text(help, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              RoundTick(on: selected),
            ],
          ),
        ),
      ),
    );
  }
}
