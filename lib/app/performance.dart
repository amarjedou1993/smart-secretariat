import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'folders.dart';
import 'meetings.dart';
import 'providers.dart';
import 'reception.dart';
import 'staff.dart';

/// How far back the dashboard looks.
enum PerfPeriod {
  week(7),
  month(30),
  quarter(90);

  const PerfPeriod(this.days);
  final int days;
}

/// One directorate's line in the table.
class DirectorateLine {
  const DirectorateLine({
    required this.directorate,
    required this.given,
    required this.done,
    required this.onTime,
    required this.lateNow,
    required this.folders,
    this.averageDelay,
  });
  final Directorate directorate;

  /// Instructions sent in the period to people of this directorate.
  final int given;

  /// Finished in the period, and of those, by their due date.
  final int done;
  final int onTime;

  /// Open and past their due date today.
  final int lateNow;

  /// Parapheurs it sent in the period.
  final int folders;

  /// For the late ones: how late, on average.
  final Duration? averageDelay;

  int? get onTimeRate => done == 0 ? null : (onTime * 100 / done).round();
}

/// The waiting room on one day.
class WaitDay {
  const WaitDay(this.day, this.visitors, this.averageWait);
  final DateTime day;
  final int visitors;
  final Duration? averageWait;
}

/// The office's figures over one period. Built from plain lists, so it can
/// be tested without screens; the previous period is built the same way to
/// show the trend.
class PerfStats {
  const PerfStats({
    required this.from,
    required this.to,
    required this.instructionsGiven,
    required this.instructionsDone,
    required this.instructionsOnTime,
    required this.lateNow,
    required this.visitors,
    required this.averageWait,
    required this.longWaits,
    required this.summons,
    required this.averageSummonAnswer,
    required this.requests,
    required this.requestsAnswered,
    required this.averageRequestAnswer,
    required this.foldersReceived,
    required this.foldersDecided,
    required this.averageSignTime,
    required this.decisions,
    required this.decisionsDone,
    required this.days,
    required this.directorates,
  });

  final DateTime from;
  final DateTime to;

  final int instructionsGiven;
  final int instructionsDone;
  final int instructionsOnTime;
  final int lateNow;

  /// Visitors received, their average wait, and how many waited 30 min+.
  final int visitors;
  final Duration? averageWait;
  final int longWaits;

  final int summons;
  final Duration? averageSummonAnswer;

  /// Audience and meeting requests received, answered, and how fast.
  final int requests;
  final int requestsAnswered;
  final Duration? averageRequestAnswer;

  final int foldersReceived;
  final int foldersDecided;

  /// From arrival on the desk to the decision.
  final Duration? averageSignTime;

  /// Meeting decisions taken, and those whose instruction is finished.
  final int decisions;
  final int decisionsDone;

  /// One entry per working day (Monday to Friday) of the period.
  final List<WaitDay> days;

  /// Busiest first.
  final List<DirectorateLine> directorates;

  int? get onTimeRate => instructionsDone == 0
      ? null
      : (instructionsOnTime * 100 / instructionsDone).round();
  int? get requestsRate =>
      requests == 0 ? null : (requestsAnswered * 100 / requests).round();
  int? get decisionsRate =>
      decisions == 0 ? null : (decisionsDone * 100 / decisions).round();
}

bool _within(DateTime t, DateTime from, DateTime to) =>
    !t.isBefore(from) && t.isBefore(to);

Duration? _average(Iterable<Duration> all) {
  final list = all.toList();
  if (list.isEmpty) return null;
  final total = list.fold<int>(0, (s, d) => s + d.inSeconds);
  return Duration(seconds: total ~/ list.length);
}

bool _finished(Instruction i) =>
    i.status == InstructionStatus.done ||
    i.status == InstructionStatus.validated;

DateTime _finishedAt(Instruction i) => i.updatedAt ?? i.createdAt;

