import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/admin.dart';
import '../../app/meetings.dart';
import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/empty_art.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/split.dart';
import '../../core/widgets/ornaments.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show PersonTap;
import '../organs/organs_ui.dart';
import '../reception/reception_ui.dart';
import '../protocol/protocol_ui.dart';
import '../agenda/appointment_editor.dart' show SpeechWantedSwitch;
import '../speeches/speeches_ui.dart' show SpeechBox;
import '../staff/instructions_screen.dart' show askNote;
import '../staff/staff_ui.dart' show when;

/// Meetings: the board of the minister and the secretariat (convene,
/// follow the answers, record decisions), and each person's invitations.

Color responseColor(MeetingResponse r) => switch (r) {
  MeetingResponse.pending => Palette.muted,
  MeetingResponse.present => Palette.ok,
  MeetingResponse.absent => Palette.alert,
  MeetingResponse.represented => Palette.info,
};

IconData responseIcon(MeetingResponse r) => switch (r) {
  MeetingResponse.pending => PhosphorIconsBold.hourglass,
  MeetingResponse.present => PhosphorIconsBold.check,
  MeetingResponse.absent => PhosphorIconsBold.x,
  MeetingResponse.represented => PhosphorIconsBold.userSwitch,
};

String responseName(AppLocalizations l, MeetingResponse r) => switch (r) {
  MeetingResponse.pending => l.responsePending,
  MeetingResponse.present => l.responsePresent,
  MeetingResponse.absent => l.responseAbsent,
  MeetingResponse.represented => l.responseRepresented,
};

Color get _live => Palette.ok;
String meetingHeroTag(Meeting m) => 'meeting-${m.id}';

Map<String, Person> _peopleById(WidgetRef ref) => {
  for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
    p.id: p,
};

/// The board: under way, upcoming, past.
class MeetingsScreen extends ConsumerWidget {
  const MeetingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final async = ref.watch(meetingsProvider);
    final all = async.value ?? const <Meeting>[];
    final loading = async.isLoading && !async.hasValue;
    final live = [
      for (final m in all)
        if (m.isLive(now)) m,
    ];
    final upcoming = [
      for (final m in all)
        if (m.isUpcoming(now)) m,
    ];
    final past = [
      for (final m in all.reversed)
        if (m.isOver(now) || m.cancelled) m,
    ];

    final first = [...live, ...upcoming, ...past].firstOrNull;
    Widget section(
      String label,
      List<Meeting> items,
      BoxTone tone,
      IconData icon,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: BoxSection(
        rows: true,
        heading: SectionHeading(
          label: label,
          count: items.length,
          tone: tone,
          icon: icon,
        ),
        child: ShowMore<Meeting>(
          items: items,
          pageSize: 6,
          builder: (context, m, i) => GroupedItem(
            index: i,
            child: Reveal(
              index: i,
              child: SplitSelectable(
                id: m.id,
                child: MeetingCard(meeting: m),
              ),
            ),
          ),
        ),
      ),
    );

