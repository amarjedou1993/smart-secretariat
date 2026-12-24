import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/folders.dart';
import '../../app/meetings.dart';
import '../../app/reception.dart';
import '../../app/spoken.dart';
import '../../app/staff.dart';
import '../../core/office_text.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show latinDigits;
import '../../core/widgets/ui.dart';
import '../../core/widgets/urgency.dart' show eventKindIcon;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';
import '../folders/folders_screen.dart' show waitedFor;
import '../reception/reception_ui.dart';
import 'face.dart';
import 'orders.dart';

typedef AnswerRow = ({
  Widget picture,
  String title,
  String detail,
  String mark,
  bool late,
});

/// The answer to a question, read in the panel itself.
class Answer {
  const Answer(this.title, this.rows, this.path, {this.sub});
  final String title;
  final String? sub;
  final List<AnswerRow> rows;

  /// Where the whole of it is.
  final String path;

  /// Shown without scrolling; the rest is one tap away.
  static const shown = 4;
}

Answer answerTo(BuildContext context, WidgetRef ref, ListOrder o) {
  final l = AppLocalizations.of(context);
  final ar = isArabic(context);
  final now = ref.watch(minuteProvider);
  final categories = ref.watch(visitorCategoryMapProvider);

  /// « ven. 17:00 » this week, else « 9 janv. ».
  String due(DateTime t) {
    final locale = Localizations.localeOf(context).languageCode;
    return t.difference(now).abs() < const Duration(days: 6)
        ? '${DateFormat.E(locale).format(t)} ${hm(context, t)}'
        : latinDigits(DateFormat.MMMd(locale).format(t));
  }

  switch (o.list) {
    case SpokenList.waiting:
      final waiting = ref.watch(waitingVisitsProvider);
      return Answer(l.spokenWaiting(waiting.length), [
        for (final v in waiting)
          (
            picture: visitorPicture(v.photo, categories[v.categoryId], 40),
            title: v.visitorName,
            detail: (v.organisation ?? '').isEmpty
                ? v.purpose ?? ''
                : v.organisation!,
            mark: waitedFor(l, now.difference(v.arrivedAt)),
            late: v.urgent,
          ),
      ], '/visitors');
    case SpokenList.sign:
      final folders = ref.watch(waitingFoldersProvider);
      return Answer(l.spokenSign(folders.length), [
        for (final f in folders)
          (
            picture: IconBadge(
              AppIcons.signature,
              color: switch (f.priority) {
                FolderPriority.normal => BoxTone.folders.ink,
                FolderPriority.urgent => Palette.accent,
                FolderPriority.veryUrgent => Palette.urgent,
              },
              size: 40,
            ),
            title: f.subject,
            detail: f.fromName(ar),
            mark: f.dueAt == null ? '' : due(f.dueAt!),
            late: f.dueAt?.isBefore(now) ?? false,
          ),
      ], '/folders');
    case SpokenList.instructions:
      final people = {
        for (final p in ref.watch(staffPeopleProvider).value ?? const [])
          p.id: p,
      };
      final open =
          [
            for (final i in ref.watch(instructionsProvider).value ?? const [])
              if (i.isOpen) i,
          ]..sort((a, b) {
            final far = DateTime(9999);
            return (a.dueAt ?? far).compareTo(b.dueAt ?? far);
          });
      return Answer(l.spokenTasks(open.length), [
        for (final i in open)
          (
            picture: switch (people[i.toPersonId]) {
              final Person p => portraitOf(p, null, 40),
              _ => IconBadge(
                AppIcons.clipboardText,
                color: BoxTone.instructions.ink,
                size: 40,
              ),
            },
            title: instructionName(l, i),
            detail: i.toName,
            mark: i.isLate(now)
                ? l.late
                : i.dueAt == null
                ? ''
                : due(i.dueAt!),
            late: i.isLate(now),
          ),
      ], '/instructions');
    case SpokenList.next || SpokenList.day:
      final today = DateUtils.dateOnly(now);
      final next = o.list == SpokenList.next;
      final day = o.day ?? today;
      bool wanted(DateTime start) =>
          next ? !start.isBefore(today) : DateUtils.isSameDay(start, day);
      final events = [
        for (final a in ref.watch(spokenAgendaProvider).value ?? const [])
          if (a.status != AppointmentStatus.cancelled && wanted(a.start))
            (
              start: a.start as DateTime,
              minutes: a.minutes as int,
              picture: a.kind.isVisit as bool
                  ? visitorPicture(null, categories[a.categoryId], 40)
                  : IconBadge(
                      eventKindIcon(a.kind),
                      color: Palette.info,
                      size: 40,
                    ),
              title: a.visitorName as String,
              detail:
                  [a.organisation, a.subject, a.location]
                      .whereType<String>()
                      .where((x) => x.isNotEmpty)
                      .firstOrNull ??
                  '',
            ),
        for (final m in ref.watch(visibleMeetingsProvider))
          if (!m.cancelled && wanted(m.start))
            (
              start: m.start,
              minutes: m.minutes,
              picture: IconBadge(
                AppIcons.usersFour,
                color: Palette.info,
                size: 40,
              ),
              title: m.title,
              detail: (m.location ?? '').isEmpty ? l.homeMeeting : m.location!,
            ),
      ]..sort((a, b) => a.start.compareTo(b.start));
      if (next) {
        final first = events.where((e) => e.start.isAfter(now)).firstOrNull;
        final soon = first != null && DateUtils.isSameDay(first.start, now);
        return Answer(
          first == null ? l.spokenNextNone : l.spokenNext,
          [
            if (first != null)
              (
                picture: first.picture,
                title: first.title,
                detail: first.detail,
                mark: soon
                    ? hm(context, first.start)
                    : dayAndTime(context, first.start),
                late: false,
              ),
          ],
          '/agenda',
          sub: soon
              ? l.spokenLeft(duration(l, first.start.difference(now)))
              : null,
        );
      }
      // What is over today is no longer news.
      final left = [
        for (final e in events)
          if (e.start.add(Duration(minutes: e.minutes)).isAfter(now)) e,
      ];
      return Answer(
        longDay(context, day),
        [
          for (final e in left)
            (
              picture: e.picture,
              title: e.title,
              detail: e.detail,
              mark: hm(context, e.start),
              late: false,
            ),
        ],
        '/agenda?d=${DateFormat('yyyy-MM-dd', 'en').format(day)}',
        sub: left.isEmpty ? l.spokenDayNone : null,
      );
  }
}
