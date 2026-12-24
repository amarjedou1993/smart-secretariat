import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/cleared.dart';
import '../../core/widgets/swipe.dart';
import '../../core/widgets/boxes.dart';

import '../../app/admin.dart';
import '../../app/meetings.dart';
import '../../app/providers.dart';
import '../../app/reception.dart' show minuteProvider;
import '../../app/staff.dart';
import '../../core/photo.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/modal.dart';
import '../../core/widgets/split.dart';
import '../../core/widgets/select.dart';
import '../../core/widgets/pickers.dart';
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart';
import '../../core/refusal.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../directory/directory_screen.dart' show PersonTap;
import '../directory/people_pick.dart';
import '../organs/organs_ui.dart';
import '../reception/reception_ui.dart';
import '../protocol/protocol_ui.dart';
import '../agenda/appointment_editor.dart' show SpeechWantedSwitch;
import '../brief/weekly_pdf.dart' show showPdfViewer;
import '../speeches/speeches_ui.dart' show SpeechBox;
import '../staff/instructions_screen.dart' show askNote;
import '../staff/staff_ui.dart' show when;
import 'minutes_pdf.dart';

/// Meetings: the board of the minister and the secretariat (convene,
/// follow the answers, record decisions), and each person's invitations.

Color responseColor(MeetingResponse r) => switch (r) {
  MeetingResponse.pending => Palette.muted,
  MeetingResponse.present => Palette.ok,
  MeetingResponse.absent => Palette.alert,
  MeetingResponse.represented => Palette.info,
};

