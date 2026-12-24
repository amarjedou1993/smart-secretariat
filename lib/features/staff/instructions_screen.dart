import '../../app/cleared.dart';
import '../../core/widgets/swipe.dart';
import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider, officeProvider;
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/pickers.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show PersonTap;
import '../directory/people_pick.dart';
import '../reception/reception_ui.dart';
import '../voice/voice_ui.dart';
import 'staff_ui.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/split.dart';

/// Instructions: the minister's board, the person's card, and the dialogs.

Color instructionColor(InstructionStatus s) => switch (s) {
  InstructionStatus.sent => BoxTone.progress.ink,
  InstructionStatus.acknowledged => Palette.info,
  InstructionStatus.inProgress => Palette.info,
  InstructionStatus.blocked => Palette.alert,
  InstructionStatus.done => Palette.accent,
  InstructionStatus.validated => Palette.ok,
  InstructionStatus.cancelled => Palette.muted,
};

IconData instructionIcon(InstructionStatus s) => switch (s) {
  InstructionStatus.sent => AppIcons.paperPlaneTilt,
  InstructionStatus.acknowledged => AppIcons.check,
  InstructionStatus.inProgress => AppIcons.hourglassMedium,
  InstructionStatus.blocked => AppIcons.warning,
  InstructionStatus.done => AppIcons.checkCircle,
  InstructionStatus.validated => AppIcons.sealCheck,
  InstructionStatus.cancelled => AppIcons.prohibit,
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
  InstructionPriority.high => Palette.accent,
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
    final closed = ref
        .watch(clearedProvider)
        .keep(
          all.where((i) => i.status == InstructionStatus.validated),
          Clearable.task,
        );
    final first = [...toValidate, ...late, ...open, ...closed].firstOrNull;
    Widget section(
      String label,
      List<Instruction> items,
      BoxTone tone,
      IconData icon, {
      bool showEmpty = false,
    }) => items.isEmpty && !showEmpty
        ? const SizedBox.shrink()
        : Padding(
            key: ValueKey('section-$label'),
            padding: EdgeInsets.only(bottom: groupGap(context)),
            child: BoxSection(
              rows: true,
              heading: SectionHeading(
                label: label,
                count: items.length,
                tone: tone,
                icon: icon,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (items.isEmpty && loading)
                    const SkeletonList(count: 3, height: 168)
                  else if (items.isEmpty)
                    EmptyState(
                      bare: true,
                      icon: AppIcons.checkCircle,
                      message: l.noOpenInstructions,
                    ),
                  ShowMore<Instruction>(
                    airy: true,
                    items: items,
                    keyOf: (i) => i.id,
                    builder: (context, item, k) => GroupedItem(
                      index: k,
                      child: SwipeRow(
                        clear: item.status == InstructionStatus.validated
                            ? Clearable.task(item)
                            : null,
                        child: SplitSelectable(
                          id: item.id,
                          child: InstructionCard(
                            instruction: item,
                            decider: true,
                            grouped: true,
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
          icon: const Icon(AppIcons.plus, size: 20),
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
        list: PageListView(
          padding: EdgeInsets.only(bottom: pageEndPadding(context)),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Padding(
                  padding: EdgeInsets.only(bottom: groupGap(context)),
                  child: VoiceInstructionCard(
                    onTap: () => showNewInstruction(context, spoken: true),
                  ),
                ),
              ),
            ),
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
                      if (tonedTitles(context) && !loading)
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: groupGap(context) - Space.s,
                          ),
                          child: _Counts(
                            toValidate: toValidate.length,
                            late: late.length,
                            open: open.length,
                          ),
                        ),
                      section(
                        l.toValidate,
                        toValidate,
                        BoxTone.instructions,
                        AppIconsFill.sealCheck,
                      ),
                      section(
                        l.lateSection,
                        late,
                        BoxTone.agenda,
                        AppIconsFill.clock,
                      ),
                      section(
                        l.openSection,
                        open,
                        BoxTone.progress,
                        AppIconsFill.paperPlaneTilt,
                        showEmpty: true,
                      ),
                      section(
                        l.closedSection,
                        closed,
                        BoxTone.done,
                        AppIconsFill.checkCircle,
                      ),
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

/// Phones: the three figures of the page, before the lists.
class _Counts extends StatelessWidget {
  const _Counts({
    required this.toValidate,
    required this.late,
    required this.open,
  });
  final int toValidate;
  final int late;
  final int open;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tiles = [
      ToneTile(
        narrow: true,
        label: l.toValidate,
        tone: BoxTone.instructions,
        icon: AppIconsFill.sealCheck,
        value: '$toValidate',
      ),
      ToneTile(
        narrow: true,
        label: l.lateSection,
        tone: BoxTone.agenda,
        icon: AppIconsFill.clock,
        value: '$late',
      ),
      ToneTile(
        narrow: true,
        label: l.openSection,
        tone: BoxTone.progress,
        icon: AppIconsFill.paperPlaneTilt,
        value: '$open',
      ),
    ];
    return ToneTileRow(tiles: tiles, perRow: 3);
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
    this.bare = false,
    this.grouped = false,
  });
  final Instruction instruction;
  final bool decider;

  /// Under a section title (« À valider », « En retard »…) that already
  /// says the status: the card leaves its status pill out.
  final bool grouped;

  /// True inside the detail sheet. On phones the list shows a light card
  /// (who, what, when, one action) and a tap opens the full one.
  final bool full;

  /// In its own window: no box around it, the facts are in one.
  final bool bare;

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

    // In « Mon espace » the column is always narrow.
    final compact = !full && (compactCards(context) || !decider);
    final actions = <PillButton>[
      if (decider && i.status == InstructionStatus.done) ...[
        PillButton(
          label: l.validate,
          height: compact ? 40 : 44,
          icon: const Icon(AppIcons.check, size: 18),
          onPressed: () => service.validate(i),
        ),
        PillButton(
          label: l.sendBack,
          kind: PillKind.soft,
          height: compact ? 40 : 44,
          icon: const Icon(AppIcons.arrowBendUpLeft, size: 18),
          onPressed: () async {
            final note = await askNote(
              context,
              title: l.sendBackTitle,
              hint: l.reason,
              icon: AppIcons.arrowBendUpLeft,
              action: l.sendBack,
            );
            if (note != null) await service.sendBack(i, note);
          },
        ),
      ],
      if (decider && i.isOpen)
        PillButton(
          label: l.withdrawInstruction,
          kind: PillKind.danger,
          height: 40,
          onPressed: () => service.withdrawInstruction(i),
        ),
      if (!decider && i.status == InstructionStatus.sent)
        PillButton(
          label: l.acknowledge,
          height: compact ? 40 : 44,
          icon: const Icon(AppIcons.check, size: 18),
          onPressed: () => report(InstructionStatus.acknowledged),
        ),
      if (!decider && i.isOpen && i.status != InstructionStatus.sent) ...[
        if (i.status != InstructionStatus.inProgress)
          PillButton(
            label: l.markInProgress,
            kind: PillKind.outline,
            height: compact ? 40 : 44,
            onPressed: () => report(InstructionStatus.inProgress),
          ),
        if (i.status != InstructionStatus.blocked)
          PillButton(
            label: l.markBlocked,
            kind: PillKind.ghost,
            height: compact ? 40 : 44,
            onPressed: () => report(InstructionStatus.blocked),
          ),
        PillButton(
          label: l.reportDone,
          height: compact ? 40 : 44,
          icon: const Icon(AppIcons.check, size: 18),
          onPressed: () => report(InstructionStatus.done),
        ),
      ],
    ];

    final statusPill = Pill(
      gap: compact ? 5 : 7,
      label: late ? l.late : instructionStatusName(l, i.status),
      icon: late ? AppIcons.warning : instructionIcon(i.status),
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
      icon: AppIcons.check,
      onSwipe: () => ref
          .read(staffServiceProvider)
          .report(i, InstructionStatus.acknowledged),
      child: Container(
        decoration: boxed(
          context,
          BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: Palette.border),
            color: Palette.card,
            boxShadow: Elevation.card,
          ),
        ),
        padding: compact
            ? EdgeInsets.symmetric(
                horizontal: 17,
                vertical: isInnerBox(context) ? 16 : 17,
              )
            : const EdgeInsets.all(Space.l - 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Who and where it stands on one line; the instruction itself
            // gets the full width below, so it never wraps word by word.
            Row(
              children: [
                if (decider)
                  Bleed(
                    vertical: isPhoneWidth(context) ? 0 : 3,
                    start: isPhoneWidth(context) ? 0 : 4,
                    child: PersonTap(
                      person: person,
                      child: GoldAvatar(
                        initials: person?.initials ?? '?',
                        size: isRoomyScreen(context) ? 44 : 40,
                        photo: photoProvider(person?.photoUrl),
                      ),
                    ),
                  )
                else
                  IconBadge(AppIcons.clipboardText, color: color, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Seat(
                    upright: grouped ? 1 : 0,
                    big: grouped ? 1.6 : 0,
                    child: NameText(
                      decider ? i.toName : officeName(l, i.fromName),
                      style: text.titleSmall?.copyWith(
                        color: Palette.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                // Phones: the status joins the facts line below, so the
                // name keeps the width.
                if (!compact && !grouped) ...[
                  const SizedBox(width: Space.s),
                  statusPill,
                ],
              ],
            ),
            const SizedBox(height: 16),
            Seat(
              phone: compact ? arabicAir(context, 1.6) : 0,
              upright: grouped && compact ? 1.6 : 0,
              big: grouped && compact ? 2.2 : 0,
              child: NameText(
                instructionName(l, i),
                maxLines: compact ? 2 : null,
                style: compact
                    ? text.titleMedium?.copyWith(
                        fontSize: cardTitleSize(context),
                        fontWeight: Weights.name,
                        height: headLine(context, 1.35),
                      )
                    : text.titleLarge?.copyWith(
                        height: headLine(context, 1.25),
                      ),
              ),
            ),
            if (i.details != null && !compact) ...[
              const SizedBox(height: 8),
              Text(
                isolate(i.details!),
                style: text.bodyMedium?.copyWith(
                  color: Palette.muted,
                  height: readLine(context),
                ),
              ),
            ],
            Padding(
              padding: EdgeInsets.only(
                top: !compact
                    ? 16
                    : isPhoneWidth(context)
                    ? 10
                    : decider
                    ? 11.8
                    : 10,
              ),
            ),
            // One quiet line of facts instead of a row of pills.
            if ((compact && !grouped) ||
                i.dueAt != null ||
                i.recordings.isNotEmpty ||
                i.priority != InstructionPriority.normal)
              DefaultTextStyle.merge(
                style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: compact ? 14 : Space.sm,
                  runSpacing: compact ? 4 : Space.s,
                  children: [
                    if (compact && !grouped) statusPill,
                    // It is played on its own page; here, how long it is.
                    if (i.recordings.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.microphone,
                            size: 15,
                            color: Palette.muted,
                          ),
                          const Padding(
                            padding: EdgeInsetsDirectional.only(end: 5),
                          ),
                          Text(
                            clock(
                              Duration(
                                seconds: i.recordings.fold(
                                  0,
                                  (sum, r) => sum + r.seconds,
                                ),
                              ),
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      ),
                    if (i.priority != InstructionPriority.normal)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIconsFill.flagBanner,
                            size: 15,
                            color: priorityColor(i.priority),
                          ),
                          const Padding(
                            padding: EdgeInsetsDirectional.only(end: 5),
                          ),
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
                            AppIcons.calendarBlank,
                            size: 15,
                            color: late ? Palette.alert : Palette.muted,
                          ),
                          const Padding(
                            padding: EdgeInsetsDirectional.only(end: 5),
                          ),
                          Flexible(
                            child: Text(
                              l.dueOn(when(context, i.dueAt!)),
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: late
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: late ? Palette.alert : Palette.text,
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
                icon: AppIcons.arrowBendUpLeft,
                text: l.sentBackLabel(i.reviewNote!),
                color: Palette.alert,
              ),
            ],
            if (!compact && i.progressNote != null) ...[
              const SizedBox(height: Space.m),
              _Note(
                icon: AppIcons.chatCircleText,
                text: i.progressNote!,
                color: color,
              ),
            ],
            if (compact && primary != null) ...[
              const Padding(padding: EdgeInsets.only(top: 14)),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Bleed(vertical: 4, child: primary),
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? AppIcons.caretLeft
                        : AppIcons.caretRight,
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
    if (bare) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The state stands at the end of the line, or below a long name.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (decider)
                    Bleed(
                      vertical: 2,
                      start: 2,
                      end: 2,
                      child: PersonTap(
                        person: person,
                        child: GoldAvatar(
                          initials: person?.initials ?? '?',
                          size: 44,
                          photo: photoProvider(person?.photoUrl),
                        ),
                      ),
                    )
                  else
                    IconBadge(AppIcons.clipboardText, color: color, size: 40),
                  const SizedBox(width: 12),
                  Flexible(
                    child: NameText(
                      decider ? i.toName : officeName(l, i.fromName),
                      style: text.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              statusPill,
            ],
          ),
          const Padding(padding: EdgeInsets.only(top: 14)),
          DetailTitle(instructionName(l, i)),
          if (i.priority != InstructionPriority.normal || i.dueAt != null) ...[
            Padding(
              padding: EdgeInsets.only(top: inDetailPane(context) ? 8 : 10.5),
            ),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.xs,
              children: [
                if (i.priority != InstructionPriority.normal)
                  _Fact(
                    icon: AppIconsFill.flagBanner,
                    text: priorityName(l, i.priority),
                    color: priorityColor(i.priority),
                  ),
                if (i.dueAt != null)
                  _Fact(
                    icon: AppIcons.calendarBlank,
                    text: l.dueOn(when(context, i.dueAt!)),
                    color: late ? Palette.alert : null,
                  ),
              ],
            ),
          ],
          if (i.recordings.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            VoiceList(i.recordings),
          ],
          if (i.details != null || i.progressNote != null) ...[
            Padding(
              padding: EdgeInsets.only(top: isRoomyScreen(context) ? 18.6 : 16),
            ),
            DetailBox(
              rows: [
                if (i.details != null)
                  DetailFact(
                    label: l.instructionDetails,
                    value: isolate(i.details!),
                  ),
                if (i.progressNote != null)
                  DetailFact(
                    label: l.progressNoteTitle,
                    value: isolate(i.progressNote!),
                  ),
              ],
            ),
          ],
          if (i.reviewNote != null &&
              i.status == InstructionStatus.inProgress) ...[
            const SizedBox(height: Space.sm),
            _Note(
              icon: AppIcons.arrowBendUpLeft,
              text: l.sentBackLabel(i.reviewNote!),
              color: Palette.alert,
            ),
          ],
          if (actions.isNotEmpty) ...[
            const Padding(padding: EdgeInsets.only(top: 22)),
            // The two answers to a finished work stand side by side.
            if (decider)
              StackedButtons.split(actions)
            else
              StackedButtons(actions.reversed.toList()),
          ],
        ],
      );
    }
    if (!compact) return card;
    if (grouped && decider && isPhoneWidth(context) && groupedRows(context)) {
      return Pressable(
        onTap: () => showInstructionSheet(context, i, decider: decider),
        radius: Radii.inner,
        semanticLabel: '${i.toName}, ${instructionName(l, i)}',
        child: _InstructionRow(
          instruction: i,
          person: person,
          late: late,
          actions: i.status == InstructionStatus.done
              ? actions.take(2).toList()
              : const [],
        ),
      );
    }
    // The card grows into its sheet.
    return Pressable(
      onTap: () => showInstructionSheet(context, i, decider: decider),
      child: card,
    );
  }
}

/// What is still missing, in red under its field.
class _Missing extends StatelessWidget {
  const _Missing(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, 0),
      child: Text(text, style: TextStyle(fontSize: 13, color: Palette.alert)),
    ),
  );
}

/// A small icon and its word, on the line under a title.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;

  /// Null: the icon is grey and the word dark.
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: color ?? Palette.muted),
      const Padding(padding: EdgeInsetsDirectional.only(end: 5)),
      Flexible(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: color == null ? FontWeight.w500 : FontWeight.w600,
            color: color ?? Palette.text,
          ),
        ),
      ),
    ],
  );
}

