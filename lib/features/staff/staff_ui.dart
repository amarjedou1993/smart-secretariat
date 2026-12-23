import '../../core/office_text.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart' show moduleOnProvider;
import '../../app/providers.dart';
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/ui.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../app/meetings.dart';
import '../organs/organs_ui.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show PersonTap;
import '../directory/people_pick.dart';
import '../reception/reception_ui.dart';
import '../protocol/protocol_ui.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/split.dart';

/// Shared pieces of "Mon espace" and of the audience requests.

Color presenceColor(Presence? p) => switch (p) {
  Presence.office => Palette.ok,
  Presence.meeting => Palette.accent,
  Presence.away => Palette.alert,
  null => Palette.muted,
};

IconData presenceIcon(Presence? p) => switch (p) {
  Presence.office => AppIconsFill.briefcase,
  Presence.meeting => AppIconsFill.usersThree,
  Presence.away => AppIconsFill.moon,
  null => AppIcons.question,
};

String presenceName(AppLocalizations l, Presence? p) => switch (p) {
  Presence.office => l.presenceOffice,
  Presence.meeting => l.presenceMeeting,
  Presence.away => l.presenceAway,
  null => l.presenceUnknown,
};

/// Small coloured dot with a dark ring, laid over portraits.
class PresenceDot extends StatelessWidget {
  const PresenceDot(this.presence, {super.key, this.size = 14});
  final Presence presence;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: presenceColor(presence),
      shape: BoxShape.circle,
      border: Border.all(color: Palette.night, width: size / 6),
    ),
  );
}

/// Presence as a pill ("● En réunion").
class PresencePill extends StatelessWidget {
  const PresencePill(this.presence, {super.key});
  final Presence? presence;

  @override
  Widget build(BuildContext context) => Pill(
    label: presenceName(AppLocalizations.of(context), presence),
    icon: AppIconsFill.circle,
    color: presenceColor(presence),
  );
}

Color audienceColor(AudienceStatus s) => switch (s) {
  AudienceStatus.pending => Palette.gold,
  AudienceStatus.accepted => Palette.ok,
  AudienceStatus.proposed => Palette.accent,
  AudienceStatus.declined => Palette.alert,
  AudienceStatus.cancelled => Palette.muted,
};

IconData audienceIcon(AudienceStatus s) => switch (s) {
  AudienceStatus.pending => AppIcons.hourglassMedium,
  AudienceStatus.accepted => AppIcons.calendarCheck,
  AudienceStatus.proposed => AppIcons.clockClockwise,
  AudienceStatus.declined => AppIcons.prohibit,
  AudienceStatus.cancelled => AppIcons.arrowCounterClockwise,
};

String audienceStatusName(AppLocalizations l, AudienceStatus s) => switch (s) {
  AudienceStatus.pending => l.audiencePending,
  AudienceStatus.accepted => l.audienceAccepted,
  AudienceStatus.proposed => l.audienceProposed,
  AudienceStatus.declined => l.audienceDeclined,
  AudienceStatus.cancelled => l.audienceCancelled,
};

/// "Mardi 9 déc. · 10:30", direction-safe.
String when(BuildContext context, DateTime t) =>
    '\u2068${dayAndTime(context, t)}\u2069';

/// A date said in words after its small calendar, in one text so a long one
/// wraps instead of overflowing.
/// An icon and a few words, in one text, so a long date wraps under large
/// letters instead of overflowing.
class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.words, {this.quiet = false});
  final IconData icon;
  final String words;
  final bool quiet;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 5),
            child: Icon(icon, size: 15, color: Palette.muted),
          ),
        ),
        TextSpan(text: words),
      ],
    ),
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      fontWeight: quiet ? FontWeight.w400 : FontWeight.w500,
      color: quiet ? Palette.muted : Palette.text,
    ),
  );
}

/// One audience request. [decider] shows the minister's actions, otherwise
/// the requester's.
class AudienceCard extends ConsumerWidget {
  const AudienceCard({
    super.key,
    required this.request,
    required this.decider,
    this.full = false,
    this.bare = false,
  });
  final AudienceRequest request;
  final bool decider;

  /// True inside the detail sheet. On phones the list shows a light card
  /// (who, what, when, one action) and a tap opens the full one.
  final bool full;

