import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider, officeProvider;
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show PersonTap;
import '../reception/reception_ui.dart';
import 'staff_ui.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/split.dart';

/// Instructions: the minister's board, the person's card, and the dialogs.

Color instructionColor(InstructionStatus s) => switch (s) {
  InstructionStatus.sent => Palette.gold,
  InstructionStatus.acknowledged => const Color(0xFF8FB8D0),
  InstructionStatus.inProgress => const Color(0xFF8FB8D0),
  InstructionStatus.blocked => Palette.alert,
  InstructionStatus.done => const Color(0xFFE3A774),
  InstructionStatus.validated => const Color(0xFF7FD1A5),
  InstructionStatus.cancelled => Palette.muted,
};

IconData instructionIcon(InstructionStatus s) => switch (s) {
  InstructionStatus.sent => PhosphorIconsLight.paperPlaneTilt,
  InstructionStatus.acknowledged => PhosphorIconsLight.check,
  InstructionStatus.inProgress => PhosphorIconsLight.hourglassMedium,
  InstructionStatus.blocked => PhosphorIconsLight.warning,
  InstructionStatus.done => PhosphorIconsLight.checkCircle,
  InstructionStatus.validated => PhosphorIconsLight.sealCheck,
  InstructionStatus.cancelled => PhosphorIconsLight.prohibit,
};

String instructionStatusName(AppLocalizations l, InstructionStatus s) =>
    switch (s) {
      InstructionStatus.sent => l.insSent,
      InstructionStatus.acknowledged => l.insAcknowledged,
      InstructionStatus.inProgress => l.insInProgress,
      InstructionStatus.blocked => l.insBlocked,
      InstructionStatus.done => l.insDone,
      InstructionStatus.validated => l.insValidated,
      InstructionStatus.cancelled => l.insCancelled,
    };

String priorityName(AppLocalizations l, InstructionPriority p) => switch (p) {
  InstructionPriority.normal => l.priorityNormal,
  InstructionPriority.high => l.priorityHigh,
  InstructionPriority.urgent => l.priorityUrgent,
};

Color priorityColor(InstructionPriority p) => switch (p) {
  InstructionPriority.normal => Palette.text,
  InstructionPriority.high => const Color(0xFFE3A774),
  InstructionPriority.urgent => Palette.alert,
};