    return AppShell(
      location: '/meetings',
      title: l.navMeetings,
      subtitle: l.meetingsSubtitle,
      actions: [
        PillButton(
          label: l.newMeeting,
          icon: const Icon(PhosphorIconsBold.calendarPlus, size: 20),
          onPressed: () => showMeetingEditor(context),
        ),
      ],
      child: SplitPane(
        detailTop: Space.xl,
        initial: first == null
            ? null
            : SplitDetail(first.id, (_) => meetingPane(first)),
        list: PageListView(
          padding: EdgeInsets.only(bottom: pageEndPadding(context)),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (failedEmpty(async))
                      LoadError(onRetry: () => ref.invalidate(meetingsProvider))
                    else if (loading)
                      const SkeletonList(count: 3, height: 150)
                    else if (all.isEmpty)
                      EmptyState(
                        icon: PhosphorIconsBold.usersThree,
                        message: l.noMeetings,
                        art: EmptyArt.dawn,
                      )
                    else ...[
                      if (live.isNotEmpty)
                        section(
                          l.liveNow,
                          live,
                          BoxTone.agenda,
                          PhosphorIconsFill.broadcast,
                        ),
                      section(
                        l.upcomingMeetings,
                        upcoming,
                        BoxTone.people,
                        PhosphorIconsFill.usersThree,
                      ),
                      if (past.isNotEmpty)
                        section(
                          l.pastMeetings,
                          past,
                          BoxTone.past,
                          PhosphorIconsFill.clock,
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

/// One meeting in a list: date tile, title, time and place, faces with
/// their answers. A tap grows it into the full sheet.
class MeetingCard extends ConsumerWidget {
  const MeetingCard({super.key, required this.meeting, this.mine = false});
  final Meeting meeting;

  /// Shown in the person's own space: their answer buttons on the card.
  final bool mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).languageCode;
    final now = ref.watch(minuteProvider);
    final people = _peopleById(ref);
    final organMap = ref.watch(organMapProvider);
    final m = meeting;
    final live = m.isLive(now);
    final over = m.isOver(now);
    final accent = m.cancelled
        ? Palette.muted
        : live
        ? _live
        : Palette.gold;
    final myId = ref.watch(currentUserProvider).value?.personId;
    final me = myId == null ? null : m.inviteeOf(myId);

    final state = m.cancelled
        ? Pill(
            label: l.meetingCancelled,
            icon: PhosphorIconsBold.prohibit,
            color: Palette.muted,
          )
        : live
        ? Pill(
            label: l.liveNow,
            icon: PhosphorIconsFill.circle,
            color: _live,
            filled: true,
          )
        : m.closedAt != null
        ? Pill(
            label: l.meetingClosed,
            icon: PhosphorIconsBold.sealCheck,
            color: Palette.gold,
          )
        : null;

    final card = Container(
      decoration: boxed(
        context,
        BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.card),
          // The meeting going on now is framed; the rest stay calm.
          border: Border.all(
            color: live ? _live : Palette.border,
            width: live ? 1.5 : 1,
          ),
          color: Palette.card,
          boxShadow: Elevation.card,
        ),
      ),
      padding: const EdgeInsets.all(Space.card),
      child: Opacity(
        opacity: m.cancelled || (over && !live) ? .7 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date tile: the day in large figures, like a calendar leaf.
                Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: Space.s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radii.field),
                    color: Palette.inner,
                  ),
                  child: Column(
                    children: [
                      Text(
                        latinDigits(DateFormat.MMM(locale).format(m.start))
                            .toUpperCase(),
                        style: text.labelSmall?.copyWith(color: accent),
                      ),
                      Text(
                        '${m.start.day}',
                        style: text.headlineMedium?.copyWith(
                          color: accent,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state != null || (m.urgent && !over)) ...[
                        Wrap(
                          spacing: Space.s,
                          runSpacing: Space.xs,
                          children: [
                            ?state,
                            if (m.urgent && !over && !m.cancelled)
                              const UrgentPill(),
                          ],
                        ),
                        const SizedBox(height: Space.s),
                      ],
                      NameText(
                        m.title,
                        maxLines: 2,
                        style: text.titleLarge?.copyWith(
                          height: 1.25,
                          decoration: m.cancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        hmRange(context, m.start, m.end),
                        style: text.bodySmall,
                      ),
                      if (m.location != null)
                        NameText(
                          m.location!,
                          maxLines: 1,
                          style: text.bodySmall,
                        ),
                      if (m.organIds.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: Space.xs),
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsBold.buildings,
                                size: 14,
                                color: Palette.gold,
                              ),
                              const SizedBox(width: Space.xs),
                              Expanded(
                                child: Text(
                                  [
                                    for (final id in m.organIds)
                                      if (organMap[id] != null)
                                        organMap[id]!.monogram,
                                  ].join('  ·  '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    color: Palette.gold,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.m),
            Row(
              children: [
                Expanded(
                  child: _Faces(meeting: m, people: people),
                ),
                const SizedBox(width: Space.s),
                _Tally(meeting: m),
              ],
            ),
            if (mine && me != null && !over && !m.cancelled) ...[
              const SizedBox(height: Space.m),
              AnswerBar(meeting: m, me: me),
            ],
          ],
        ),
      ),
    );

    return Pressable(
      onTap: () => showMeetingSheet(context, m),
      semanticLabel: m.title,
      child: card,
    );
  }
}

/// Overlapping portraits, each with a small dot in the colour of the answer.
class _Faces extends StatelessWidget {
  const _Faces({required this.meeting, required this.people});
  final Meeting meeting;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) {
    const size = 34.0;
    final shown = meeting.invitees.take(6).toList();
    final more = meeting.invitees.length - shown.length;
    return SizedBox(
      height: size + 4,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            PositionedDirectional(
              start: i * (size - 10),
              child: _Face(
                invitee: shown[i],
                person: people[shown[i].personId],
              ),
            ),
          if (more > 0)
            PositionedDirectional(
              start: shown.length * (size - 10) + Space.s,
              top: Space.s,
              child: Text(
                '+$more',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({required this.invitee, required this.person, this.size = 34});
  final MeetingInvitee invitee;
  final Person? person;
  final double size;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.surfaceLow,
        ),
        padding: const EdgeInsets.all(2),
        child: GoldAvatar(
          initials: person?.initials ?? invitee.name.characters.first,
          size: size - 4,
          photo: photoProvider(person?.photoUrl),
        ),
      ),
      PositionedDirectional(
        end: -1,
        bottom: -1,
        child: Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: responseColor(invitee.response),
            border: Border.all(color: Palette.surfaceLow, width: 2),
          ),
        ),
      ),
    ],
  );
}