IconData responseIcon(MeetingResponse r) => switch (r) {
  MeetingResponse.pending => AppIcons.hourglass,
  MeetingResponse.present => AppIcons.check,
  MeetingResponse.absent => AppIcons.x,
  MeetingResponse.represented => AppIcons.userSwitch,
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
    final past = ref
        .watch(clearedProvider)
        .keep(
          all.reversed.where((m) => m.isOver(now) || m.cancelled),
          Clearable.meeting,
        );

    final first = [...live, ...upcoming, ...past].firstOrNull;
    Widget section(
      String label,
      List<Meeting> items,
      BoxTone tone,
      IconData icon,
    ) => Padding(
      padding: EdgeInsets.only(bottom: groupGap(context)),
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
            child: SwipeRow(
              clear: items == past ? Clearable.meeting(m) : null,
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
          icon: const Icon(AppIcons.calendarPlus, size: 20),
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
                    else if (all.isEmpty) ...[
                      HeadingLine(
                        SectionHeading(
                          label: l.upcomingMeetings,
                          count: 0,
                          tone: BoxTone.people,
                          icon: AppIconsFill.usersThree,
                        ),
                      ),
                      EmptyState(
                        icon: AppIcons.usersFour,
                        message: l.noMeetings,
                      ),
                    ] else ...[
                      if (live.isNotEmpty)
                        section(
                          l.liveNow,
                          live,
                          BoxTone.agenda,
                          AppIconsFill.broadcast,
                        ),
                      section(
                        l.upcomingMeetings,
                        upcoming,
                        BoxTone.people,
                        AppIconsFill.usersThree,
                      ),
                      if (past.isNotEmpty)
                        section(
                          l.pastMeetings,
                          past,
                          BoxTone.past,
                          AppIconsFill.clock,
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
    final myId = ref.watch(currentUserProvider).value?.personId;
    final me = myId == null ? null : m.inviteeOf(myId);

    final state = m.cancelled
        ? Pill(
            label: l.meetingCancelled,
            icon: AppIcons.prohibit,
            color: Palette.muted,
          )
        : live
        ? Pill(
            label: l.liveNow,
            icon: AppIconsFill.circle,
            color: _live,
            filled: true,
          )
        : m.closedAt != null
        ? Pill(
            label: l.meetingClosed,
            icon: AppIcons.sealCheck,
            color: Palette.accent,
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
      padding: isPhoneWidth(context)
          ? const EdgeInsets.fromLTRB(17, 16, 17, 13.5)
          : isInnerBox(context)
          ? EdgeInsets.fromLTRB(17, 16, 17, mine ? 16.4 : 14)
          : const EdgeInsets.symmetric(horizontal: 21, vertical: 21),
      child: Opacity(
        opacity: m.cancelled ? .7 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                DateLeaf(
                  width: 64,
                  month: latinDigits(DateFormat.MMM(locale).format(m.start)),
                  day: m.start.day,
                  quiet: over && !live,
                ),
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
                      ],
                      Seat(
                        phone: arabicAir(context, 1.6),
                        upright: 1.4,
                        big: .4,
                        child: NameText(
                          m.title,
                          maxLines: 2,
                          style: text.titleLarge?.copyWith(
                            fontSize: cardTitleSize(context),
                            fontWeight: Weights.name,
                            height: isPhoneWidth(context)
                                ? headLine(context, 1.304)
                                : cardTitleHeight(context),
                            decoration: m.cancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                          top: isPhoneWidth(context) ? 3.6 : 3,
                        ),
                      ),
                      Seat(
                        big: -1.2,
                        child: Text(
                          hmRange(context, m.start, m.end),
                          style: text.bodySmall?.copyWith(height: 1.5),
                        ),
                      ),
                      if (m.location != null)
                        Seat(
                          big: -1.4,
                          child: NameText(
                            m.location!,
                            maxLines: 1,
                            style: text.bodySmall?.copyWith(height: 1.5),
                          ),
                        ),
                      if (m.organIds.isNotEmpty)
                        Seat(
                          upright: -.8,
                          big: -1.9,
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.buildings,
                                size: 15,
                                color: Palette.text,
                              ),
                              const Padding(
                                padding: EdgeInsetsDirectional.only(end: 5),
                              ),
                              Expanded(
                                child: Text(
                                  [
                                    for (final id in m.organIds)
                                      if (organMap[id] != null)
                                        organMap[id]!.monogram,
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    height: 1.5,
                                    color: Palette.text,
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
            Padding(
              padding: EdgeInsets.only(
                top: isPhoneWidth(context)
                    ? 15 - arabicAir(context, 1.3)
                    : 12.7,
              ),
            ),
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
              Padding(
                padding: EdgeInsets.only(
                  top: isPhoneWidth(context) ? 14.6 : 14,
                  bottom: isPhoneWidth(context) ? 2.4 : 0,
                ),
                child: AnswerBar(meeting: m, me: me),
              ),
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
    // A white ring of 2 round each photo, over the one before.
    const size = 32.0;
    final shown = meeting.invitees.take(6).toList();
    final more = meeting.invitees.length - shown.length;
    return SizedBox(
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            PositionedDirectional(
              start: i * (size - 11) - 2,
              child: _Face(
                size: size,
                invitee: shown[i],
                person: people[shown[i].personId],
              ),
            ),
          // The dots over every photo, never hidden by the next one.
          for (var i = 0; i < shown.length; i++)
            PositionedDirectional(
              start: i * (size - 11) + size - 13,
              bottom: 0,
              child: _AnswerDot(shown[i].response),
            ),
          if (more > 0)
            PositionedDirectional(
              start: shown.length * (size - 11) + 19,
              top: size / 2 - 9,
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

/// The answer of one person, as a dot on their photo.
class _AnswerDot extends StatelessWidget {
  const _AnswerDot(this.response);
  final MeetingResponse response;

  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: 11,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: responseColor(response),
      border: Border.all(color: Palette.surfaceLow, width: 2),
    ),
  );
}

class _Face extends StatelessWidget {
  const _Face({required this.invitee, required this.person, this.size = 32});
  final MeetingInvitee invitee;
  final Person? person;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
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
  );
}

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
                    Icon(responseIcon(r), size: 16, color: responseColor(r)),
                    const Padding(padding: EdgeInsetsDirectional.only(end: 5)),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: isPhoneWidth(context) ? 3 : 0,
                      ),
                      child: Seat(
                        upright: 1.4,
                        big: 1.6,
                        child: Text(
                          '${meeting.count(r)}',
                          style: text.labelLarge?.copyWith(
                            fontSize: isPhoneWidth(context) ? null : 14,
                            color: responseColor(r),
                          ),
                        ),
                      ),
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
          icon: AppIcons.userSwitch,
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
        Divider(height: 1, thickness: 1, color: Palette.line),
        const Padding(padding: EdgeInsets.only(top: 11)),
        Seat(
          phone: 1.4,
          upright: 1.1,
          big: 2.4,
          child: Text(
            l.yourAnswer.toUpperCase(),
            style: text.labelSmall?.copyWith(
              color: Palette.accent,
              fontWeight: FontWeight.w700,
              fontSize: isPhoneWidth(context) ? 13 : 11,
              letterSpacing: isArabic(context) ? 0 : 1.2,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: isRoomyScreen(context) ? 10.7 : 9),
        ),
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
    radius: Radii.chip,
    onTap: onTap,
    semanticLabel: label,
    // The chosen answer in blue, the others grey, as on the web.
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: Space.s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.chip),
        color: on ? Palette.ink : Palette.innerHigh,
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
    title: AppLocalizations.of(context).kindMeeting,
    maxWidth: 560,
    child: _LiveMeeting(initial: initial),
  );
}

/// The pane content beside the split list.
Widget meetingPane(Meeting m) => Padding(
  padding: const EdgeInsets.only(bottom: Space.l),
  child: _LiveMeeting(initial: m),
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
const _line = EdgeInsets.symmetric(horizontal: 17, vertical: 11);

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
    final started = !m.start.isAfter(now);
    final editable = manage && !m.cancelled && m.closedAt == null;
    // Whoever leads the meeting sees them being written, the others once
    // closed.
    final minutes = started && !m.cancelled && (manage || m.closedAt != null);
    final points = [
      for (final p in (m.agenda ?? '').split('\n'))
        if (p.trim().isNotEmpty) p.trim(),
    ];

    Widget answer(MeetingInvitee i) => Pill(
      label: responseName(l, i.response),
      icon: responseIcon(i.response),
      color: responseColor(i.response),
    );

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
                      icon: AppIconsFill.circle,
                      color: _live,
                      filled: true,
                    )
                  : Pill(
                      label: l.meetingClosed,
                      icon: AppIcons.sealCheck,
                      color: Palette.accent,
                    ),
            ),
          Padding(
            padding: EdgeInsets.only(top: inDetailPane(context) ? 14 : 22),
          ),
          DetailTitle(m.title),
          const SizedBox(height: Space.m),
          DetailBox(
            rows: [
              DetailFact(
                label: l.meetingWhen,
                value:
                    '${longDay(context, m.start)}${l.localeName == 'ar' ? '، ' : ', '}'
                    '${hmRange(context, m.start, m.end)}',
              ),
              if (m.location != null)
                DetailFact(label: l.locationLabel, value: isolate(m.location!)),
              if (m.createdBy.isNotEmpty)
                DetailFact(
                  label: l.meetingChair,
                  value: officeName(l, m.createdBy),
                ),
              if ([for (final id in m.organIds) ?organMap[id]] case final asked
                  when asked.isNotEmpty)
                DetailFact(
                  label: l.bodiesLabel,
                  value: [for (final o in asked) ar ? o.nameAr : o.nameFr]
                      .join(' · '),
                ),
            ],
          ),
          if (me != null && !over && !m.cancelled) ...[
            const SizedBox(height: Space.m),
            AnswerBar(meeting: m, me: me),
          ],
          SpeechBox(event: SharedEvent.ofMeeting(m), top: Space.m),
          if (points.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              title: l.agendaSection,
              rows: [
                for (var i = 0; i < points.length; i++)
                  Padding(
                    padding:
                        _line +
                        EdgeInsets.only(
                          bottom: inDetailPane(context) && !isArabic(context)
                              ? 1.5
                              : 0,
                        ),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Palette.innerHigh,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: text.labelMedium?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Palette.muted,
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 11),
                        ),
                        Expanded(
                          child: Text(
                            isolate(points[i]),
                            style: text.bodyMedium?.copyWith(fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Space.m),
          DetailBox(
            title: l.participants,
            count: m.invitees.length,
            indent: 69,
            rows: [
              for (final i in m.invitees)
                Padding(
                  padding: _line,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Bleed(
                            vertical: 4,
                            start: 4,
                            end: 4,
                            child: PersonTap(
                              person: people[i.personId],
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  GoldAvatar(
                                    initials:
                                        people[i.personId]?.initials ??
                                        initialsOf(i.name),
                                    size: 40,
                                    photo: photoProvider(
                                      people[i.personId]?.photoUrl,
                                    ),
                                  ),
                                  PositionedDirectional(
                                    end: -2,
                                    bottom: -2,
                                    child: _AnswerDot(i.response),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                NameText(
                                  i.name,
                                  maxLines: 2,
                                  style: text.titleSmall?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    end: inDetailPane(context) ? 2 : 0,
                                  ),
                                  child: Text(
                                    i.response == MeetingResponse.represented &&
                                            i.delegate != null
                                        ? l.representedBy(i.delegate!)
                                        : (ar ? i.titleAr : i.titleFr),
                                    style: text.bodySmall?.copyWith(
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!inDetailPane(context)) ...[
                            const SizedBox(width: Space.s),
                            answer(i),
                          ],
                        ],
                      ),
                      // Beside the list, the answer goes under the name.
                      if (inDetailPane(context))
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 52,
                            top: 4,
                          ),
                          child: answer(i),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          if (m.guests.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              title: l.outsideGuests,
              count: m.guests.length,
              indent: 69,
              rows: [
                for (final (i, g) in m.guests.indexed)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (i == 0)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(17, 13, 17, 6),
                          child: Text(
                            l.outsideHint,
                            style: text.bodySmall?.copyWith(height: 1.4),
                          ),
                        ),
                      Padding(
                        padding: _line,
                        child: GuestRow(guest: g, organ: organMap[g.organId]),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (!m.cancelled && (started || m.decisions.isNotEmpty)) ...[
            const SizedBox(height: Space.m),
            DetailBox(
              title: l.decisions,
              count: m.decisions.length,
              rows: [
                if (m.decisions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(17, 13, 17, 7),
                    child: Text(
                      l.noDecisions,
                      style: text.bodySmall?.copyWith(height: 1.4),
                    ),
                  ),
                for (final d in m.decisions)
                  _DecisionRow(
                    meeting: m,
                    decision: d,
                    canEdit: manage && m.closedAt == null,
                  ),
              ],
            ),
          ],
          if (editable || minutes) ...[
            const Padding(padding: EdgeInsets.only(top: 22)),
            StackedButtons([
              if (editable && started) ...[
                PillButton(
                  label: l.addDecision,
                  icon: const Icon(AppIcons.plus, size: 18),
                  onPressed: () => showDecisionForm(context, m),
                ),
                PillButton(
                  label: l.closeMinutes,
                  kind: PillKind.outline,
                  icon: const Icon(AppIcons.sealCheck, size: 18),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    service.close(m);
                  },
                ),
              ],
              if (minutes)
                PillButton(
                  label: l.minutesButton,
                  kind: PillKind.outline,
                  icon: const Icon(AppIcons.filePdf, size: 18),
                  onPressed: () => showMinutes(context, m),
                ),
              if (editable && !over)
                PillButton(
                  label: l.edit,
                  kind: started ? PillKind.ghost : PillKind.outline,
                  icon: const Icon(AppIcons.pencilSimple, size: 18),
                  onPressed: () {
                    closeDetail(context);
                    showMeetingEditor(context, existing: m);
                  },
                ),
              if (editable && !over)
                PillButton(
                  label: l.cancelMeeting,
                  kind: PillKind.danger,
                  onPressed: () async {
                    final ok = await showAppAlert<bool>(
                      context: context,
                      title: l.cancelMeeting,
                      message: l.cancelMeetingConfirm(m.title),
                      actions: [
                        AlertAction(l.cancelMeeting, true, destructive: true),
                      ],
                    );
                    if (!(ok ?? false)) return;
                    await service.cancel(m);
                    if (context.mounted) toast(context, l.meetingCancelled);
                  },
                ),
            ]),
          ],
        ],
      ),
    );
  }
}

/// The minutes on A4: read here, then printed or shared.
Future<void> showMinutes(BuildContext context, Meeting m) => showPdfViewer(
  context,
  title: (l) => l.minutesTitle,
  fileName: (l, _) =>
      '${l.minutesFile}-${DateFormat('yyyy-MM-dd').format(m.start)}.pdf',
  make: (ref) async {
    final settings = ref.read(settingsProvider);
    return buildMinutesPdf(
      m,
      organs: await ref.read(organsProvider.future),
      ministryFr: settings.ministry(false),
      ministryAr: settings.ministry(true),
      printedAt: ref.read(clockProvider)(),
    );
  },
);

/// « Ajouter… » as the last line of its box, in blue.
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
    return Padding(
      padding: _line,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 3, end: 11),
            child: Icon(AppIcons.check, size: 18, color: Palette.ok),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isolate(d.text),
                  style: text.bodyMedium?.copyWith(fontSize: 16),
                ),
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
                          ].join(' · '),
                          style: text.bodySmall?.copyWith(color: Palette.muted),
                        ),
                      if (d.instructionId != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.paperPlaneTilt,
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
              icon: Icon(AppIcons.trash, size: 18, color: Palette.muted),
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
      toast(context, l.meetingSaved, icon: AppIcons.paperPlaneTilt);
    }

    return FormDialog(
      title: widget.existing == null ? l.newMeeting : l.editMeeting,
      icon: AppIcons.usersThree,
      maxWidth: 560,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: widget.existing == null ? l.convene : l.save,
          icon: const Icon(AppIcons.paperPlaneTilt, size: 18),
          busy: _busy,
          onPressed: _busy ? null : save,
        ),
      ],
      child: FormStack(
        children: [
          TextField(
            controller: _title,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              label: FieldLabel(l.meetingTitleLabel),
              hintText: l.meetingTitleHint,
              errorText: _tried && titleMissing ? l.errMeetingTitle : null,
            ),
          ),
          // When: one chip opens the date and time picker.
          DateTimeField(
            label: l.meetingWhen,
            value: _start,
            onTap: () async {
              final now = ref.read(clockProvider)();
              final t = await pickDateTime(
                context,
                initial: _start,
                first: now,
              );
              if (t != null) setState(() => _start = t);
            },
          ),
          FormLabel(l.durationLabel),
          Wrap(
            spacing: Space.s,
            runSpacing: chipLines(context),
            children: [
              for (final m in _durations)
                Choice(
                  label: duration(l, Duration(minutes: m)),
                  selected: _minutes == m,
                  onSelected: (_) => setState(() => _minutes = m),
                ),
            ],
          ),
          ProtocolTimeNote(start: _start, minutes: _minutes),
          TextField(
            controller: _location,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(label: FieldLabel(l.locationLabel)),
          ),
          Near(
            child: Wrap(
              spacing: Space.s,
              runSpacing: chipLines(context),
              children: [
                for (final p in places)
                  Choice(
                    label: p,
                    selected: _location.text == p,
                    onSelected: (_) => setState(() => _location.text = p),
                  ),
              ],
            ),
          ),
          UrgencyChoice(
            urgent: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
          FormLabel(
            l.participants,
            group: true,
            count: _to.isEmpty ? null : _to.length,
          ),
          PeoplePick(
            people: people,
            selected: _to,
            onToggle: (p) => setState(
              () => _to.contains(p.id) ? _to.remove(p.id) : _to.add(p.id),
            ),
          ),
          if (_tried && nobody) ...[
            Text(
              l.errMeetingInvitees,
              style: text.bodySmall?.copyWith(color: Palette.alert),
            ),
          ],
          if (organs.isNotEmpty) ...[
            FormLabel(l.bodiesLabel, group: true),
            OrgansPick(
              organs: organs,
              selected: _organIds,
              onToggle: _toggleOrgan,
            ),
          ],
          FormLabel(l.outsideGuests, group: true),
          Text(
            l.outsideHint,
            style: text.bodyMedium?.copyWith(
              fontSize: 14,
              color: Palette.muted,
            ),
          ),
          Near(
            child: DetailBox(
              indent: 69,
              rows: [
                for (final g in _guests)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(17, 8, 4, 8),
                    child: GuestRow(
                      guest: g,
                      organ: organMap[g.organId],
                      onRemove: () => setState(() => _guests.remove(g)),
                    ),
                  ),
              ],
            ),
          ),
          Near(
            child: FieldGroup(
              children: [
                TextField(
                  controller: _guestName,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(label: FieldLabel(l.contactName)),
                ),
                TextField(
                  controller: _guestTitle,
                  onSubmitted: (_) => _addGuest(),
                  decoration: InputDecoration(
                    label: FieldLabel(l.contactTitle),
                  ),
                ),
              ],
            ),
          ),
          Near(
            child: ListenableBuilder(
              listenable: _guestName,
              builder: (context, _) => _guestName.text.trim().isEmpty
                  ? const SizedBox.shrink()
                  : PillButton(
                      label: l.addGuest,
                      kind: PillKind.outline,
                      height: 48,
                      expand: true,
                      icon: const Icon(AppIcons.plus, size: 18),
                      onPressed: _addGuest,
                    ),
            ),
          ),
          if (ref.watch(moduleOnProvider(AppModule.speeches))) ...[
            SpeechWantedSwitch(
              value: _speech,
              onChanged: (v) => setState(() => _speech = v),
            ),
          ],
          TextField(
            controller: _agenda,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              alignLabelWithHint: true,
              label: FieldLabel(l.meetingAgendaLabel, area: true),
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
      icon: AppIcons.gavel,
      maxWidth: 460,
      actions: [
        PillButton(
          label: l.cancel,
          kind: PillKind.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PillButton(
          label: l.save,
          icon: const Icon(AppIcons.check, size: 18),
          busy: _busy,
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
      child: FormStack(
        children: [
          TextField(
            controller: _text,
            minLines: 3,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              alignLabelWithHint: true,
              label: FieldLabel(l.decisionText, area: true),
              errorText: _tried && empty ? l.errDecisionText : null,
            ),
          ),
          AppSelect<String?>(
            label: l.decisionOwner,
            initialValue: _personId,
            options: [
              SelectOption(value: null, label: l.nobodyOption),
              for (final p in people)
                SelectOption(
                  value: p.id,
                  label: p.fullName,
                  subtitle: ar ? p.titleAr : p.titleFr,
                  leading: GoldAvatar(
                    initials: p.initials,
                    size: 40,
                    photo: photoProvider(p.photoUrl),
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _personId = v),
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
          if (person != null &&
              ref.watch(moduleOnProvider(AppModule.instructions)))
            SwitchBox(
              value: _asInstruction,
              onChanged: (v) => setState(() => _asInstruction = v),
              title: l.sendAsInstruction,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: EdgeInsets.only(top: isPhoneWidth(context) ? 13 : 20)),
        HeadingLine(
          SectionHeading(
            label: l.myMeetings,
            count: mine.length,
            tone: BoxTone.people,
            icon: AppIconsFill.usersFour,
          ),
        ),
        if (mine.isEmpty)
          EmptyState(icon: AppIcons.usersFour, message: l.noMeetings),
        ShowMore<Meeting>(
          items: mine,
          pageSize: 4,
          box: true,
          builder: (context, m, _) => MeetingCard(meeting: m, mine: true),
        ),
      ],
    );
  }
}

/// Meeting places offered until the super-admin sets the ministry's own.
List<String> defaultRooms(bool ar) => [
  ar ? 'مكتب الوزير' : 'Bureau du Ministre',
  ar ? 'قاعة اجتماعات الديوان' : 'Salle de réunion du cabinet',
];