/// The minister's and the secretariat's board.
class InstructionsScreen extends ConsumerWidget {
  const InstructionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final async = ref.watch(instructionsProvider);
    final loading = async.isLoading && !async.hasValue;
    final all = async.value ?? const <Instruction>[];
    final toValidate = [
      for (final i in all)
        if (i.status == InstructionStatus.done) i,
    ];
    final late = [
      for (final i in all)
        if (i.isLate(now)) i,
    ];
    final open =
        [
          for (final i in all)
            if (i.isOpen && !i.isLate(now)) i,
        ]..sort(
          (a, b) =>
              (a.dueAt ?? DateTime(9999)).compareTo(b.dueAt ?? DateTime(9999)),
        );
    final closed = [
      for (final i in all)
        if (i.status == InstructionStatus.validated) i,
    ];
    final first = [...toValidate, ...late, ...open, ...closed].firstOrNull;
    Widget section(
      String label,
      List<Instruction> items, {
      bool showEmpty = false,
    }) => items.isEmpty && !showEmpty
        ? const SizedBox.shrink()
        : Padding(
            key: ValueKey('section-$label'),
            padding: const EdgeInsets.only(bottom: Space.l),
            child: BoxSection(
              heading: SectionHeading(label: label, count: items.length),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (items.isEmpty && loading)
                    const SkeletonList(count: 3, height: 168)
                  else if (items.isEmpty)
                    EmptyState(
                      icon: PhosphorIconsLight.checkCircle,
                      message: l.noOpenInstructions,
                      art: EmptyArt.night,
                    ),
                  ShowMore<Instruction>(
                    items: items,
                    keyOf: (i) => i.id,
                    builder: (context, item, k) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.m),
                      child: Reveal(
                        index: k,
                        child: SplitSelectable(
                          id: item.id,
                          child: InstructionCard(
                            instruction: item,
                            decider: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
    return AppShell(
      location: '/instructions',
      title: l.navInstructions,
      subtitle: l.instructionsSubtitle(headOf(l, ref.watch(officeProvider))),
      actions: [
        PillButton(
          label: l.newInstruction,
          icon: const Icon(PhosphorIconsLight.plus, size: 20),
          onPressed: () => showNewInstruction(context),
        ),
      ],
      child: SplitPane(
        detailTop: Space.xl,
        initial: first == null
            ? null
            : SplitDetail(
                first.id,
                (_) => instructionPane(first, decider: true),
              ),
        list: ListView(
          padding: EdgeInsets.only(bottom: pageEndPadding(context)),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (failedEmpty(async))
                      LoadError(
                        onRetry: () => ref.invalidate(instructionsProvider),
                      )
                    else ...[
                      section(l.toValidate, toValidate),
                      section(l.lateSection, late),
                      section(l.openSection, open, showEmpty: true),
                      section(l.closedSection, closed),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One instruction. [decider] = minister's side (validate, send back,
/// withdraw); otherwise the person's (acknowledge, progress).
class InstructionCard extends ConsumerWidget {
  const InstructionCard({
    super.key,
    required this.instruction,
    required this.decider,
    this.full = false,
  });
  final Instruction instruction;
  final bool decider;

  /// True inside the detail sheet. On phones the list shows a light card
  /// (who, what, when, one action) and a tap opens the full one.
  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final i = instruction;
    final now = ref.watch(minuteProvider);
    final late = i.isLate(now);
    final color = late ? Palette.alert : instructionColor(i.status);
    final service = ref.read(staffServiceProvider);
    final person = decider
        ? (ref.watch(staffPeopleProvider).value ?? const <Person>[])
              .where((p) => p.id == i.toPersonId)
              .firstOrNull
        : null;

    Future<void> report(InstructionStatus s) async {
      String? note;
      if (s != InstructionStatus.acknowledged) {
        note = await askNote(
          context,
          title: s == InstructionStatus.blocked
              ? l.blockedReason
              : l.progressNoteTitle,
          hint: l.progressNoteHint(headOfHost(l, i.hostId)),
          icon: instructionIcon(s),
          action: instructionStatusName(l, s),
        );
        if (note == null) return; // cancelled
      }
      HapticFeedback.mediumImpact();
      await service.report(i, s, note: note);
    }

    final actions = <Widget>[
      if (decider && i.status == InstructionStatus.done) ...[
        PillButton(
          label: l.validate,
          height: 44,
          icon: const Icon(PhosphorIconsBold.check, size: 18),
          onPressed: () => service.validate(i),
        ),
        PillButton(
          label: l.sendBack,
          kind: PillKind.outline,
          height: 44,
          icon: const Icon(PhosphorIconsLight.arrowBendUpLeft, size: 18),
          onPressed: () async {
            final note = await askNote(
              context,
              title: l.sendBackTitle,
              hint: l.reason,
              icon: PhosphorIconsLight.arrowBendUpLeft,
              action: l.sendBack,
            );
            if (note != null) await service.sendBack(i, note);
          },
        ),
      ],
      if (decider && i.isOpen)
        PillButton(
          label: l.withdrawInstruction,
          kind: PillKind.ghost,
          height: 40,
          onPressed: () => service.withdrawInstruction(i),
        ),
      if (!decider && i.status == InstructionStatus.sent)
        PillButton(
          label: l.acknowledge,
          height: 44,
          icon: const Icon(PhosphorIconsBold.check, size: 18),
          onPressed: () => report(InstructionStatus.acknowledged),
        ),
      if (!decider && i.isOpen && i.status != InstructionStatus.sent) ...[
        if (i.status != InstructionStatus.inProgress)
          PillButton(
            label: l.markInProgress,
            kind: PillKind.outline,
            height: 44,
            onPressed: () => report(InstructionStatus.inProgress),
          ),
        if (i.status != InstructionStatus.blocked)
          PillButton(
            label: l.markBlocked,
            kind: PillKind.ghost,
            height: 44,
            onPressed: () => report(InstructionStatus.blocked),
          ),
        PillButton(
          label: l.reportDone,
          height: 44,
          icon: const Icon(PhosphorIconsBold.check, size: 18),
          onPressed: () => report(InstructionStatus.done),
        ),
      ],
    ];

    final compact = !full && compactCards(context);
    final statusPill = Pill(
      label: late ? l.late : instructionStatusName(l, i.status),
      icon: late ? PhosphorIconsLight.warning : instructionIcon(i.status),
      color: color,
      filled: true,
    );
    final Widget? primary = !compact
        ? null
        : decider && i.status == InstructionStatus.done
        ? actions.first
        : !decider && i.isOpen
        ? actions.last
        : null;

    // The assignee can swipe a new instruction to acknowledge it.
    final card = SwipeAction(
      key: ValueKey('ack-${i.id}'),
      enabled: !decider && i.status == InstructionStatus.sent,
      label: l.acknowledge,
      icon: PhosphorIconsBold.check,
      onSwipe: () => ref
          .read(staffServiceProvider)
          .report(i, InstructionStatus.acknowledged),
      child: Container(
        decoration: boxed(
          context,
          BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(
              color: i.isOpen || i.status == InstructionStatus.done
                  ? color.withValues(alpha: .5)
                  : Palette.stroke,
            ),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                Color.alphaBlend(
                  color.withValues(alpha: .1),
                  Palette.surfaceTop,
                ),
                Palette.surfaceLow,
              ],
            ),
            boxShadow: Elevation.card,
          ),
        ),
        padding: const EdgeInsets.all(Space.l - 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Who and where it stands on one line; the instruction itself
            // gets the full width below, so it never wraps word by word.
            Row(
              children: [
                if (decider)
                  PersonTap(
                    person: person,
                    child: GoldAvatar(
                      initials: person?.initials ?? '?',
                      size: 40,
                      photo: photoProvider(person?.photoUrl),
                    ),
                  )
                else
                  IconBadge(
                    PhosphorIconsLight.clipboardText,
                    color: color,
                    size: 40,
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: NameText(
                    decider ? i.toName : officeName(l, i.fromName),
                    style: text.bodyMedium?.copyWith(
                      color: Palette.gold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Phones: the status joins the facts line below, so the
                // name keeps the width.
                if (!compact) ...[const SizedBox(width: Space.s), statusPill],
              ],
            ),
            const SizedBox(height: 16),
            NameText(
              i.title,
              maxLines: compact ? 2 : null,
              style: text.titleLarge?.copyWith(height: 1.25),
            ),
            if (i.details != null && !compact) ...[
              const SizedBox(height: 8),
              Text(
                isolate(i.details!),
                style: text.bodyMedium?.copyWith(
                  color: Palette.muted,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: Space.m),
            // One quiet line of facts instead of a row of pills.
            if (compact ||
                i.dueAt != null ||
                i.priority != InstructionPriority.normal)
              DefaultTextStyle.merge(
                style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Space.sm,
                  runSpacing: Space.s,
                  children: [
                    if (compact) statusPill,
                    if (i.priority != InstructionPriority.normal)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsFill.flagBanner,
                            size: 14,
                            color: priorityColor(i.priority),
                          ),
                          const SizedBox(width: Space.xs),
                          Text(
                            priorityName(l, i.priority),
                            style: TextStyle(color: priorityColor(i.priority)),
                          ),
                        ],
                      ),
                    if (i.dueAt != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsLight.calendarBlank,
                            size: 14,
                            color: late ? Palette.alert : Palette.muted,
                          ),
                          const SizedBox(width: Space.xs),
                          Flexible(
                            child: Text(
                              l.dueOn(when(context, i.dueAt!)),
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: late ? Palette.alert : Palette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            if (!compact &&
                i.reviewNote != null &&
                i.status == InstructionStatus.inProgress) ...[
              const SizedBox(height: Space.m),
              _Note(
                icon: PhosphorIconsLight.arrowBendUpLeft,
                text: l.sentBackLabel(i.reviewNote!),
                color: Palette.alert,
              ),
            ],
            if (!compact && i.progressNote != null) ...[
              const SizedBox(height: Space.m),
              _Note(
                icon: PhosphorIconsLight.chatCircleText,
                text: i.progressNote!,
                color: color,
              ),
            ],
            if (compact && primary != null) ...[
              const SizedBox(height: Space.m),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: primary,
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? PhosphorIconsLight.caretLeft
                        : PhosphorIconsLight.caretRight,
                    size: 18,
                    color: Palette.muted,
                  ),
                ],
              ),
            ] else if (!compact && actions.isNotEmpty) ...[
              const SizedBox(height: Space.m),
              Wrap(spacing: Space.s, runSpacing: Space.s, children: actions),
            ],
          ],
        ),
      ),
    );
    if (!compact) return card;
    // The card grows into its sheet.
    return cardHero(
      tag: 'instruction-${i.id}',
      radius: Radii.card,
      child: Pressable(
        onTap: () => showInstructionSheet(
          context,
          i,
          decider: decider,
          heroTag: 'instruction-${i.id}',
        ),
        child: card,
      ),
    );
  }
}

/// The full instruction in a sheet, kept live so actions update it.
Future<void> showInstructionSheet(
  BuildContext context,
  Instruction initial, {
  required bool decider,
  Object? heroTag,
}) async {
  // Wide windows: in the detail pane beside the list.
  if (openDetail(
    context,
    initial.id,
    (_) => instructionPane(initial, decider: decider),
  )) {
    return;
  }
  await showDetailSheet<void>(
    context: context,
    heroTag: heroTag,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
      child: _LiveInstruction(initial: initial, decider: decider),
    ),
  );
}

/// The pane content beside a split list.
Widget instructionPane(Instruction item, {required bool decider}) =>
    SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: _LiveInstruction(initial: item, decider: decider),
    );

/// The full card, kept live so actions update it.
class _LiveInstruction extends ConsumerWidget {
  const _LiveInstruction({required this.initial, required this.decider});
  final Instruction initial;
  final bool decider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(
      decider ? instructionsProvider : myInstructionsProvider,
    );
    final i =
        list.value?.where((x) => x.id == initial.id).firstOrNull ?? initial;
    return InstructionCard(instruction: i, decider: decider, full: true);
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, required this.color});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0x26000000),
      borderRadius: BorderRadius.circular(14),
      border: BorderDirectional(start: BorderSide(color: color, width: 3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            isolate(text),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    ),
  );
}

/// Asks for an optional note. Returns null when cancelled, '' when empty.
Future<String?> askNote(
  BuildContext context, {
  required String title,
  required String hint,
  required IconData icon,
  required String action,
}) => showAppDialog<String>(
  context: context,
  barrierColor: const Color(0xCC03130E),
  builder: (context) =>
      _NoteDialog(title: title, hint: hint, icon: icon, action: action),
);

/// Owns its text controller, so the field outlives the closing animation.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.hint,
    required this.icon,
    required this.action,
  });
  final String title;
  final String hint;
  final IconData icon;
  final String action;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormDialog(
    title: widget.title,
    icon: widget.icon,
    actions: [
      PillButton(
        label: AppLocalizations.of(context).cancel,
        kind: PillKind.ghost,
        onPressed: () => Navigator.of(context).pop(),
      ),
      PillButton(
        label: widget.action,
        onPressed: () => Navigator.of(context).pop(_c.text),
      ),
    ],
    child: TextField(
      controller: _c,
      autofocus: true,
      minLines: 2,
      maxLines: 4,
      decoration: InputDecoration(labelText: widget.hint),
    ),
  );
}