  /// In its own window: no box around it, the facts are in one.
  final bool bare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final r = request;
    final color = audienceColor(r.status);
    final service = ref.read(staffServiceProvider);
    final people = ref.watch(_peopleByIdProvider);
    final organs = ref.watch(organMapProvider);
    final person = people[r.fromPersonId];
    final presence = ref.watch(presenceProvider).value?[r.fromPersonId];

    final actions = <PillButton>[
      if (decider && r.status == AudienceStatus.pending) ...[
        PillButton(
          label: r.isMeeting ? l.convokeAction : l.accept,
          height: compactCards(context) && !full ? 40 : 44,
          icon: Icon(
            r.isMeeting ? AppIcons.usersFour : AppIcons.check,
            size: 18,
          ),
          onPressed: () =>
              showAudienceDecision(context, r, AudienceStatus.accepted),
        ),
        if (!r.isMeeting)
          PillButton(
            label: l.proposeTime,
            kind: PillKind.outline,
            height: 44,
            icon: const Icon(AppIcons.clockClockwise, size: 18),
            onPressed: () =>
                showAudienceDecision(context, r, AudienceStatus.proposed),
          ),
        PillButton(
          label: l.decline,
          kind: PillKind.ghost,
          height: 44,
          onPressed: () =>
              showAudienceDecision(context, r, AudienceStatus.declined),
        ),
      ],
      if (!decider && r.status == AudienceStatus.proposed) ...[
        PillButton(
          label: l.confirmTime,
          height: 44,
          icon: const Icon(AppIcons.check, size: 18),
          onPressed: () async {
            await service.confirmProposal(r);
            if (context.mounted) toast(context, l.audienceAccepted);
          },
        ),
        PillButton(
          label: l.askAnotherTime,
          kind: PillKind.outline,
          height: 44,
          onPressed: () => showAskAnotherTime(context, r),
        ),
      ],
      if (!decider && r.status == AudienceStatus.pending)
        PillButton(
          label: l.cancelRequest,
          kind: PillKind.ghost,
          height: 44,
          onPressed: () => service.cancel(r),
        ),
    ];

    final compact = !full && compactCards(context);
    // On a phone the status leaves the name's line, in the list and in the
    // sheet alike, so « Aïchetou Mint Cheikh » is never cut by a pill.
    final pillBelow = (decider && compact) || (full && isPhoneWidth(context));
    final Widget? primary =
        compact &&
            actions.isNotEmpty &&
            (decider
                ? r.status == AudienceStatus.pending
                : r.status == AudienceStatus.proposed)
        ? actions.first
        : null;

    final more = Icon(
      Directionality.of(context) == TextDirection.rtl
          ? AppIcons.caretLeft
          : AppIcons.caretRight,
      size: 18,
      color: Palette.muted,
    );

    // In « À traiter » a pending request needs no « En attente » pill.
    final quietStatus = decider && r.status == AudienceStatus.pending;
    final statusPill = Pill(
      label: audienceStatusName(l, r.status),
      color: color,
    );

    final facts = <Widget>[
      if (r.isOpen && r.scheduledStart == null && r.preferred.isNotEmpty)
        DetailFact(
          label: l.wishedTimes,
          value: [for (final t in r.preferred) when(context, t)].join('\n'),
        ),
      if (r.requesterNote != null && r.status == AudienceStatus.pending)
        DetailFact(label: l.requesterAsks, value: isolate(r.requesterNote!)),
      if (r.note != null)
        DetailFact(
          label: l.noteFrom(officeName(l, r.decidedBy ?? '')),
          value: isolate(r.note!),
        ),
    ];