/// « mer. 17:00 » within the week around now, « 21 déc. » further away.
String _shortDue(BuildContext context, DateTime due, DateTime now) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final near = due.difference(now).inDays.abs() < 6;
  return isolate(
    near
        ? '${latinDigits(DateFormat.E(locale).format(due))} ${hm(context, due)}'
        : latinDigits(DateFormat.MMMEd(locale).format(due)),
  );
}

/// An instruction as a mail-like row: who and when on top, what below.
class _InstructionRow extends ConsumerWidget {
  const _InstructionRow({
    required this.instruction,
    required this.person,
    required this.late,
    required this.actions,
  });
  final Instruction instruction;
  final Person? person;
  final bool late;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final i = instruction;
    final small = text.bodySmall?.copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: EdgeInsets.fromLTRB(17, 16, 17, 16 + arabicAir(context, .6)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bleed(
            vertical: 3,
            start: 3,
            end: 3,
            child: PersonTap(
              person: person,
              child: GoldAvatar(
                initials: person?.initials ?? '?',
                size: 42,
                photo: photoProvider(person?.photoUrl),
              ),
            ),
          ),
          const Padding(padding: EdgeInsetsDirectional.only(end: 14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: NameText(
                        i.toName,
                        style: small?.copyWith(color: Palette.muted),
                      ),
                    ),
                    if (i.dueAt case final due?) ...[
                      const SizedBox(width: Space.s),
                      Semantics(
                        label: l.dueOn(when(context, due)),
                        excludeSemantics: true,
                        child: Text(
                          _shortDue(context, due, ref.watch(minuteProvider)),
                          style: text.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: late ? Palette.alert : Palette.muted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const Padding(padding: EdgeInsets.only(top: 3)),
                NameText(
                  instructionName(l, i),
                  maxLines: 2,
                  style: text.titleMedium?.copyWith(
                    fontWeight: Weights.name,
                    height: headLine(context, 1.35),
                  ),
                ),
                if (i.recordings.isNotEmpty ||
                    i.priority != InstructionPriority.normal) ...[
                  const Padding(padding: EdgeInsets.only(top: 9)),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.xs,
                    children: [
                      if (i.priority != InstructionPriority.normal)
                        Pill(
                          label: priorityName(l, i.priority),
                          icon: AppIconsFill.circle,
                          color: priorityColor(i.priority),
                        ),
                      // How long there is to listen to; the player is one
                      // tap away, in the instruction.
                      if (i.recordings.isNotEmpty)
                        Pill(
                          label: clock(
                            Duration(
                              seconds: i.recordings.fold(
                                0,
                                (sum, r) => sum + r.seconds,
                              ),
                            ),
                          ),
                          icon: AppIcons.microphone,
                          plain: true,
                        ),
                    ],
                  ),
                ],
                if (actions.isNotEmpty) ...[
                  const Padding(padding: EdgeInsets.only(top: 14)),
                  // The buttons are 38 high in a 48 px finger area.
                  Bleed(
                    vertical: 5,
                    child: Wrap(
                      spacing: Space.s,
                      children: [
                        for (final a in actions)
                          if (a is PillButton) CapsuleButton.of(a),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The full instruction in a sheet, kept live so actions update it.
Future<void> showInstructionSheet(
  BuildContext context,
  Instruction initial, {
  required bool decider,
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
    title: AppLocalizations.of(context).instructionDetailTitle,
    child: SingleChildScrollView(
      padding: detailPadding(context).copyWith(top: Space.s),
      child: _LiveInstruction(initial: initial, decider: decider, bare: true),
    ),
  );
}

/// The pane content beside a split list.
Widget instructionPane(Instruction item, {required bool decider}) =>
    SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: _LiveInstruction(initial: item, decider: decider, bare: true),
    );

/// The full card, kept live so actions update it.
class _LiveInstruction extends ConsumerWidget {
  const _LiveInstruction({
    required this.initial,
    required this.decider,
    this.bare = false,
  });
  final Instruction initial;
  final bool decider;
  final bool bare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(
      decider ? instructionsProvider : myInstructionsProvider,
    );
    final i =
        list.value?.where((x) => x.id == initial.id).firstOrNull ?? initial;
    return InstructionCard(
      instruction: i,
      decider: decider,
      full: true,
      bare: bare,
    );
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
      color: Palette.inner,
      borderRadius: BorderRadius.circular(14),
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
  String? label,
  required IconData icon,
  required String action,
}) => showAppDialog<String>(
  context: context,
  barrierColor: Palette.scrim,
  builder: (context) => _NoteDialog(
    title: title,
    label: label ?? hint,
    hint: label == null ? null : hint,
    icon: icon,
    action: action,
  ),
);

/// Owns its text controller, so the field outlives the closing animation.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.label,
    required this.hint,
    required this.icon,
    required this.action,
  });
  final String title;
  final String label;
  final String? hint;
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
    maxWidth: 460,
    icon: widget.icon,
    actions: [
      PillButton(
        label: AppLocalizations.of(context).cancel,
        kind: PillKind.ghost,
        onPressed: () => Navigator.of(context).pop(),
      ),
      PillButton(
        label: widget.action,
        icon: Icon(widget.icon, size: 18),
        onPressed: () => Navigator.of(context).pop(_c.text),
      ),
    ],
    child: TextField(
      controller: _c,
      minLines: 3,
      maxLines: 5,
      maxLength: 500,
      decoration: InputDecoration(
        alignLabelWithHint: true,
        label: FieldLabel(widget.label, area: true),
        hintText: widget.hint,
        counterText: '',
      ),
    ),
  );
}

/// [spoken]: the microphone comes first; it waits to be touched.
/// What a spoken order already says of an instruction.
typedef InstructionPreset = ({
  List<Person> to,
  String title,
  bool urgent,
  DateTime? due,
});

Future<void> showNewInstruction(
  BuildContext context, {
  Person? to,
  bool spoken = false,
  InstructionPreset? preset,
}) => showAppDialog<void>(
  context: context,
  barrierColor: Palette.scrim,
  builder: (_) => _NewInstruction(initial: to, spoken: spoken, preset: preset),
);

class _NewInstruction extends ConsumerStatefulWidget {
  const _NewInstruction({this.initial, this.spoken = false, this.preset});
  final InstructionPreset? preset;
  final Person? initial;
  final bool spoken;

  @override
  ConsumerState<_NewInstruction> createState() => _NewInstructionState();
}

class _NewInstructionState extends ConsumerState<_NewInstruction> {
  late final _title = TextEditingController(text: widget.preset?.title);
  final _details = TextEditingController();
  late final _to = <String>{
    ?widget.initial?.id,
    for (final p in widget.preset?.to ?? const <Person>[]) p.id,
  };
  late var _priority = widget.preset?.urgent ?? false
      ? InstructionPriority.urgent
      : InstructionPriority.normal;
  late DateTime? _due = widget.preset?.due;
  var _voices = const <VoiceNote>[];
  bool _recording = false;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final people = [
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        if (p.role.isStaff) p,
    ];
    final nothing = _title.text.trim().isEmpty && _voices.isEmpty;
    // Spoken: who it is for comes right after the voice; writing is extra.
    final written = [
      TextField(
        controller: _title,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          label: FieldLabel(
            _voices.isEmpty && !widget.spoken
                ? l.instructionTitle
                : l.instructionTitleOptional,
          ),
          hintText: l.instructionTitleHint,
          errorText: _tried && nothing && !widget.spoken
              ? l.errInstruction
              : null,
        ),
      ),
      TextField(
        controller: _details,
        minLines: 3,
        maxLines: 5,
        decoration: InputDecoration(
          alignLabelWithHint: true,
          label: FieldLabel(l.instructionDetails, area: true),
        ),
      ),
    ];
    return FormDialog(
      title: widget.spoken ? l.voiceInstruction : l.newInstruction,
      icon: widget.spoken ? AppIcons.microphone : AppIcons.clipboardText,
      maxWidth: 560,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.send,
          icon: const Icon(AppIcons.paperPlaneTilt, size: 18),
          busy: _busy,
          onPressed: _busy || _recording
              ? null
              : () async {
                  setState(() => _tried = true);
                  if (nothing || _to.isEmpty) return;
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
                        voices: _voices,
                      )
                      .whenRefused(() {
                        if (mounted) setState(() => _busy = false);
                      });
                  HapticFeedback.mediumImpact();
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  toast(
                    context,
                    l.instructionSent,
                    icon: AppIcons.paperPlaneTilt,
                  );
                },
        ),
      ],
      child: FormStack(
        children: [
          VoiceBox(
            notes: _voices,
            large: widget.spoken,
            onChanged: (n) => setState(() => _voices = n),
            onRecording: (on) => setState(() => _recording = on),
          ),
          if (_tried && nothing && widget.spoken)
            Near(child: _Missing(l.errVoice)),
          if (!widget.spoken) ...[...written],
          FormLabel(l.recipients, group: true),
          PeoplePick(
            people: people,
            selected: _to,
            onToggle: (p) => setState(
              () => _to.contains(p.id) ? _to.remove(p.id) : _to.add(p.id),
            ),
          ),
          if (_tried && _to.isEmpty) Near(child: _Missing(l.errRecipients)),
          if (widget.spoken) written.first,
          FormLabel(l.priorityLabel),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            children: [
              for (final p in InstructionPriority.values)
                Choice(
                  label: priorityName(l, p),
                  selected: _priority == p,
                  onSelected: (_) => setState(() => _priority = p),
                ),
            ],
          ),
          DateTimeField(
            label: l.dueDate,
            value: _due,
            dayOnly: true,
            onClear: () => setState(() => _due = null),
            onTap: () async {
              final now = ref.read(clockProvider)();
              final t = await pickDueDay(
                context,
                title: l.dueDate,
                initial: _due ?? now,
                first: now,
              );
              if (t != null) setState(() => _due = t);
            },
          ),
        ],
      ),
    );
  }
}