/// The figures of [from, to). [now] decides what counts as late today.
PerfStats buildPerfStats({
  required DateTime from,
  required DateTime to,
  required DateTime now,
  required List<Visit> visits,
  required List<Summon> summons,
  required List<Instruction> instructions,
  required List<AudienceRequest> audiences,
  required List<SignFolder> folders,
  required List<Meeting> meetings,
  required List<Person> people,
  required List<Directorate> directorates,
}) {
  final received = [
    for (final v in visits)
      if (_within(v.arrivedAt, from, to) && v.admittedAt != null) v,
  ];
  final waits = [
    for (final v in received) v.admittedAt!.difference(v.arrivedAt),
  ];
  final periodSummons = [
    for (final s in summons)
      if (_within(s.createdAt, from, to)) s,
  ];
  final given = [
    for (final i in instructions)
      if (_within(i.createdAt, from, to)) i,
  ];
  final finished = [
    for (final i in instructions)
      if (_finished(i) && _within(_finishedAt(i), from, to)) i,
  ];
  bool onTime(Instruction i) =>
      i.dueAt == null || !_finishedAt(i).isAfter(i.dueAt!);
  bool lateToday(Instruction i) =>
      i.isOpen && i.dueAt != null && i.dueAt!.isBefore(now);
  final requests = [
    for (final r in audiences)
      if (_within(r.createdAt, from, to) &&
          r.status != AudienceStatus.cancelled)
        r,
  ];
  final answered = [
    for (final r in requests)
      if (r.status != AudienceStatus.pending) r,
  ];
  final decided = [
    for (final f in folders)
      if (f.decidedAt != null && _within(f.decidedAt!, from, to)) f,
  ];
  final byId = {for (final i in instructions) i.id: i};
  final decisions = [
    for (final m in meetings)
      if (!m.cancelled && _within(m.start, from, to)) ...m.decisions,
  ];

  // Working days, oldest first.
  final days = <WaitDay>[];
  for (
    var d = DateTime(from.year, from.month, from.day);
    d.isBefore(to);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    if (d.weekday > DateTime.friday) continue;
    final next = DateTime(d.year, d.month, d.day + 1);
    final those = [
      for (final v in received)
        if (_within(v.arrivedAt, d, next)) v,
    ];
    days.add(
      WaitDay(
        d,
        those.length,
        _average([
          for (final v in those) v.admittedAt!.difference(v.arrivedAt),
        ]),
      ),
    );
  }

  final dirOf = {for (final p in people) p.id: p.directorateId};
  final lines = <DirectorateLine>[];
  for (final d in directorates) {
    bool mine(Instruction i) => dirOf[i.toPersonId] == d.id;
    final dGiven = given.where(mine).length;
    final dDone = finished.where(mine).toList();
    final late = [
      for (final i in dDone)
        if (!onTime(i)) _finishedAt(i).difference(i.dueAt!),
    ];
    final line = DirectorateLine(
      directorate: d,
      given: dGiven,
      done: dDone.length,
      onTime: dDone.where(onTime).length,
      lateNow: instructions.where((i) => mine(i) && lateToday(i)).length,
      folders: folders
          .where(
            (f) =>
                f.fromDirectorateId == d.id && _within(f.receivedAt, from, to),
          )
          .length,
      averageDelay: _average(late),
    );
    if (line.given + line.done + line.lateNow + line.folders > 0) {
      lines.add(line);
    }
  }
  lines.sort((a, b) => (b.given + b.folders).compareTo(a.given + a.folders));

  return PerfStats(
    from: from,
    to: to,
    instructionsGiven: given.length,
    instructionsDone: finished.length,
    instructionsOnTime: finished.where(onTime).length,
    lateNow: instructions.where(lateToday).length,
    visitors: received.length,
    averageWait: _average(waits),
    longWaits: waits.where((w) => w.inMinutes >= 30).length,
    summons: periodSummons.length,
    averageSummonAnswer: _average([
      for (final s in periodSummons)
        if (s.respondedAt != null) s.respondedAt!.difference(s.createdAt),
    ]),
    requests: requests.length,
    requestsAnswered: answered.length,
    averageRequestAnswer: _average([
      for (final r in answered)
        if (r.decidedAt != null) r.decidedAt!.difference(r.createdAt),
    ]),
    foldersReceived: folders
        .where((f) => _within(f.receivedAt, from, to))
        .length,
    foldersDecided: decided.length,
    averageSignTime: _average([
      for (final f in decided) f.decidedAt!.difference(f.receivedAt),
    ]),
    decisions: decisions.length,
    decisionsDone: decisions
        .where(
          (x) =>
              x.instructionId != null &&
              byId[x.instructionId] != null &&
              _finished(byId[x.instructionId]!),
        )
        .length,
    days: days,
    directorates: lines,
  );
}

/// The period shown and the one before it, for the trend.
class PerfReport {
  const PerfReport(this.current, this.previous);
  final PerfStats current;
  final PerfStats previous;
}

final perfPeriodProvider = NotifierProvider<PerfPeriodController, PerfPeriod>(
  PerfPeriodController.new,
);

class PerfPeriodController extends Notifier<PerfPeriod> {
  @override
  PerfPeriod build() => PerfPeriod.month;

  void set(PerfPeriod p) => state = p;
}

/// Reads the two periods once (visits and summons by date range) and
/// builds the figures for this office. Rebuilt when the period, the office
/// or the live lists change.
final perfReportProvider = FutureProvider<PerfReport>((ref) async {
  final period = ref.watch(perfPeriodProvider);
  final host = ref.watch(hostIdProvider);
  final now = ref.read(clockProvider)();
  final instructions =
      ref.watch(instructionsProvider).value ?? const <Instruction>[];
  final audiences =
      ref.watch(audiencesProvider).value ?? const <AudienceRequest>[];
  final rawFolders = ref.watch(foldersProvider).value ?? const <SignFolder>[];
  final meetings = ref.watch(meetingsProvider).value ?? const <Meeting>[];
  final people = ref.watch(staffPeopleProvider).value ?? const <Person>[];
  final directorates =
      ref.watch(folderDirectoratesProvider).value ?? const <Directorate>[];
  // Ends tonight at midnight, so today counts.
  final to = DateTime(now.year, now.month, now.day + 1);
  final from = to.subtract(Duration(days: period.days));
  final before = from.subtract(Duration(days: period.days));
  final visits = await ref
      .read(visitRepositoryProvider)
      .fetchRange(host, before, to);
  final summons = [
    for (final s
        in await ref.read(summonRepositoryProvider).fetchRange(before, to))
      if (s.hostId == host) s,
  ];
  // Seen from the SG's office, a folder sent on to the minister was
  // handled by the SG when he approved it.
  final folders = [
    for (final f in rawFolders)
      f.hostId == host
          ? f
          : f.copyWith(status: FolderStatus.signed, decidedAt: f.visaAt),
  ];
  PerfStats build(DateTime a, DateTime b) => buildPerfStats(
    from: a,
    to: b,
    now: now,
    visits: visits,
    summons: summons,
    instructions: instructions,
    audiences: audiences,
    folders: folders,
    meetings: meetings,
    people: people,
    directorates: directorates,
  );
  return PerfReport(build(from, to), build(before, from));
});
