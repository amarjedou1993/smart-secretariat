import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../data/models.dart';
import 'folders.dart';
import 'meetings.dart';
import 'providers.dart';
import 'reception.dart';
import 'staff.dart';

/// The figures of the cabinet's weekly report, from Monday to the day it is
/// made. Built from plain lists so that it can be tested without screens.
class WeeklyStats {
  const WeeklyStats({
    required this.from,
    required this.to,
    required this.appointmentsHeld,
    required this.vipVisits,
    required this.visitors,
    required this.averageWait,
    required this.meetingsHeld,
    required this.decisions,
    required this.instructionsGiven,
    required this.instructionsDone,
    required this.instructionsOnTime,
    required this.late,
    required this.requestsReceived,
    required this.requestsAnswered,
    required this.summonsSent,
    required this.averageSummonAnswer,
    required this.meetings,
    required this.upcoming,
    this.foldersReceived = 0,
    this.foldersSigned = 0,
    this.averageSignTime,
    this.oldFolders = const [],
  });

  /// Monday 00:00 of the week.
  final DateTime from;

  /// When the report was made.
  final DateTime to;

  final int appointmentsHeld;
  final int vipVisits;

  /// Visitors who came in, with or without an appointment.
  final int visitors;

  /// Average time between arrival and being received.
  final Duration? averageWait;
  final int meetingsHeld;
  final int decisions;
  final int instructionsGiven;

  /// Instructions reported done or validated this week.
  final int instructionsDone;

  /// Of those, the ones finished by their due date (or with none).
  final int instructionsOnTime;

  /// Open instructions past their due date, oldest first.
  final List<Instruction> late;
  final int requestsReceived;
  final int requestsAnswered;
  final int summonsSent;
  final Duration? averageSummonAnswer;

  /// This week's meetings, by date.
  final List<Meeting> meetings;

  /// The next seven days of the agenda, by date.
  final List<Appointment> upcoming;

  /// Paper folders logged this week, and those signed this week.
  final int foldersReceived;
  final int foldersSigned;

  /// From arrival to the minister's decision, for this week's decisions.
  final Duration? averageSignTime;

  /// Folders still waiting after more than three days, oldest first.
  final List<SignFolder> oldFolders;

  /// Share of finished instructions done on time, 0 to 100.
  int? get onTimeRate => instructionsDone == 0
      ? null
      : (instructionsOnTime * 100 / instructionsDone).round();
}

/// Monday 00:00 of the week holding [d].
DateTime weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

bool _within(DateTime t, DateTime from, DateTime to) =>
    !t.isBefore(from) && !t.isAfter(to);

Duration? _average(Iterable<Duration> all) {
  final list = all.toList();
  if (list.isEmpty) return null;
  final total = list.fold<int>(0, (s, d) => s + d.inSeconds);
  return Duration(seconds: total ~/ list.length);
}

