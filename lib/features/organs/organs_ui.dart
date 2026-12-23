import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/boxes.dart';

import '../../app/admin.dart';
import '../../app/meetings.dart';
import '../../app/providers.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

/// Bodies under the ministry's supervision: their cards (directory and
/// meetings), the detail sheet, and the secretariat's management page.

/// The body's acronym in a gold-ringed tile: no logos or official arms.
class OrganMonogram extends StatelessWidget {
  const OrganMonogram({super.key, required this.organ, this.size = 56});
  final Organ? organ;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = organ?.monogram ?? '?';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size < 40 ? 10 : size * .28),
        color: size < 40 ? Palette.card : Palette.inner,
        border: size < 40 ? null : Border.all(color: Palette.border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: size * .1),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: Fonts.sans,
              color: size < 40 ? Palette.muted : Palette.text,
              fontSize: size < 40 ? 11 : size * .27,
              fontWeight: FontWeight.w700,
              letterSpacing: .3,
            ),
          ),
        ),
      ),
    );
  }
}

/// A body as a card: monogram, name, head; tap for contacts.
class OrganCard extends StatelessWidget {
  const OrganCard({super.key, required this.organ, this.onTap});
  final Organ organ;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final o = organ;
    return Pressable(
      onTap: onTap ?? () => showOrganSheet(context, o),
      semanticLabel: o.name(ar),
      child: GlassCard(
        padding: EdgeInsets.all(isPhoneWidth(context) ? Space.m : Space.card),
        child: Row(
          children: [
            OrganMonogram(organ: o, size: 52),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.name(ar),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontSize: isPhoneWidth(context) ? 15 : 16,
                      height: 1.25,
                    ),
                  ),
                  if (o.headName != null) ...[
                    const SizedBox(height: Space.xs),
                    Text(
                      [
                        isolate(o.headName!),
                        if (o.headTitle != null) isolate(o.headTitle!),
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: Palette.muted),
                    ),
                  ],
                  const SizedBox(height: Space.xs),
                  Text(l.organPeople(o.people.length), style: text.bodySmall),
                ],
              ),
            ),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? AppIcons.caretLeft
                  : AppIcons.caretRight,
              size: 18,
              color: Palette.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Who runs it and how to reach them; [manage] adds « Modifier ».
Future<void> showOrganSheet(
  BuildContext context,
  Organ organ, {
  bool manage = false,
}) => showDetailSheet<void>(
  context: context,
  maxWidth: 460,
  child: _OrganDetails(organ: organ, manage: manage),
);