    final card = Container(
      decoration: bare
          ? null
          : boxed(
              context,
              BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: Palette.border),
                color: Palette.card,
                boxShadow: Elevation.card,
              ),
            ),
      padding: bare
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 21, vertical: 21),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nothing to press below: the arrow sits up here and the card
          // ends with its last word.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Person and status on one line; the subject below at full
                    // width, so it reads as a sentence and not a column of words.
                    Row(
                      children: [
                        if (decider) ...[
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Bleed(
                                vertical: 2,
                                end: 4,
                                child: PersonTap(
                                  person: person,
                                  child: GoldAvatar(
                                    initials: person?.initials ?? '?',
                                    size: 44,
                                    photo: photoProvider(person?.photoUrl),
                                  ),
                                ),
                              ),
                              if (presence != null)
                                PositionedDirectional(
                                  end: -1,
                                  bottom: -1,
                                  child: PresenceDot(presence),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                NameText(
                                  r.fromName,
                                  style: text.titleMedium?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  ar ? r.fromTitleAr : r.fromTitleFr,
                                  style: text.bodySmall?.copyWith(
                                    color: Palette.muted,
                                    height: 1.67,
                                    fontSize: isPhoneWidth(context) ? null : 14,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          IconBadge(
                            r.isMeeting
                                ? AppIcons.usersFour
                                : AppIcons.handWaving,
                            color: color,
                            size: 40,
                          ),
                          // The whole rest of the line, so the status is never cut.
                          Expanded(
                            child: !pillBelow && !quietStatus
                                ? Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: Space.s,
                                    ),
                                    child: Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: statusPill,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                        // Phones: the status moves down to the details line, so the
                        // person's name keeps the whole width.
                        if (decider && !pillBelow && !quietStatus) ...[
                          const SizedBox(width: Space.s),
                          Flexible(child: statusPill),
                        ],
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.only(top: r.isMeeting ? 15 : 12),
                    ),
                    if (r.isMeeting) ...[
                      Row(
                        children: [
                          Icon(
                            AppIcons.usersFour,
                            size: 15,
                            color: Palette.accent,
                          ),
                          const SizedBox(width: Space.s),
                          Flexible(
                            child: Text(
                              l.meetingRequestBadge.toUpperCase(),
                              style: text.labelSmall?.copyWith(
                                fontSize: isPhoneWidth(context) ? 13 : 11,
                                fontWeight: FontWeight.w700,
                                color: Palette.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                    NameText(
                      r.subject,
                      maxLines: compact ? 2 : null,
                      style: text.titleLarge?.copyWith(
                        fontSize: bare && inDetailPane(context)
                            ? 18
                            : cardTitleSize(context),
                        fontWeight: Weights.name,
                        height: bare && inDetailPane(context)
                            ? 1.3
                            : cardTitleHeight(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (compact && primary == null) ...[
                const Padding(padding: EdgeInsets.only(left: 9)),
                more,
              ],
            ],
          ),
          const Padding(padding: EdgeInsets.only(top: 10)),
          // Urgency and length as one quiet line; dates stay as chips.
          DefaultTextStyle.merge(
            style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            child: Wrap(
              spacing: 14,
              runSpacing: Space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (pillBelow && !quietStatus) statusPill,
                if (r.urgent)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIconsFill.lightning,
                        size: 15,
                        color: Palette.alert,
                      ),
                      const Padding(padding: EdgeInsets.only(left: 5)),
                      Text(
                        l.audienceUrgent,
                        style: TextStyle(color: Palette.alert),
                      ),
                    ],
                  ),
                _Fact(
                  AppIcons.timer,
                  duration(l, Duration(minutes: r.minutes)),
                ),
                if (r.status == AudienceStatus.accepted &&
                    r.scheduledStart != null)
                  _Fact(
                    AppIcons.calendarBlank,
                    l.acceptedFor(when(context, r.scheduledStart!)),
                    quiet: true,
                  )
                else if (r.status == AudienceStatus.proposed &&
                    r.scheduledStart != null)
                  _Fact(
                    AppIcons.calendarBlank,
                    l.proposedFor(when(context, r.scheduledStart!)),
                    quiet: true,
                  )
                else if (r.isOpen && !bare)
                  for (final t in compact ? r.preferred.take(1) : r.preferred)
                    _Fact(AppIcons.calendarBlank, when(context, t)),
              ],
            ),
          ),
          if (r.isMeeting &&
              (r.organIds.isNotEmpty || r.attendeeIds.isNotEmpty)) ...[
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in r.organIds)
                  if (organs[id] != null) OrganChip(organ: organs[id]!),
                for (final id in r.attendeeIds)
                  if (people[id] != null)
                    Tooltip(
                      message: people[id]!.fullName,
                      child: GoldAvatar(
                        initials: people[id]!.initials,
                        size: 30,
                        photo: photoProvider(people[id]!.photoUrl),
                      ),
                    ),
              ],
            ),
          ],
          if (bare && facts.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            DetailBox(rows: facts),
          ],
          if (!compact &&
              !bare &&
              r.requesterNote != null &&
              r.status == AudienceStatus.pending) ...[
            const SizedBox(height: Space.m),
            _Quote(label: l.requesterAsks, text: r.requesterNote!),
          ],
          if (!compact && !bare && r.note != null) ...[
            const SizedBox(height: Space.m),
            _Quote(
              label: l.noteFrom(officeName(l, r.decidedBy ?? '')),
              text: r.note!,
            ),
          ],
          if (compact && primary != null) ...[
            const Padding(padding: EdgeInsets.only(top: 14)),
            Bleed(
              vertical: Space.xs,
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: primary,
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  more,
                ],
              ),
            ),
          ] else if (!compact && !full && actions.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            StackedButtons(actions),
          ],
        ],
      ),
    );
    if (full && actions.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card,
          Padding(
            padding: EdgeInsets.only(top: inDetailPane(context) ? 20 : 16),
          ),
          StackedButtons(actions),
        ],
      );
    }
    if (!compact) return card;
    // The card grows into its sheet.
    return Pressable(
      onTap: () => showAudienceSheet(context, r, decider: decider),
      child: card,
    );
  }
}