Future<void> showNewInstruction(BuildContext context, {Person? to}) =>
    showAppDialog<void>(
      context: context,
      barrierColor: const Color(0xCC03130E),
      builder: (_) => _NewInstruction(initial: to),
    );

class _NewInstruction extends ConsumerStatefulWidget {
  const _NewInstruction({this.initial});
  final Person? initial;

  @override
  ConsumerState<_NewInstruction> createState() => _NewInstructionState();
}

class _NewInstructionState extends ConsumerState<_NewInstruction> {
  final _title = TextEditingController();
  final _details = TextEditingController();
  late final _to = <String>{?widget.initial?.id};
  var _priority = InstructionPriority.normal;
  DateTime? _due;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final people = [
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        if (p.role.isStaff) p,
    ];
    final ready = _title.text.trim().isNotEmpty && _to.isNotEmpty && !_busy;
    return FormDialog(
      title: l.newInstruction,
      icon: PhosphorIconsLight.clipboardText,
      maxWidth: 620,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.send,
          icon: const Icon(PhosphorIconsLight.paperPlaneTilt, size: 18),
          onPressed: ready
              ? () async {
                  setState(() => _busy = true);
                  await ref
                      .read(staffServiceProvider)
                      .sendInstruction(
                        to: [
                          for (final p in people)
                            if (_to.contains(p.id)) p,
                        ],
                        title: _title.text,
                        details: _details.text,
                        priority: _priority,
                        dueAt: _due,
                      );
                  HapticFeedback.mediumImpact();
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  toast(
                    context,
                    l.instructionSent,
                    icon: PhosphorIconsLight.paperPlaneTilt,
                  );
                }
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.instructionTitle,
              hintText: l.instructionTitleHint,
            ),
          ),
          const SizedBox(height: Space.m),
          TextField(
            controller: _details,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(labelText: l.instructionDetails),
          ),
          const SizedBox(height: Space.l),
          Text(l.recipients, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final p in people)
                FilterChip(
                  avatar: GoldAvatar(
                    initials: p.initials,
                    size: 24,
                    photo: photoProvider(p.photoUrl),
                  ),
                  label: Text(p.fullName),
                  selected: _to.contains(p.id),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _to.contains(p.id) ? Palette.night : Palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (on) =>
                      setState(() => on ? _to.add(p.id) : _to.remove(p.id)),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          Text(l.priorityLabel, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            children: [
              for (final p in InstructionPriority.values)
                ChoiceChip(
                  label: Text(priorityName(l, p)),
                  selected: _priority == p,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _priority == p ? Palette.night : Palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _priority = p),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          Text(l.dueDate, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InputChip(
              avatar: const Icon(
                PhosphorIconsLight.calendarBlank,
                size: 16,
                color: Palette.gold,
              ),
              label: Text(_due == null ? l.setDueDate : when(context, _due!)),
              onPressed: () async {
                final now = ref.read(clockProvider)();
                final t = await pickDateTime(
                  context,
                  initial:
                      _due ?? DateTime(now.year, now.month, now.day + 2, 12),
                  first: now,
                );
                if (t != null) setState(() => _due = t);
              },
              onDeleted: _due == null
                  ? null
                  : () => setState(() => _due = null),
            ),
          ),
        ],
      ),
    );
  }
}