/// "3 ✓  1 ✕  1 ⇄" in one quiet line.
class _Tally extends StatelessWidget {
  const _Tally({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in const [
          MeetingResponse.present,
          MeetingResponse.represented,
          MeetingResponse.absent,
          MeetingResponse.pending,
        ])
          if (meeting.count(r) > 0)
            Tooltip(
              message: responseName(l, r),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: Space.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(responseIcon(r), size: 14, color: responseColor(r)),
                    const SizedBox(width: Space.xs),
                    Text(
                      '${meeting.count(r)}',
                      style: text.labelLarge?.copyWith(color: responseColor(r)),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// The invitee's three answers, as one segmented row.
class AnswerBar extends ConsumerWidget {
  const AnswerBar({super.key, required this.meeting, required this.me});
  final Meeting meeting;
  final MeetingInvitee me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final service = ref.read(meetingServiceProvider);

    Future<void> pick(MeetingResponse r) async {
      String? delegate;
      if (r == MeetingResponse.represented) {
        delegate = await askNote(
          context,
          title: l.delegateTitle,
          hint: l.delegateHint,
          icon: PhosphorIconsBold.userSwitch,
          action: l.responseRepresented,
        );
        if (delegate == null || delegate.trim().isEmpty) return;
      }
      HapticFeedback.mediumImpact();
      await service.respond(meeting, r, delegate: delegate);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.yourAnswer.toUpperCase(),
          style: text.labelSmall?.copyWith(
            color: Palette.accent,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            for (final r in const [
              MeetingResponse.present,
              MeetingResponse.represented,
              MeetingResponse.absent,
            ]) ...[
              if (r != MeetingResponse.present) const SizedBox(width: Space.s),
              Expanded(
                child: _AnswerButton(
                  label: responseName(l, r),
                  icon: responseIcon(r),
                  color: responseColor(r),
                  on: me.response == r,
                  onTap: () => pick(r),
                ),
              ),
            ],
          ],
        ),
        if (me.response == MeetingResponse.represented &&
            me.delegate != null) ...[
          const SizedBox(height: Space.s),
          Text(
            l.representedBy(me.delegate!),
            style: text.bodySmall?.copyWith(
              color: responseColor(MeetingResponse.represented),
            ),
          ),
        ],
      ],
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.on,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    radius: Radii.button,
    onTap: onTap,
    semanticLabel: label,
    // Mockup: the chosen answer in ink, the others plain white; the
    // colour only marks the chosen answer's icon.
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: Space.s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.button),
        color: on ? Palette.ink : Palette.card,
        border: Border.all(color: on ? Palette.ink : Palette.border),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (on) ...[
                Icon(icon, size: 16, color: Palette.onInk),
                const SizedBox(width: Space.xs),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: on ? Palette.onInk : Palette.text,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The full meeting: in the pane beside the list on wide windows, in a
/// sheet grown from its card otherwise. Live.
Future<void> showMeetingSheet(BuildContext context, Meeting initial) async {
  if (openDetail(context, initial.id, (_) => meetingPane(initial))) return;
  await showDetailSheet<void>(
    context: context,
    maxWidth: 600,
    child: _LiveMeeting(initial: initial),
  );
}

/// The pane content beside the split list.
Widget meetingPane(Meeting m) => Padding(
  padding: const EdgeInsets.only(bottom: Space.l),
  child: GlassCard(
    padding: EdgeInsets.zero,
    child: _LiveMeeting(initial: m),
  ),
);

class _LiveMeeting extends ConsumerWidget {
  const _LiveMeeting({required this.initial});
  final Meeting initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = [
      ...ref.watch(meetingsProvider).value ?? const <Meeting>[],
      ...ref.watch(myMeetingsProvider).value ?? const <Meeting>[],
    ];
    final m = all.where((x) => x.id == initial.id).firstOrNull ?? initial;
    return _MeetingDetails(meeting: m);
  }
}

/// A line of a meeting's boxes.
const _line = EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm);

class _MeetingDetails extends ConsumerWidget {
  const _MeetingDetails({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final now = ref.watch(minuteProvider);
    final role = ref.watch(currentUserProvider).value?.role;
    final manage = role?.handlesAudiences ?? false;
    final myId = ref.watch(currentUserProvider).value?.personId;
    final people = _peopleById(ref);
    final service = ref.read(meetingServiceProvider);
    final organMap = ref.watch(organMapProvider);
    final m = meeting;
    final me = myId == null ? null : m.inviteeOf(myId);
    final live = m.isLive(now);
    final over = m.isOver(now);
    final points = [
      for (final p in (m.agenda ?? '').split('\n'))
        if (p.trim().isNotEmpty) p.trim(),
    ];

    return SingleChildScrollView(
      padding: detailPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (m.urgent && !over && !m.cancelled) ...[
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: UrgentPill(),
            ),
            const SizedBox(height: Space.s),
          ],
          if (live || m.cancelled || m.closedAt != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: m.cancelled
                  ? Pill(label: l.meetingCancelled, color: Palette.muted)
                  : live
                  ? Pill(
                      label: l.liveNow,
                      icon: PhosphorIconsFill.circle,
                      color: _live,
                      filled: true,
                    )
                  : Pill(
                      label: l.meetingClosed,
                      icon: PhosphorIconsBold.sealCheck,
                    ),
            ),
          const SizedBox(height: Space.s),
          Text(
            isolate(m.title),
            style: text.headlineSmall?.copyWith(
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Space.m),
          DetailBox(
            rows: [
              DetailFact(
                label: l.meetingWhen,
                value:
                    '${shortDay(context, m.start)}${l.localeName == 'ar' ? '، ' : ', '}'
                    '${hmRange(context, m.start, m.end)}',
              ),
              if (m.location != null)
                DetailFact(label: l.locationLabel, value: isolate(m.location!)),
              if (m.createdBy.isNotEmpty)
                DetailFact(
                  label: l.meetingChair,
                  value: officeName(l, m.createdBy),
                ),
            ],
          ),
          if (me != null && !over && !m.cancelled) ...[
            const SizedBox(height: Space.m),
            AnswerBar(meeting: m, me: me),
          ],
          SpeechBox(event: SharedEvent.ofMeeting(m), top: Space.sm),
          if (points.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            DetailBox(
              title: l.agendaSection,
              rows: [
                for (var i = 0; i < points.length; i++)
                  Padding(
                    padding: _line,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Palette.gold.withValues(alpha: .14),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: text.labelMedium?.copyWith(
                              color: Palette.gold,
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Text(
                            isolate(points[i]),
                            style: text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Space.sm),
          DetailBox(
            title: l.participants,
            count: m.invitees.length,
            indent: Space.m + 48 + Space.sm,
            rows: [
              for (final i in m.invitees)
                Padding(
                  padding: _line,
                  child: Row(
                    children: [
                      PersonTap(
                        person: people[i.personId],
                        child: _Face(
                          invitee: i,
                          person: people[i.personId],
                          size: 44,
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NameText(i.name, style: text.titleMedium),
                            Text(
                              i.response == MeetingResponse.represented &&
                                      i.delegate != null
                                  ? l.representedBy(i.delegate!)
                                  : (ar ? i.titleAr : i.titleFr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      // Phones: the answer as a round badge, so names fit.
                      if (isPhoneWidth(context))
                        Tooltip(
                          message: responseName(l, i.response),
                          child: Semantics(
                            label: responseName(l, i.response),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: responseColor(i.response)
                                    .withValues(alpha: .14),
                              ),
                              child: Icon(
                                responseIcon(i.response),
                                size: 16,
                                color: responseColor(i.response),
                              ),
                            ),
                          ),
                        )
                      else
                        Pill(
                          label: responseName(l, i.response),
                          icon: responseIcon(i.response),
                          color: responseColor(i.response),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          if (m.guests.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            DetailBox(
              title: l.outsideGuests,
              count: m.guests.length,
              rows: [
                if (manage)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.m,
                      0,
                      Space.m,
                      Space.sm,
                    ),
                    child: Text(l.outsideHint, style: text.bodySmall),
                  ),
                for (final g in m.guests)
                  Padding(
                    padding: _line,
                    child: GuestRow(guest: g, organ: organMap[g.organId]),
                  ),
              ],
            ),
          ],
          if (!m.cancelled && (manage || m.decisions.isNotEmpty)) ...[
            const SizedBox(height: Space.sm),
            DetailBox(
              title: l.decisions,
              count: m.decisions.length,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.m,
                  Space.xs,
                  Space.m,
                  Space.m,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (m.decisions.isEmpty)
                      Text(l.noDecisions, style: text.bodySmall),
                    for (final d in m.decisions)
                      _DecisionRow(
                        meeting: m,
                        decision: d,
                        canEdit: manage && m.closedAt == null,
                      ),
                    if (manage && m.closedAt == null) ...[
                      const SizedBox(height: Space.s),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: PillButton(
                          label: l.addDecision,
                          kind: PillKind.outline,
                          height: 44,
                          icon: const Icon(PhosphorIconsBold.gavel, size: 18),
                          onPressed: () => showDecisionForm(context, m),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (manage && !m.cancelled && m.closedAt == null) ...[
            const SizedBox(height: Space.m),
            if (live || over)
              PillButton(
                label: l.closeMinutes,
                height: 52,
                icon: const Icon(PhosphorIconsBold.sealCheck, size: 20),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  service.close(m);
                },
              ),
            if (live || over) const SizedBox(height: Space.s),
            Row(
              children: [
                if (!over)
                  Expanded(
                    child: PillButton(
                      label: l.edit,
                      kind: live || over ? PillKind.outline : PillKind.gold,
                      height: 48,
                      icon: const Icon(
                        PhosphorIconsBold.pencilSimple,
                        size: 18,
                      ),
                      onPressed: () {
                        closeDetail(context);
                        showMeetingEditor(context, existing: m);
                      },
                    ),
                  ),
                if (!over) const SizedBox(width: Space.s),
                Expanded(
                  child: PillButton(
                    label: l.cancelMeeting,
                    kind: PillKind.ghost,
                    height: 48,
                    onPressed: () async {
                      final ok = await showAppAlert<bool>(
                        context: context,
                        title: l.cancelMeeting,
                        message: l.cancelMeetingConfirm(m.title),
                        actions: [
                          AlertAction(l.cancelMeeting, true, destructive: true),
                          AlertAction(l.back, false),
                        ],
                      );
                      if (ok ?? false) await service.cancel(m);
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DecisionRow extends ConsumerWidget {
  const _DecisionRow({
    required this.meeting,
    required this.decision,
    required this.canEdit,
  });
  final Meeting meeting;
  final MeetingDecision decision;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final d = decision;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.s),
      padding: const EdgeInsets.all(Space.sm),
      decoration: BoxDecoration(
        color: Palette.text.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Radii.field),
        border: BorderDirectional(
          start: BorderSide(color: Palette.gold, width: 3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isolate(d.text), style: text.bodyMedium),
                if (d.personName != null || d.instructionId != null) ...[
                  const SizedBox(height: Space.xs),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.xs,
                    children: [
                      if (d.personName != null)
                        Text(
                          [
                            isolate(d.personName!),
                            if (d.dueAt != null) when(context, d.dueAt!),
                          ].join('  ·  '),
                          style: text.bodySmall?.copyWith(color: Palette.gold),
                        ),
                      if (d.instructionId != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsBold.paperPlaneTilt,
                              size: 14,
                              color: _live,
                            ),
                            const SizedBox(width: Space.xs),
                            Text(
                              l.sentAsInstruction,
                              style: text.bodySmall?.copyWith(color: _live),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (canEdit && d.instructionId == null)
            IconButton(
              tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
              icon: Icon(
                PhosphorIconsBold.trash,
                size: 18,
                color: Palette.muted,
              ),
              onPressed: () =>
                  ref.read(meetingServiceProvider).removeDecision(meeting, d),
            ),
        ],
      ),
    );
  }
}

/// Convene a meeting, or edit one.
Future<void> showMeetingEditor(BuildContext context, {Meeting? existing}) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _MeetingEditor(existing: existing),
    );

class _MeetingEditor extends ConsumerStatefulWidget {
  const _MeetingEditor({this.existing});
  final Meeting? existing;

  @override
  ConsumerState<_MeetingEditor> createState() => _MeetingEditorState();
}

class _MeetingEditorState extends ConsumerState<_MeetingEditor> {
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _agenda = TextEditingController(text: widget.existing?.agenda);
  late final _location = TextEditingController(text: widget.existing?.location);
  late final _to = <String>{...?widget.existing?.inviteeIds};
  late final _organIds = <String>{...?widget.existing?.organIds};
  late final _guests = <MeetingGuest>[...?widget.existing?.guests];
  final _guestName = TextEditingController();
  final _guestTitle = TextEditingController();

  /// Picking a body invites its head; unpicking removes its people.
  void _toggleOrgan(Organ o) => setState(() {
    if (_organIds.remove(o.id)) {
      _guests.removeWhere((g) => g.organId == o.id);
    } else {
      _organIds.add(o.id);
      _guests.addAll(o.people.take(1));
    }
  });

  void _addGuest() {
    final n = _guestName.text.trim();
    if (n.isEmpty) return;
    final t = _guestTitle.text.trim();
    setState(() {
      _guests.add(MeetingGuest(name: n, title: t.isEmpty ? null : t));
      _guestName.clear();
      _guestTitle.clear();
    });
  }

  late int _minutes = widget.existing?.minutes ?? 60;
  late bool _urgent = widget.existing?.urgent ?? false;
  late bool _speech = widget.existing?.speechWanted ?? false;
  String _query = '';
  late DateTime _start = widget.existing?.start ?? _defaultStart();
  bool _busy = false;
  bool _tried = false;

  static const _durations = [30, 45, 60, 90, 120];

  DateTime _defaultStart() {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month, now.day + 1, 10);
  }

  @override
  void dispose() {
    _title.dispose();
    _agenda.dispose();
    _location.dispose();
    _guestName.dispose();
    _guestTitle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final people = [
      for (final p in ref.watch(staffPeopleProvider).value ?? const <Person>[])
        if (p.role.isStaff) p,
    ];
    final organs = [
      for (final o in ref.watch(organsProvider).value ?? const <Organ>[])
        if (o.active) o,
    ];
    final organMap = ref.watch(organMapProvider);
    final titleMissing = _title.text.trim().isEmpty;
    final nobody = _to.isEmpty;
    final rooms = ref.watch(settingsProvider).rooms;
    final places = rooms.isNotEmpty ? rooms : defaultRooms(ar);

    Future<void> save() async {
      setState(() => _tried = true);
      if (titleMissing || nobody) return;
      if (prayerClashText(ref, context, _start, _minutes) != null) return;
      setState(() => _busy = true);
      await ref
          .read(meetingServiceProvider)
          .save(
            existing: widget.existing,
            title: _title.text,
            agenda: _agenda.text,
            location: _location.text,
            start: _start,
            minutes: _minutes,
            invitees: [
              for (final p in people)
                if (_to.contains(p.id)) p,
            ],
            organIds: [..._organIds],
            guests: [..._guests],
            urgent: _urgent,
            speechWanted: _speech,
          )
          .whenRefused(() {
            if (mounted) setState(() => _busy = false);
          });
      HapticFeedback.mediumImpact();
      if (!context.mounted) return;
      Navigator.of(context).pop();
      toast(context, l.meetingSaved, icon: PhosphorIconsBold.paperPlaneTilt);
    }

    return FormDialog(
      title: widget.existing == null ? l.newMeeting : l.editMeeting,
      icon: PhosphorIconsBold.usersThree,
      maxWidth: 640,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: widget.existing == null ? l.convene : l.save,
          icon: const Icon(PhosphorIconsBold.paperPlaneTilt, size: 18),
          onPressed: _busy ? null : save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            autofocus: widget.existing == null,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.meetingTitleLabel,
              hintText: l.meetingTitleHint,
              errorText: _tried && titleMissing ? l.errMeetingTitle : null,
            ),
          ),
          const SizedBox(height: Space.m),
          // When: one chip opens the date and time picker.
          Text(l.meetingWhen, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InputChip(
              avatar: Icon(
                PhosphorIconsBold.calendarBlank,
                size: 16,
                color: Palette.gold,
              ),
              label: Text(when(context, _start)),
              onPressed: () async {
                final now = ref.read(clockProvider)();
                final t = await pickDateTime(
                  context,
                  initial: _start,
                  first: now,
                );
                if (t != null) setState(() => _start = t);
              },
            ),
          ),
          const SizedBox(height: Space.m),
          Text(l.durationLabel, style: text.labelSmall),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final m in _durations)
                ChoiceChip(
                  label: Text(duration(l, Duration(minutes: m))),
                  selected: _minutes == m,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _minutes == m ? Palette.night : Palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
          ProtocolTimeNote(start: _start, minutes: _minutes),
          const SizedBox(height: Space.l),
          Row(
            children: [
              Text(l.participants, style: text.labelSmall),
              const SizedBox(width: Space.s),
              Text('${_to.length}', style: text.labelSmall),
            ],
          ),
          const SizedBox(height: Space.s),
          if (people.length > 10) ...[
            TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: l.searchHint,
                isDense: true,
                prefixIcon: const Icon(
                  PhosphorIconsBold.magnifyingGlass,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(height: Space.sm),
          ],
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final p in people)
                if (_query.isEmpty ||
                    _to.contains(p.id) ||
                    '${p.fullName} ${p.titleFr} ${p.titleAr}'
                        .toLowerCase()
                        .contains(_query))
                  PersonPick(
                    person: p,
                    selected: _to.contains(p.id),
                    onTap: () => setState(
                      () =>
                          _to.contains(p.id) ? _to.remove(p.id) : _to.add(p.id),
                    ),
                  ),
            ],
          ),
          if (_tried && nobody) ...[
            const SizedBox(height: Space.s),
            Text(
              l.errMeetingInvitees,
              style: text.bodySmall?.copyWith(color: Palette.alert),
            ),
          ],
          if (organs.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            Text(l.bodiesLabel, style: text.labelSmall),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final o in organs)
                  OrganChip(
                    organ: o,
                    selected: _organIds.contains(o.id),
                    onTap: () => _toggleOrgan(o),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Space.l),
          TextField(
            controller: _location,
            decoration: InputDecoration(
              labelText: l.locationLabel,
              prefixIcon: const Icon(PhosphorIconsBold.mapPin, size: 20),
            ),
          ),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final p in places)
                ActionChip(
                  label: Text(p),
                  onPressed: () => setState(() => _location.text = p),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          UrgencyChoice(
            urgent: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
          if (ref.watch(moduleOnProvider(AppModule.speeches))) ...[
            const SizedBox(height: Space.s),
            SpeechWantedSwitch(
              value: _speech,
              onChanged: (v) => setState(() => _speech = v),
            ),
          ],
          const SizedBox(height: Space.l),
          Text(l.outsideGuests, style: text.labelSmall),
          Text(l.outsideHint, style: text.bodySmall),
          const SizedBox(height: Space.s),
          for (final g in _guests)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: GuestRow(
                guest: g,
                organ: organMap[g.organId],
                onRemove: () => setState(() => _guests.remove(g)),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _guestName,
                  decoration: InputDecoration(
                    labelText: l.contactName,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: TextField(
                  controller: _guestTitle,
                  onSubmitted: (_) => _addGuest(),
                  decoration: InputDecoration(
                    labelText: l.contactTitle,
                    isDense: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: l.addGuest,
                onPressed: _addGuest,
                icon: Icon(PhosphorIconsBold.plusCircle, color: Palette.gold),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          TextField(
            controller: _agenda,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: l.meetingAgendaLabel,
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}

/// Record a decision; with a person, it can go out as an instruction.
Future<void> showDecisionForm(BuildContext context, Meeting m) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => _DecisionForm(meeting: m),
    );

class _DecisionForm extends ConsumerStatefulWidget {
  const _DecisionForm({required this.meeting});
  final Meeting meeting;

  @override
  ConsumerState<_DecisionForm> createState() => _DecisionFormState();
}

class _DecisionFormState extends ConsumerState<_DecisionForm> {
  final _text = TextEditingController();
  String? _personId;
  DateTime? _due;
  bool _asInstruction = true;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final m = widget.meeting;
    final all = _peopleById(ref);
    // The meeting's participants first, then everyone else.
    final people = [
      for (final id in m.inviteeIds)
        if (all[id] != null) all[id]!,
      for (final p in all.values)
        if (p.role.isStaff && !m.inviteeIds.contains(p.id)) p,
    ];
    final person = _personId == null ? null : all[_personId];
    final empty = _text.text.trim().isEmpty;

    return FormDialog(
      title: l.addDecision,
      icon: PhosphorIconsBold.gavel,
      maxWidth: 560,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          icon: const Icon(PhosphorIconsBold.check, size: 18),
          onPressed: _busy
              ? null
              : () async {
                  setState(() => _tried = true);
                  if (empty) return;
                  setState(() => _busy = true);
                  await ref
                      .read(meetingServiceProvider)
                      .addDecision(
                        m,
                        text: _text.text,
                        person: person,
                        dueAt: _due,
                        asInstruction: _asInstruction,
                      )
                      .whenRefused(() {
                        if (mounted) setState(() => _busy = false);
                      });
                  HapticFeedback.mediumImpact();
                  if (context.mounted) Navigator.of(context).pop();
                },
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.decisionText,
              errorText: _tried && empty ? l.errDecisionText : null,
            ),
          ),
          const SizedBox(height: Space.m),
          AppSelect<String?>(
            label: l.decisionOwner,
            initialValue: _personId,
            icon: PhosphorIconsBold.userCircle,
            searchHint: l.searchHint,
            options: [
              SelectOption(value: null, label: l.noneOption),
              for (final p in people)
                SelectOption(
                  value: p.id,
                  label: p.fullName,
                  subtitle: ar ? p.titleAr : p.titleFr,
                  leading: GoldAvatar(
                    initials: p.initials,
                    size: 32,
                    photo: photoProvider(p.photoUrl),
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _personId = v),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: person == null
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: Space.m),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: InputChip(
                          avatar: Icon(
                            PhosphorIconsBold.calendarBlank,
                            size: 16,
                            color: Palette.gold,
                          ),
                          label: Text(
                            _due == null ? l.setDueDate : when(context, _due!),
                          ),
                          onPressed: () async {
                            final now = ref.read(clockProvider)();
                            final t = await pickDateTime(
                              context,
                              initial:
                                  _due ??
                                  DateTime(
                                    now.year,
                                    now.month,
                                    now.day + 7,
                                    12,
                                  ),
                              first: now,
                            );
                            if (t != null) setState(() => _due = t);
                          },
                          onDeleted: _due == null
                              ? null
                              : () => setState(() => _due = null),
                        ),
                      ),
                      const SizedBox(height: Space.s),
                      SwitchListTile(
                        value: _asInstruction,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.sendAsInstruction,
                          style: text.bodyMedium,
                        ),
                        secondary: Icon(
                          PhosphorIconsBold.paperPlaneTilt,
                          color: Palette.gold,
                        ),
                        onChanged: (v) => setState(() => _asInstruction = v),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// "Mes réunions" in the person's own space: upcoming and live meetings,
/// with the answer buttons on each card.
class MyMeetings extends ConsumerWidget {
  const MyMeetings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(minuteProvider);
    final mine = [
      for (final m in ref.watch(myMeetingsProvider).value ?? const <Meeting>[])
        if (!m.cancelled && !m.isOver(now)) m,
    ];
    if (mine.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.xl),
        SectionHeading(label: l.myMeetings, count: mine.length),
        const SizedBox(height: Space.m),
        ShowMore<Meeting>(
          items: mine,
          pageSize: 3,
          builder: (context, m, _) => Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: MeetingCard(meeting: m, mine: true),
          ),
        ),
      ],
    );
  }
}

/// A person to invite: portrait and name, gold when chosen.
class PersonPick extends StatelessWidget {
  const PersonPick({
    super.key,
    required this.person,
    required this.selected,
    required this.onTap,
  });
  final Person person;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        radius: Radii.chip,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsetsDirectional.fromSTEB(
            Space.xs,
            Space.xs,
            Space.sm,
            Space.xs,
          ),
          decoration: BoxDecoration(
            color: selected ? Palette.gold : Palette.surfaceHigh,
            borderRadius: BorderRadius.circular(Radii.chip),
            border: Border.all(color: selected ? Palette.gold : Palette.stroke),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GoldAvatar(
                initials: person.initials,
                size: 28,
                photo: photoProvider(person.photoUrl),
              ),
              const SizedBox(width: Space.s),
              Flexible(
                child: NameText(
                  person.fullName,
                  style: text.labelLarge?.copyWith(
                    color: selected ? Palette.night : Palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: selected
                    ? Padding(
                        padding: EdgeInsetsDirectional.only(start: Space.xs),
                        child: Icon(
                          PhosphorIconsBold.check,
                          size: 14,
                          color: Palette.night,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Meeting places offered until the super-admin sets the ministry's own.
List<String> defaultRooms(bool ar) => [
  ar ? 'مكتب الوزير' : 'Bureau du Ministre',
  ar ? 'قاعة اجتماعات الديوان' : 'Salle de réunion du cabinet',
];