WeeklyStats buildWeeklyStats({
  required DateTime now,
  required List<Appointment> agenda,
  required List<Appointment> upcoming,
  required Map<String, VisitorCategory> categories,
  required List<Visit> visits,
  required List<Meeting> meetings,
  required List<Instruction> instructions,
  required List<AudienceRequest> audiences,
  required List<Summon> summons,
  List<SignFolder> folders = const [],
}) {
  final from = weekStart(now);
  final decided = [
    for (final f in folders)
      if (f.decidedAt != null && _within(f.decidedAt!, from, now)) f,
  ];
  final held = [
    for (final a in agenda)
      if (a.status != AppointmentStatus.cancelled &&
          _within(a.start, from, now))
        a,
  ];
  final received = [
    for (final v in visits)
      if (_within(v.arrivedAt, from, now) &&
          (v.status == VisitStatus.withHost || v.status == VisitStatus.done))
        v,
  ];
  final weekMeetings = [
    for (final m in meetings)
      if (!m.cancelled && _within(m.start, from, now)) m,
  ]..sort((a, b) => a.start.compareTo(b.start));
  final finished = [
    for (final i in instructions)
      if ((i.status == InstructionStatus.done ||
              i.status == InstructionStatus.validated) &&
          _within(i.updatedAt ?? i.createdAt, from, now))
        i,
  ];
  final weekRequests = [
    for (final r in audiences)
      if (_within(r.createdAt, from, now)) r,
  ];
  final weekSummons = [
    for (final s in summons)
      if (_within(s.createdAt, from, now)) s,
  ];
  return WeeklyStats(
    from: from,
    to: now,
    appointmentsHeld: held.length,
    vipVisits: held
        .where((a) => categories[a.categoryId]?.alert == AlertStyle.special)
        .length,
    visitors: received.length,
    averageWait: _average([
      for (final v in received)
        if (v.admittedAt != null) v.admittedAt!.difference(v.arrivedAt),
    ]),
    meetingsHeld: weekMeetings.where((m) => !m.start.isAfter(now)).length,
    decisions: weekMeetings.fold(0, (s, m) => s + m.decisions.length),
    instructionsGiven: instructions
        .where((i) => _within(i.createdAt, from, now))
        .length,
    instructionsDone: finished.length,
    instructionsOnTime: finished
        .where(
          (i) =>
              i.dueAt == null ||
              !(i.updatedAt ?? i.createdAt).isAfter(i.dueAt!),
        )
        .length,
    late: [
      for (final i in instructions)
        if (i.isOpen && i.dueAt != null && i.dueAt!.isBefore(now)) i,
    ]..sort((a, b) => a.dueAt!.compareTo(b.dueAt!)),
    requestsReceived: weekRequests.length,
    requestsAnswered: weekRequests
        .where(
          (r) =>
              r.status != AudienceStatus.pending &&
              r.status != AudienceStatus.cancelled,
        )
        .length,
    summonsSent: weekSummons.length,
    averageSummonAnswer: _average([
      for (final s in weekSummons)
        if (s.respondedAt != null) s.respondedAt!.difference(s.createdAt),
    ]),
    meetings: weekMeetings,
    upcoming: [
      for (final a in upcoming)
        if (a.status != AppointmentStatus.cancelled) a,
    ]..sort((a, b) => a.start.compareTo(b.start)),
    foldersReceived: folders
        .where((f) => _within(f.receivedAt, from, now))
        .length,
    foldersSigned: decided
        .where((f) => f.status != FolderStatus.returned)
        .length,
    averageSignTime: _average([
      for (final f in decided) f.decidedAt!.difference(f.receivedAt),
    ]),
    oldFolders: [
      for (final f in folders)
        if (f.isWaiting && now.difference(f.receivedAt).inDays >= 3) f,
    ]..sort((a, b) => a.receivedAt.compareTo(b.receivedAt)),
  );
}

/// Gathers the week from the repositories (the day-by-day ones are read
/// once per day) and builds the figures.
Future<WeeklyStats> gatherWeeklyStats(
  T Function<T>(ProviderListenable<T>) read,
) async {
  // Everything synchronous is read before the first wait.
  final now = read(clockProvider)();
  final categories = read(visitorCategoryMapProvider);
  final meetings = read(meetingsProvider).value ?? const <Meeting>[];
  final instructions =
      read(instructionsProvider).value ?? const <Instruction>[];
  final audiences = read(audiencesProvider).value ?? const <AudienceRequest>[];
  final folders = read(foldersProvider).value ?? const <SignFolder>[];
  final from = weekStart(now);
  final today = DateTime(now.year, now.month, now.day);
  final days = [
    for (var d = from; !d.isAfter(today); d = d.add(const Duration(days: 1))) d,
  ];
  final host = read(hostIdProvider);
  final agendaRepo = read(agendaRepositoryProvider);
  final visitRepo = read(visitRepositoryProvider);
  final summonRepo = read(summonRepositoryProvider);
  final tomorrow = today.add(const Duration(days: 1));
  final results = await Future.wait([
    agendaRepo.watchRange(host, from, tomorrow).first,
    agendaRepo
        .watchRange(host, tomorrow, tomorrow.add(const Duration(days: 7)))
        .first,
    for (final d in days) visitRepo.watchDay(host, d).first,
    for (final d in days) summonRepo.watchDay(d).first,
  ]);
  final n = days.length;
  return buildWeeklyStats(
    now: now,
    agenda: results[0] as List<Appointment>,
    upcoming: results[1] as List<Appointment>,
    categories: categories,
    visits: [for (final l in results.sublist(2, 2 + n)) ...l as List<Visit>],
    summons: [
      for (final l in results.sublist(2 + n, 2 + 2 * n))
        for (final s in l as List<Summon>)
          if (s.hostId == host) s,
    ],
    meetings: meetings,
    instructions: instructions,
    audiences: audiences,
    // Seen from the SG's office, a folder sent on to the minister counts as
    // handled by the SG when he approved it.
    folders: [
      for (final f in folders)
        f.hostId == host
            ? f
            : f.copyWith(status: FolderStatus.signed, decidedAt: f.visaAt),
    ],
  );
}