/// One's own request: where it stands, what the office answered, and what is
/// left to answer.
class MyRequestCard extends ConsumerWidget {
  const MyRequestCard({super.key, required this.request});
  final AudienceRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final r = request;
    final service = ref.read(staffServiceProvider);
    final people = ref.watch(_peopleByIdProvider);
    final organs = ref.watch(organMapProvider);
    final facts = text.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: Palette.text,
    );
    return Container(
      decoration: cardDecoration(context),
      padding: const EdgeInsets.all(Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isolate(r.subject),
            style: text.titleLarge?.copyWith(
              height: 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (r.isMeeting &&
              (r.organIds.isNotEmpty || r.attendeeIds.isNotEmpty)) ...[
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in r.organIds)
                  if (organs[id] != null) OrganChip(organ: organs[id]!),
                for (final id in r.attendeeIds)
                  if (people[id] != null)
                    GoldAvatar(
                      initials: people[id]!.initials,
                      size: 32,
                      photo: photoProvider(people[id]!.photoUrl),
                      semanticLabel: people[id]!.fullName,
                    ),
              ],
            ),
          ],
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (r.status != AudienceStatus.pending)
                Pill(
                  label: audienceStatusName(l, r.status),
                  color: audienceColor(r.status),
                ),
              if (r.urgent)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIconsFill.lightning,
                      size: 14,
                      color: Palette.alert,
                    ),
                    const SizedBox(width: Space.xs),
                    Text(
                      l.audienceUrgent,
                      style: facts?.copyWith(color: Palette.alert),
                    ),
                  ],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.timer, size: 16, color: Palette.muted),
                  const SizedBox(width: Space.xs),
                  Text(duration(l, Duration(minutes: r.minutes)), style: facts),
                ],
              ),
            ],
          ),
          if (r.scheduledStart != null &&
              (r.status == AudienceStatus.accepted ||
                  r.status == AudienceStatus.proposed)) ...[
            const SizedBox(height: Space.s),
            _Fact(
              AppIcons.calendarBlank,
              quiet: true,

              r.status == AudienceStatus.accepted
                  ? l.acceptedFor(when(context, r.scheduledStart!))
                  : l.proposedFor(when(context, r.scheduledStart!)),
            ),
          ] else if (r.status == AudienceStatus.pending)
            for (final t in r.preferred.take(1)) ...[
              const SizedBox(height: Space.s),
              _Fact(AppIcons.calendarBlank, quiet: true, when(context, t)),
            ],
          const SizedBox(height: Space.s),
          Text(
            '${r.hostId == Office.sg.hostId ? l.officeSg : l.officeMinister} · '
            '${l.requestedAt(when(context, r.createdAt))}',
            style: text.bodySmall,
          ),
          if (r.note != null) ...[
            const SizedBox(height: Space.s),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Palette.inner,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isolate(r.note!),
                style: text.bodySmall?.copyWith(color: Palette.text),
              ),
            ),
          ],
          if (r.status == AudienceStatus.proposed) ...[
            const SizedBox(height: Space.sm),
            PillButton(
              label: l.confirmTime,
              height: 44,
              icon: const Icon(AppIcons.check, size: 18),
              onPressed: () async {
                await service.confirmProposal(r);
                if (context.mounted) toast(context, l.audienceAccepted);
              },
            ),
            const SizedBox(height: Space.s),
            PillButton(
              label: l.askAnotherTime,
              kind: PillKind.ghost,
              height: 44,
              icon: const Icon(AppIcons.clockCounterClockwise, size: 18),
              onPressed: () => showAskAnotherTime(context, r),
            ),
          ] else if (r.status == AudienceStatus.pending) ...[
            const SizedBox(height: Space.sm),
            PillButton(
              label: l.cancelRequest,
              kind: PillKind.ghost,
              height: 44,
              onPressed: () => service.cancel(r),
            ),
          ],
        ],
      ),
    );
  }
}

