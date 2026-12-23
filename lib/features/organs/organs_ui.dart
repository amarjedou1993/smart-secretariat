import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/widgets/boxes.dart';

import '../../app/admin.dart';
import '../../app/meetings.dart';
import '../../app/providers.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../reception/reception_ui.dart';

/// Bodies under the ministry's supervision: their cards (directory and
/// meetings), the detail sheet, and the secretariat's management page.

/// The body's acronym in a gold-ringed tile: no logos or official arms.
class OrganMonogram extends StatelessWidget {
  const OrganMonogram({
    super.key,
    required this.organ,
    this.size = 56,
    this.white = false,
  });

  /// On the grey of a window rather than on a white box.
  final bool white;
  final Organ? organ;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = organ?.monogram ?? '?';
    // On a chip: as wide as its letters need.
    if (size < 40) {
      return Container(
        constraints: BoxConstraints(minWidth: size),
        height: size,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Palette.card,
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: Fonts.sans,
              color: Palette.muted,
              fontSize: isPhoneWidth(context)
                  ? 12
                  : isRoomyScreen(context)
                  ? 10
                  : 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * (white ? .295 : .28)),
        color: white ? Palette.card : Palette.inner,
        border: white ? boxEdge() : Border.all(color: Palette.border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: size * .1),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: Fonts.sans,
              color: Palette.text,
              fontSize: size * (white ? .25 : .27),
              fontWeight: FontWeight.w700,
              letterSpacing: .22,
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
        padding: EdgeInsets.fromLTRB(
          17,
          16,
          17,
          16 +
              lineDrift(context, [
                (15, isArabic(context) ? 1.6 : 1.5),
                if (o.headName != null) (13, 1.45),
                (13, 1.45),
              ]),
        ),
        child: Row(
          children: [
            OrganMonogram(organ: o, size: 52),
            const Padding(padding: EdgeInsets.only(left: 14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.name(ar),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontSize: 15,
                      height: isArabic(context) ? 1.6 : 1.5,
                    ),
                  ),
                  if (o.headName != null) ...[
                    Text(
                      facts([o.headName, o.headTitle]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        height: 1.45,
                        color: Palette.muted,
                      ),
                    ),
                  ],
                  Text(
                    l.organPeople(o.people.length),
                    style: text.bodySmall?.copyWith(height: 1.45),
                  ),
                ],
              ),
            ),
            const Padding(padding: EdgeInsets.only(left: 14)),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? AppIcons.caretLeft
                  : AppIcons.caretRight,
              size: 18,
              color: Palette.text,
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
      padding: detailPadding(context).copyWith(top: Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(child: OrganMonogram(organ: o, size: 88, white: true)),
          const Padding(padding: EdgeInsets.only(top: 14)),
          Text(
            o.name(ar),
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(
              fontSize: 24,
              height: headLine(context, 1.2),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            o.name(!ar),
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 15, color: Palette.muted),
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
              indent: 69,
              rows: [
                for (final g in o.people)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(17, 11, 17, 11),
                    child: GuestRow(guest: g, organ: null, call: true),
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

/// A number to call: a tap opens the telephone with it.
class PhoneLink extends StatelessWidget {
  const PhoneLink(this.number, {super.key});
  final String number;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(Radii.chip),
      onTap: () => launchUrl(
        Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^\d+]'), '')),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinTouch),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.ltr,
            children: [
              Icon(AppIcons.phone, size: 16, color: Palette.link),
              const Padding(padding: EdgeInsets.only(left: 6)),
              Text(
                number,
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: isPhoneWidth(context) ? 13 : 15,
                  fontWeight: FontWeight.w600,
                  color: Palette.link,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Someone from outside: initials, name, title, body and phone.
class GuestRow extends StatelessWidget {
  const GuestRow({
    super.key,
    required this.guest,
    required this.organ,
    this.onRemove,
    this.call = false,
  });

  /// The number stands at the end of the line, and a tap calls it.
  final bool call;
  final MeetingGuest guest;
  final Organ? organ;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final g = guest;
    final second = [
      if (g.title != null && g.title!.isNotEmpty) isolate(g.title!),
      if (!call && g.phone != null && g.phone!.isNotEmpty)
        '\u2066${g.phone!}\u2069',
    ].join(' · ');
    return Row(
      children: [
        GoldAvatar(initials: initialsOf(g.name), size: 40),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NameText(
                g.name,
                maxLines: call ? 3 : 1,
                style: text.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (second.isNotEmpty)
                Text(second, style: text.bodySmall?.copyWith(height: 1.35)),
            ],
          ),
        ),
        if (call && (g.phone ?? '').isNotEmpty) ...[
          const Padding(padding: EdgeInsets.only(left: 10)),
          PhoneLink(g.phone!),
        ],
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
        14,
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
          const Padding(padding: EdgeInsetsDirectional.only(end: 9)),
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
            EmptyState(
              roomy: true,
              icon: AppIcons.buildings,
              message: l.noOrgans,
            )
          else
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
      maxWidth: 560,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          icon: const Icon(AppIcons.checkCircle, size: 18),
          busy: _busy,
          onPressed: _busy ? null : _save,
        ),
      ],
      child: FormStack(
        children: [
          FieldGroup(
            children: [
              TextField(
                controller: _fr,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  label: FieldLabel(l.organNameFr),
                  errorText: _tried && _fr.text.trim().isEmpty
                      ? l.errOrganName
                      : null,
                ),
              ),
              TextField(
                controller: _ar,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(label: FieldLabel(l.organNameAr)),
              ),
              TextField(
                controller: _short,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(label: FieldLabel(l.organShort)),
              ),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(label: FieldLabel(l.organPhone)),
              ),
            ],
          ),
          FieldGroup(
            children: [
              TextField(
                controller: _head,
                decoration: InputDecoration(label: FieldLabel(l.organHead)),
              ),
              TextField(
                controller: _headTitle,
                decoration: InputDecoration(
                  label: FieldLabel(l.organHeadTitle),
                ),
              ),
            ],
          ),
          FormLabel(l.organContacts, group: true),
          for (var i = 0; i < _contacts.length; i++)
            Padding(
              padding: EdgeInsets.zero,
              child: FieldGroup(
                children: [
                  TextField(
                    controller: _contacts[i].$1,
                    decoration: InputDecoration(
                      label: FieldLabel(l.contactName),
                      suffixIcon: IconButton(
                        tooltip: l.removeContact,
                        onPressed: () => setState(() => _contacts.removeAt(i)),
                        icon: Icon(AppIcons.x, size: 18, color: Palette.muted),
                      ),
                    ),
                  ),
                  TextField(
                    controller: _contacts[i].$2,
                    decoration: InputDecoration(
                      label: FieldLabel(l.contactTitle),
                    ),
                  ),
                  TextField(
                    controller: _contacts[i].$3,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      label: FieldLabel(l.organPhone),
                    ),
                  ),
                ],
              ),
            ),
          PillButton(
            label: l.addContact,
            kind: PillKind.outline,
            height: 48,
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
