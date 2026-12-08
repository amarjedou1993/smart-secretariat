import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/app/performance.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/demo_history.dart';
import 'package:smart_secretariat/data/models.dart';

final _now = DateTime(2026, 12, 8, 11);

PerfStats _stats({
  List<Visit> visits = const [],
  List<Summon> summons = const [],
  List<Instruction> instructions = const [],
  List<AudienceRequest> audiences = const [],
  List<SignFolder> folders = const [],
  List<Meeting> meetings = const [],
}) => buildPerfStats(
  from: DateTime(2026, 12, 1),
  to: DateTime(2026, 12, 9),
  now: _now,
  visits: visits,
  summons: summons,
  instructions: instructions,
  audiences: audiences,
  folders: folders,
  meetings: meetings,
  people: DemoData.people,
  directorates: DemoData.directorates,
);

Instruction _ins(
  String id,
  String to, {
  required DateTime created,
  DateTime? due,
  DateTime? finished,
}) => Instruction(
  id: id,
  groupId: id,
  title: id,
  toPersonId: to,
  toName: to,
  fromName: 'Ministre',
  dueAt: due,
  createdAt: created,
  status: finished == null
      ? InstructionStatus.inProgress
      : InstructionStatus.validated,
  updatedAt: finished,
);

void main() {
  test('instructions on time, late today, by directorate', () {
    final d2 = DateTime(2026, 12, 2);
    final s = _stats(
      instructions: [
        // Heritage: on time. Arts: one late by a day, one open and late.
        _ins(
          'a',
          'p-sb',
          created: d2,
          due: DateTime(2026, 12, 5),
          finished: DateTime(2026, 12, 4),
        ),
        _ins(
          'b',
          'p-ma',
          created: d2,
          due: DateTime(2026, 12, 3),
          finished: DateTime(2026, 12, 4),
        ),
        _ins('c', 'p-ma', created: d2, due: DateTime(2026, 12, 6)),
      ],
    );
    expect(s.instructionsGiven, 3);
    expect(s.instructionsDone, 2);
    expect(s.onTimeRate, 50);
    expect(s.lateNow, 1);
    final arts = s.directorates.firstWhere((l) => l.directorate.id == 'arts');
    expect(arts.given, 2);
    expect(arts.onTimeRate, 0);
    expect(arts.lateNow, 1);
    expect(arts.averageDelay, const Duration(days: 1));
    final heritage = s.directorates.firstWhere(
      (l) => l.directorate.id == 'heritage',
    );
    expect(heritage.onTimeRate, 100);
    expect(s.directorates.first.directorate.id, 'arts'); // busiest first
  });

  test('waiting room, summons, requests, folders, decisions', () {
    final t = DateTime(2026, 12, 3, 10);
    Visit v(int wait) => Visit(
      id: 'v$wait',
      hostId: 'minister',
      visitorName: 'X',
      categoryId: 'citizen',
      arrivedAt: t,
      admittedAt: t.add(Duration(minutes: wait)),
      status: VisitStatus.done,
      rank: 1,
    );
    final s = _stats(
      visits: [v(10), v(40), v(70)],
      summons: [
        Summon(
          id: 's',
          toPersonId: 'p-sb',
          toName: 'x',
          fromName: 'y',
          urgency: SummonUrgency.normal,
          createdAt: t,
          respondedAt: t.add(const Duration(minutes: 4)),
        ),
      ],
      folders: [
        SignFolder(
          id: 'f',
          subject: 's',
          fromDirectorateId: 'books',
          fromNameFr: 'b',
          fromNameAr: 'b',
          receivedAt: t,
          receivedBy: 'x',
          status: FolderStatus.signed,
          decidedAt: t.add(const Duration(hours: 6)),
        ),
      ],
    );
    expect(s.visitors, 3);
    expect(s.averageWait, const Duration(minutes: 40));
    expect(s.longWaits, 2);
    expect(s.averageSummonAnswer, const Duration(minutes: 4));
    expect(s.averageSignTime, const Duration(hours: 6));
    // Mon 1 to Tue 8: six working days, Wednesday holds the three visits.
    expect(s.days.length, 6);
    expect(s.days.firstWhere((d) => d.day.day == 3).visitors, 3);
  });

  test('the demo history tells a story: waits get shorter', () {
    final h = DemoHistory.build(_now);
    expect(h.visits.length, greaterThan(150));
    expect(h.visits.every((v) => v.arrivedAt.isBefore(_now)), isTrue);
    expect(h.instructions.every((i) => !i.isOpen), isTrue);
    PerfStats month(DateTime a, DateTime b) => buildPerfStats(
      from: a,
      to: b,
      now: _now,
      visits: h.visits,
      summons: h.summons,
      instructions: h.instructions,
      audiences: h.audiences,
      folders: h.folders,
      meetings: const [],
      people: DemoData.people,
      directorates: DemoData.directorates,
    );
    final recent = month(DateTime(2026, 11, 8), DateTime(2026, 12, 8));
    final older = month(DateTime(2026, 10, 9), DateTime(2026, 11, 8));
    expect(recent.averageWait!, lessThan(older.averageWait!));
    expect(recent.onTimeRate, isNotNull);
  });
}