/// The full audience request in a sheet, kept live so actions update it.
Future<void> showAudienceSheet(
  BuildContext context,
  AudienceRequest initial, {
  required bool decider,
}) async {
  // Wide windows: in the detail pane beside the list.
  if (openDetail(
    context,
    initial.id,
    (_) => audiencePane(initial, decider: decider),
  )) {
    return;
  }
  await showDetailSheet<void>(
    context: context,
    title: initial.isMeeting
        ? AppLocalizations.of(context).meetingRequestBadge
        : AppLocalizations.of(context).audienceDetailTitle,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.m),
      child: _LiveAudience(initial: initial, decider: decider, bare: true),
    ),
  );
}

/// The pane content beside a split list.
Widget audiencePane(AudienceRequest item, {required bool decider}) =>
    SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: _LiveAudience(initial: item, decider: decider, bare: true),
    );

/// The full card, kept live so actions update it.
class _LiveAudience extends ConsumerWidget {
  const _LiveAudience({
    required this.initial,
    required this.decider,
    this.bare = false,
  });
  final AudienceRequest initial;
  final bool decider;
  final bool bare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(decider ? audiencesProvider : myAudiencesProvider);
    final r =
        list.value?.where((x) => x.id == initial.id).firstOrNull ?? initial;
    return AudienceCard(request: r, decider: decider, full: true, bare: bare);
  }
}

final _peopleByIdProvider = Provider<Map<String, Person>>((ref) {
  ref.watch(myPersonProvider); // keeps the directory stream alive
  return {
    for (final p in ref.watch(staffPeopleProvider).value ?? const []) p.id: p,
  };
});

class _Quote extends StatelessWidget {
  const _Quote({required this.label, required this.text});
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.inner,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.bodySmall?.copyWith(color: Palette.muted)),
          const SizedBox(height: 4),
          Text(isolate(text), style: t.bodyMedium),
        ],
      ),
    );
  }
}

/// Next round quarter of an hour, at least one hour from now, in office hours.
DateTime suggestedStart(DateTime now) {
  var t = DateTime(
    now.year,
    now.month,
    now.day,
    now.hour + 1,
    (now.minute ~/ 15 + 1) * 15,
  );
  if (t.hour >= 17) t = DateTime(t.year, t.month, t.day + 1, 9);
  if (t.hour < 9) t = DateTime(t.year, t.month, t.day, 9);
  return t;
}

