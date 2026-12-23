import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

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
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (phone) PageTools([add]),
          BoxSection(
            rows: true,
            heading: SectionHeading(
              label: l.categoriesTab,
              count: items.length,
              tone: BoxTone.waiting,
              icon: AppIconsFill.tag,
            ),
            child: RowGrid(
              children: [
                for (final c in items)
                  _CategoryRow(category: c, onTap: () => _edit(context, c)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _edit(BuildContext context, VisitorCategory? c) => showAppDialog<void>(
    context: context,
    builder: (_) => _Editor(existing: c),
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});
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
        padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 18),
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
                      Padding(
                        padding: const EdgeInsets.only(top: 7, bottom: 5),
                        child: PriorityDots(value: c.priority),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                Pill(label: alertName(l, c.alert), color: categoryColor(c)),
              ],
            ),
            if (c.notifySecretariatOnReschedule) ...[
              const Padding(padding: EdgeInsets.only(top: 14)),
              Row(
                spacing: 5,
                children: [
                  Icon(
                    AppIcons.arrowsLeftRight,
                    size: 15,
                    color: Palette.muted,
                  ),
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

  late bool _detail = widget.existing?.needsDetail ?? false;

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
            needsDetail: _detail,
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

    final text = Theme.of(context).textTheme;
    final hint = text.bodySmall;
    final strong = text.titleMedium?.copyWith(fontSize: 15, height: 1.3);

    return FormDialog(
      title: widget.existing == null
          ? l.addVisitorCategory
          : l.editVisitorCategory,
      icon: AppIcons.identificationBadge,
      maxWidth: 600,
      actions: [
        if (widget.existing != null)
          PillButton(
            label: l.deleteCategory,
            kind: PillKind.danger,
            height: 46,
            onPressed: _delete,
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
            FormLabel(l.priorityLabel),
            const SizedBox(height: Space.xs),
            ChipLines(
              children: [
                for (var n = 1; n <= 5; n++)
                  Choice(
                    label: '$n',
                    selected: _priority == n,
                    onSelected: (_) => setState(() => _priority = n),
                  ),
              ],
            ),
            Text(l.priorityHint, style: hint),
            const SizedBox(height: Space.l),
            FormLabel(l.alertLabel),
            const SizedBox(height: Space.xs),
            ChipLines(
              children: [
                for (final a in AlertStyle.values)
                  Choice(
                    label: alertName(l, a),
                    selected: _alert == a,
                    onSelected: (_) => setState(() {
                      _alert = a;
                      _bypass = a == AlertStyle.special;
                      if (_bypass) _notify = true;
                    }),
                  ),
              ],
            ),
            Text(switch (_alert) {
              AlertStyle.standard => l.alertStandardHelp,
              AlertStyle.priority => l.alertPriorityHelp,
              AlertStyle.special => l.alertSpecialHelp,
            }, style: hint),
            const SizedBox(height: Space.l),
            FieldGroup(
              children: [
                SwitchRow(
                  value: _detail,
                  onChanged: (v) => setState(() => _detail = v),
                  title: Text(l.needsDetailLabel, style: strong),
                  subtitle: Text(l.needsDetailHint, style: hint),
                  padding: const EdgeInsets.all(Space.m),
                ),
                SwitchRow(
                  value: _notify,
                  onChanged: (v) => setState(() => _notify = v),
                  title: Text(l.notifyRescheduleLabel, style: strong),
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