class _OrganDetails extends StatelessWidget {
  const _OrganDetails({required this.organ, this.manage = false});
  final Organ organ;
  final bool manage;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final o = organ;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(child: OrganMonogram(organ: o, size: 88)),
          const SizedBox(height: Space.sm),
          Text(
            o.name(ar),
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            o.name(!ar),
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          ),
          const SizedBox(height: Space.m),
          if (o.people.isEmpty)
            Text(
              l.organPeople(0),
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: Palette.muted),
            )
          else
            DetailBox(
              indent: Space.m + 40 + Space.sm,
              rows: [
                for (final g in o.people)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.m,
                      vertical: Space.sm,
                    ),
                    child: GuestRow(guest: g, organ: null),
                  ),
              ],
            ),
          if (manage) ...[
            const SizedBox(height: Space.l),
            PillButton(
              label: l.edit,
              kind: PillKind.soft,
              expand: true,
              icon: const Icon(AppIcons.pencilSimple, size: 18),
              onPressed: () {
                Navigator.of(context).pop();
                showOrganEditor(
                  Navigator.of(context, rootNavigator: true).context,
                  existing: o,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Someone from outside: initials, name, title, body and phone.
class GuestRow extends StatelessWidget {
  const GuestRow({
    super.key,
    required this.guest,
    required this.organ,
    this.onRemove,
  });
  final MeetingGuest guest;
  final Organ? organ;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final g = guest;
    final initials = g.name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    final second = [
      if (g.title != null && g.title!.isNotEmpty) isolate(g.title!),
      if (organ != null) isolate(organ!.monogram),
    ].join(' · ');
    return Row(
      children: [
        GoldAvatar(initials: initials, size: 40),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameText(g.name, style: text.titleSmall),
              if (second.isNotEmpty)
                Text(
                  second,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
              if (g.phone != null && g.phone!.isNotEmpty)
                Text(
                  '\u2066${g.phone!}\u2069',
                  style: text.labelMedium?.copyWith(color: Palette.muted),
                ),
            ],
          ),
        ),
        if (onRemove != null)
          IconButton(
            onPressed: onRemove,
            icon: const Icon(AppIcons.x, size: 16),
          ),
      ],
    );
  }
}

/// Small chip with the body's acronym and name, for cards and pickers.
class OrganChip extends StatelessWidget {
  const OrganChip({
    super.key,
    required this.organ,
    this.selected = false,
    this.onTap,
  });
  final Organ organ;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final body = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.xs,
        Space.xs,
        Space.sm,
        Space.xs,
      ),
      decoration: BoxDecoration(
        color: selected ? Palette.ink : Palette.surfaceHigh,
        borderRadius: BorderRadius.circular(Radii.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrganMonogram(organ: organ, size: 28),
          const SizedBox(width: Space.s),
          Flexible(
            child: Text(
              organ.name(ar),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelLarge?.copyWith(
                fontSize: 14,
                color: selected ? Palette.onInk : Palette.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (selected) ...[
            const SizedBox(width: Space.xs),
            Icon(AppIcons.check, size: 14, color: Palette.onInk),
          ],
        ],
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        radius: Radii.chip,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        child: body,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Management page (secretariat, super-admin).

class OrgansAdminScreen extends ConsumerWidget {
  const OrgansAdminScreen({super.key, this.readOnly = false});

  /// For the principals, who only look.
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(organsProvider);
    final organs = async.value ?? const <Organ>[];
    return AppShell(
      location: readOnly ? '/organs' : '/admin/organs',
      title: l.organsTitle,
      subtitle: l.organsSubtitle,
      actions: [
        if (!readOnly)
          PillButton(
            label: l.addOrgan,
            icon: const Icon(AppIcons.plus, size: 20),
            onPressed: () => showOrganEditor(context),
          ),
      ],
      child: PageListView(
        padding: EdgeInsets.only(bottom: pageEndPadding(context)),
        children: [
          if (async.isLoading && !async.hasValue)
            const SkeletonList(count: 4, height: 104)
          else if (organs.isEmpty)
            EmptyState(icon: AppIcons.buildings, message: l.noOrgans)
          else if (isPhoneWidth(context))
            Container(
              decoration: cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: BoxLevel(
                level: 1,
                rows: true,
                child: Column(
                  children: [
                    for (final (i, o) in organs.indexed)
                      GroupedItem(
                        index: i,
                        child: OrganCard(
                          organ: o,
                          onTap: () =>
                              showOrganSheet(context, o, manage: !readOnly),
                        ),
                      ),
                  ],
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth >= 900 ? 2 : 1;
                final w = (box.maxWidth - Space.m * (cols - 1)) / cols;
                return Wrap(
                  spacing: Space.m,
                  runSpacing: Space.m,
                  children: [
                    for (var i = 0; i < organs.length; i++)
                      SizedBox(
                        width: w,
                        child: Reveal(
                          index: i,
                          child: OrganCard(
                            organ: organs[i],
                            onTap: () => showOrganSheet(
                              context,
                              organs[i],
                              manage: !readOnly,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

Future<void> showOrganEditor(BuildContext context, {Organ? existing}) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _OrganEditor(existing: existing),
    );

typedef _Contact = (
  TextEditingController name,
  TextEditingController title,
  TextEditingController phone,
);

class _OrganEditor extends ConsumerStatefulWidget {
  const _OrganEditor({this.existing});
  final Organ? existing;

  @override
  ConsumerState<_OrganEditor> createState() => _OrganEditorState();
}

class _OrganEditorState extends ConsumerState<_OrganEditor> {
  late final _fr = TextEditingController(text: widget.existing?.nameFr);
  late final _ar = TextEditingController(text: widget.existing?.nameAr);
  late final _short = TextEditingController(text: widget.existing?.shortName);
  late final _head = TextEditingController(text: widget.existing?.headName);
  late final _headTitle = TextEditingController(
    text: widget.existing?.headTitle,
  );
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final List<_Contact> _contacts = [
    for (final c in widget.existing?.contacts ?? const <MeetingGuest>[])
      (
        TextEditingController(text: c.name),
        TextEditingController(text: c.title),
        TextEditingController(text: c.phone),
      ),
  ];
  late bool _active = widget.existing?.active ?? true;
  bool _tried = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_fr, _ar, _short, _head, _headTitle, _phone]) {
      c.dispose();
    }
    for (final (a, b, c) in _contacts) {
      a.dispose();
      b.dispose();
      c.dispose();
    }
    super.dispose();
  }

  String? _t(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    if (_fr.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final o = Organ(
      id: widget.existing?.id ?? '',
      nameFr: _fr.text.trim(),
      nameAr: _ar.text.trim(),
      shortName: _t(_short),
      headName: _t(_head),
      headTitle: _t(_headTitle),
      phone: _t(_phone),
      contacts: [
        for (final (n, t, p) in _contacts)
          if (n.text.trim().isNotEmpty)
            MeetingGuest(name: n.text.trim(), title: _t(t), phone: _t(p)),
      ],
      active: _active,
      version: widget.existing?.version,
    );
    await ref.read(organRepositoryProvider).save(o).whenRefused(() {
      if (mounted) setState(() => _busy = false);
    });
    ref.read(auditProvider).record(AuditAction.organSaved, o.nameFr);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    Navigator.of(context).pop();
    toast(context, l.organSaved, icon: AppIcons.checkCircle);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FormDialog(
      title: widget.existing == null ? l.addOrgan : l.editOrgan,
      icon: AppIcons.buildings,
      maxWidth: 600,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          icon: const Icon(AppIcons.checkCircle, size: 18),
          onPressed: _busy ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FieldGroup(
            children: [
              TextField(
                controller: _fr,
                autofocus: !isPhoneWidth(context) && widget.existing == null,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l.organNameFr,
                  errorText: _tried && _fr.text.trim().isEmpty
                      ? l.errOrganName
                      : null,
                ),
              ),
              TextField(
                controller: _ar,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(labelText: l.organNameAr),
              ),
              TextField(
                controller: _short,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: l.organShort),
              ),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(labelText: l.organPhone),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          FieldGroup(
            children: [
              TextField(
                controller: _head,
                decoration: InputDecoration(labelText: l.organHead),
              ),
              TextField(
                controller: _headTitle,
                decoration: InputDecoration(labelText: l.organHeadTitle),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: BoxLabel(l.organContacts),
          ),
          const SizedBox(height: Space.s),
          for (var i = 0; i < _contacts.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: FieldGroup(
                children: [
                  TextField(
                    controller: _contacts[i].$1,
                    decoration: InputDecoration(
                      labelText: l.contactName,
                      suffixIcon: IconButton(
                        tooltip: l.removeContact,
                        onPressed: () => setState(() => _contacts.removeAt(i)),
                        icon: Icon(AppIcons.x, size: 18, color: Palette.muted),
                      ),
                    ),
                  ),
                  TextField(
                    controller: _contacts[i].$2,
                    decoration: InputDecoration(labelText: l.contactTitle),
                  ),
                  TextField(
                    controller: _contacts[i].$3,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(labelText: l.organPhone),
                  ),
                ],
              ),
            ),
          PillButton(
            label: l.addContact,
            kind: PillKind.outline,
            expand: true,
            icon: const Icon(AppIcons.plus, size: 18),
            onPressed: () => setState(
              () => _contacts.add((
                TextEditingController(),
                TextEditingController(),
                TextEditingController(),
              )),
            ),
          ),
          if (widget.existing != null) ...[
            const SizedBox(height: Space.l),
            SwitchBox(
              title: l.statusVisible,
              subtitle: l.organHideHint,
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          ],
        ],
      ),
    );
  }
}