/// The staff member's request form.
Future<void> showAudienceRequestForm(BuildContext context, Person me) =>
    showAppDialog<void>(
      context: context,
      barrierColor: Palette.scrim,
      builder: (_) => _RequestForm(me: me),
    );

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({required this.me});
  final Person me;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final _subject = TextEditingController();
  bool _urgent = false;
  int _minutes = 30;
  final _times = <DateTime>[];
  Office _to = Office.minister;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _subject.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final now = ref.read(clockProvider)();
    final t = await pickDateTime(
      context,
      initial: _times.isEmpty
          ? suggestedStart(now)
          : _times.last.add(const Duration(days: 1)),
      first: now,
    );
    if (t == null || !mounted || refusePrayerTime(ref, context, t)) return;
    setState(() => _times.add(t));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final missing = _tried && _subject.text.trim().isEmpty;
    return FormDialog(
      title: l.requestAudience,
      icon: AppIcons.handWaving,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.sendRequest,
          icon: const Icon(AppIcons.paperPlaneTilt, size: 18),
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _tried = true);
                  if (_subject.text.trim().isEmpty) return;
                  setState(() => _busy = true);
                  await ref
                      .read(staffServiceProvider)
                      .requestAudience(
                        me: widget.me,
                        subject: _subject.text,
                        urgent: _urgent,
                        minutes: _minutes,
                        preferred: _times,
                        office: _to,
                      )
                      .whenRefused(() {
                        if (mounted) setState(() => _busy = false);
                      });
                  HapticFeedback.mediumImpact();
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  toast(
                    context,
                    l.requestSent(headOf(l, _to)),
                    icon: AppIcons.paperPlaneTilt,
                  );
                },
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WithWhom(
            me: widget.me,
            value: _to,
            onChanged: (o) => setState(() => _to = o),
          ),
          TextField(
            controller: _subject,
            autofocus: !isPhoneWidth(context),
            maxLines: 5,
            minLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.audienceSubject,
              hintText: l.audienceSubjectHint,
              errorText: missing ? l.errMeetingSubject : null,
            ),
          ),
          const SizedBox(height: Space.l),
          SwitchBox(
            title: l.audienceUrgent,
            value: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
          const SizedBox(height: Space.l),
          FormLabel(l.audienceDuration),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            children: [
              for (final m in const [15, 30, 45, 60])
                Choice(
                  label: duration(l, Duration(minutes: m)),
                  selected: _minutes == m,
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          FormLabel(l.preferredTimes),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in _times)
                InputChip(
                  label: Text(when(context, t)),
                  avatar: const Icon(AppIcons.calendarBlank, size: 16),
                  onDeleted: () => setState(() => _times.remove(t)),
                ),
              if (_times.length < 2)
                ActionChip(
                  avatar: Icon(AppIcons.plus, size: 16, color: Palette.gold),
                  label: Text(l.addTime),
                  onPressed: _addTime,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// « Avec qui ? »: the Minister or the Secretary General. The SG himself
/// only asks the Minister, so he sees no choice.
class WithWhom extends ConsumerWidget {
  const WithWhom({
    super.key,
    required this.me,
    required this.value,
    required this.onChanged,
  });
  final Person me;
  final Office value;
  final ValueChanged<Office> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (me.role == Role.secretaryGeneral) return const SizedBox.shrink();
    // Without the SG's office every request goes to the minister.
    if (!ref.watch(moduleOnProvider(AppModule.sgOffice))) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormLabel(l.requestWithWhom),
          const SizedBox(height: Space.s),
          ChipLines(
            children: [
              for (final (o, label) in [
                (Office.minister, l.officeMinister),
                (Office.sg, l.officeSg),
              ])
                Choice(
                  label: label,
                  selected: value == o,
                  onSelected: (_) => onChanged(o),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Accept (pick a time), propose another time, or decline, with a note.
Future<void> showAudienceDecision(
  BuildContext context,
  AudienceRequest r,
  AudienceStatus decision,
) => showAppDialog<void>(
  context: context,
  barrierColor: Palette.scrim,
  builder: (_) => _DecisionDialog(request: r, decision: decision),
);

class _DecisionDialog extends ConsumerStatefulWidget {
  const _DecisionDialog({required this.request, required this.decision});
  final AudienceRequest request;
  final AudienceStatus decision;

  @override
  ConsumerState<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends ConsumerState<_DecisionDialog> {
  final _note = TextEditingController();
  DateTime? _time;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.decision == AudienceStatus.accepted &&
        widget.request.preferred.isNotEmpty) {
      _time = widget.request.preferred.first;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final now = ref.read(clockProvider)();
    final t = await pickDateTime(
      context,
      initial: _time ?? suggestedStart(now),
      first: now,
    );
    if (t == null || !mounted || refusePrayerTime(ref, context, t)) return;
    setState(() => _time = t);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final r = widget.request;
    final d = widget.decision;
    final needsTime = d != AudienceStatus.declined;
    final service = ref.read(staffServiceProvider);
    final (title, icon, label) = switch (d) {
      AudienceStatus.accepted when r.isMeeting => (
        l.acceptMeetingTitle,
        AppIcons.usersFour,
        l.convokeAction,
      ),
      AudienceStatus.accepted => (
        l.acceptAudienceTitle,
        AppIcons.calendarCheck,
        l.accept,
      ),
      AudienceStatus.proposed => (
        l.proposeAudienceTitle,
        AppIcons.clockClockwise,
        l.proposeTime,
      ),
      _ => (l.declineAudienceTitle, AppIcons.prohibit, l.decline),
    };
    return FormDialog(
      title: title,
      icon: icon,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: label,
          kind: widget.decision == AudienceStatus.declined
              ? PillKind.danger
              : PillKind.gold,
          onPressed: _busy || (needsTime && _time == null)
              ? null
              : () async {
                  setState(() => _busy = true);
                  final note = _note.text;
                  void free() {
                    if (mounted) setState(() => _busy = false);
                  }

                  switch (d) {
                    case AudienceStatus.accepted when r.isMeeting:
                      await ref
                          .read(meetingServiceProvider)
                          .acceptRequest(
                            r,
                            _time!,
                            note: note,
                            people:
                                ref.read(staffPeopleProvider).value ?? const [],
                            organs: ref.read(organMapProvider),
                          )
                          .whenRefused(free);
                    case AudienceStatus.accepted:
                      await service
                          .accept(r, _time!, note: note)
                          .whenRefused(free);
                    case AudienceStatus.proposed:
                      await service
                          .propose(r, _time!, note: note)
                          .whenRefused(free);
                    default:
                      await service.decline(r, note: note).whenRefused(free);
                  }
                  HapticFeedback.mediumImpact();
                  if (context.mounted) Navigator.of(context).pop();
                },
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.fromName,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${r.subject} · ${duration(l, Duration(minutes: r.minutes))}',
                  style: text.bodyMedium?.copyWith(color: Palette.muted),
                ),
              ],
            ),
          ),
          if (needsTime) ...[
            const SizedBox(height: Space.l),
            FormLabel(l.chooseTime),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: chipLines(context),
              children: [
                for (final t in r.preferred)
                  Choice(
                    label: when(context, t),
                    selected: _time == t,
                    onSelected: (_) => setState(() => _time = t),
                  ),
                ActionChip(
                  label: Text(
                    _time != null && !r.preferred.contains(_time)
                        ? when(context, _time!)
                        : l.otherTime,
                  ),
                  onPressed: _pick,
                ),
              ],
            ),
          ],
          const SizedBox(height: Space.l),
          TextField(
            controller: _note,
            maxLines: 5,
            minLines: 3,
            decoration: InputDecoration(
              labelText: l.optionalNote,
              hintText: l.optionalNoteHint,
            ),
          ),
        ],
      ),
    );
  }
}

/// The requester answers a proposed time with another one.
Future<void> showAskAnotherTime(BuildContext context, AudienceRequest r) =>
    showAppDialog<void>(
      context: context,
      barrierColor: Palette.scrim,
      builder: (_) => _AnotherTime(request: r),
    );

class _AnotherTime extends ConsumerStatefulWidget {
  const _AnotherTime({required this.request});
  final AudienceRequest request;

  @override
  ConsumerState<_AnotherTime> createState() => _AnotherTimeState();
}

class _AnotherTimeState extends ConsumerState<_AnotherTime> {
  final _note = TextEditingController();
  DateTime? _time;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FormDialog(
      title: l.askAnotherTime,
      icon: AppIcons.clockCounterClockwise,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.sendRequest,
          onPressed: _time == null
              ? null
              : () async {
                  await ref
                      .read(staffServiceProvider)
                      .askAnotherTime(widget.request, _time!, _note.text);
                  if (context.mounted) Navigator.of(context).pop();
                },
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ActionChip(
              avatar: Icon(
                AppIcons.calendarBlank,
                size: 16,
                color: Palette.gold,
              ),
              label: Text(_time == null ? l.chooseTime : when(context, _time!)),
              onPressed: () async {
                final now = ref.read(clockProvider)();
                final t = await pickDateTime(
                  context,
                  initial: _time ?? suggestedStart(now),
                  first: now,
                );
                if (t == null ||
                    !mounted ||
                    refusePrayerTime(ref, context, t)) {
                  return;
                }
                setState(() => _time = t);
              },
            ),
          ),
          const SizedBox(height: Space.l),
          TextField(
            controller: _note,
            maxLines: 5,
            minLines: 3,
            decoration: InputDecoration(labelText: l.optionalNote),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Meeting request: directors, advisers and chargés de mission ask; the
// minister and the secretariat receive it together and convene it.

Future<void> showMeetingRequestForm(BuildContext context, Person me) =>
    showAppDialog<void>(
      context: context,
      barrierColor: Palette.scrim,
      builder: (_) => _MeetingRequestForm(me: me),
    );

class _MeetingRequestForm extends ConsumerStatefulWidget {
  const _MeetingRequestForm({required this.me});
  final Person me;

  @override
  ConsumerState<_MeetingRequestForm> createState() =>
      _MeetingRequestFormState();
}

class _MeetingRequestFormState extends ConsumerState<_MeetingRequestForm> {
  final _subject = TextEditingController();
  bool _urgent = false;
  int _minutes = 60;
  final _times = <DateTime>[];
  final _organIds = <String>{};
  final _attendees = <String>{};
  Office _to = Office.minister;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _subject.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final now = ref.read(clockProvider)();
    final t = await pickDateTime(
      context,
      initial: _times.isEmpty
          ? suggestedStart(now)
          : _times.last.add(const Duration(days: 1)),
      first: now,
    );
    if (t == null || !mounted || refusePrayerTime(ref, context, t)) return;
    setState(() => _times.add(t));
  }

  Future<void> _send() async {
    setState(() => _tried = true);
    if (_subject.text.trim().isEmpty) return;
    setState(() => _busy = true);
    await ref
        .read(meetingServiceProvider)
        .request(
          me: widget.me,
          subject: _subject.text,
          urgent: _urgent,
          minutes: _minutes,
          preferred: _times,
          organIds: [..._organIds],
          attendeeIds: [..._attendees],
          office: _to,
        )
        .whenRefused(() {
          if (mounted) setState(() => _busy = false);
        });
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    Navigator.of(context).pop();
    toast(
      context,
      l.requestSent(headOf(l, _to)),
      icon: AppIcons.paperPlaneTilt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final organs = [
      for (final o in ref.watch(organsProvider).value ?? const <Organ>[])
        if (o.active) o,
    ];
    final colleagues = [
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        if (p.role.isStaff && p.id != widget.me.id) p,
    ];
    final missing = _tried && _subject.text.trim().isEmpty;
    return FormDialog(
      title: l.requestMeeting,
      icon: AppIcons.usersFour,
      maxWidth: 620,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.sendRequest,
          icon: const Icon(AppIcons.paperPlaneTilt, size: 18),
          onPressed: _busy ? null : _send,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WithWhom(
            me: widget.me,
            value: _to,
            onChanged: (o) => setState(() => _to = o),
          ),
          TextField(
            controller: _subject,
            autofocus: !isPhoneWidth(context),
            maxLines: 5,
            minLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.meetingTitleLabel,
              hintText: l.meetingRequestSubjectHint,
              errorText: missing ? l.errMeetingSubject : null,
            ),
          ),
          if (organs.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            FormLabel(l.bodiesLabel),
            const SizedBox(height: Space.s),
            OrgansPick(
              organs: organs,
              selected: _organIds,
              onToggle: (o) => setState(
                () => _organIds.contains(o.id)
                    ? _organIds.remove(o.id)
                    : _organIds.add(o.id),
              ),
            ),
          ],
          const SizedBox(height: Space.l),
          FormLabel(l.attendeesWanted),
          const SizedBox(height: Space.s),
          PeoplePick(
            people: colleagues,
            selected: _attendees,
            onToggle: (p) => setState(
              () => _attendees.contains(p.id)
                  ? _attendees.remove(p.id)
                  : _attendees.add(p.id),
            ),
          ),
          const SizedBox(height: Space.l),
          SwitchBox(
            title: l.audienceUrgent,
            value: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
          const SizedBox(height: Space.l),
          FormLabel(l.audienceDuration),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            children: [
              for (final m in const [30, 60, 90, 120])
                Choice(
                  label: duration(l, Duration(minutes: m)),
                  selected: _minutes == m,
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          FormLabel(l.preferredTimes),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in _times)
                InputChip(
                  label: Text(when(context, t)),
                  avatar: const Icon(AppIcons.calendarBlank, size: 16),
                  onDeleted: () => setState(() => _times.remove(t)),
                ),
              if (_times.length < 2)
                ActionChip(
                  avatar: Icon(AppIcons.plus, size: 16, color: Palette.gold),
                  label: Text(l.addTime),
                  onPressed: _addTime,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
