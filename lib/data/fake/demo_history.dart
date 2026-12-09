import 'dart:math' as math;

import '../models.dart';
import 'demo_data.dart';

/// Two months of fictional past activity (weekdays only, never today), so
/// the performance dashboard has figures to show in the demo. Seeded: the
/// same history every time. The waiting room improves over the weeks and
/// the arts directorate is slower than the others, so the dashboard has
/// something to say.
class DemoHistory {
  const DemoHistory._({
    required this.visits,
    required this.summons,
    required this.instructions,
    required this.folders,
    required this.audiences,
  });

  final List<Visit> visits;
  final List<Summon> summons;
  final List<Instruction> instructions;
  final List<SignFolder> folders;
  final List<AudienceRequest> audiences;

  static const days = 60;

  /// Off in widget tests, whose counts rely on the plain demo data.
  static bool enabled = true;

  static const empty = DemoHistory._(
    visits: [],
    summons: [],
    instructions: [],
    folders: [],
    audiences: [],
  );

  /// The history when [enabled], else nothing.
  static DemoHistory of(DateTime now) => enabled ? build(now) : empty;

  /// Ids all start with this, so a seeded history is easy to recognise.
  static const prefix = 'hist-';

  static const _visitors = [
    ('Mohamed Vall Ould Cheikh', 'official', 'Wilaya du Trarza'),
    ('Aminetou Mint Brahim', 'citizen', null),
    ('Sidi Ould Ahmed', 'artist', 'Troupe Tidinit'),
    ('Mariem Mint Salem', 'press', 'Agence nationale de presse'),
    ('Cheikh Ould Bouh', 'citizen', null),
    ('S.E. l\'Ambassadeur', 'diplomat', 'Corps diplomatique'),
    ('Vatimetou Mint Abdel', 'official', 'Musée national'),
    ('El Hacen Ould Mohamed', 'artist', 'Collectif Teyaret'),
  ];

  static const _subjects = [
    'Rapport trimestriel d\'activité',
    'Convention de partenariat culturel',
    'Programme du festival régional',
    'Demande de subvention d\'une association',
    'Note sur la restauration des manuscrits',
    'Ordre de mission',
    'Budget de la saison culturelle',
    'Projet d\'arrêté',
  ];

  static DemoHistory build(DateTime now) {
    final r = math.Random(42);
    final today = DateTime(now.year, now.month, now.day);
    final people = {for (final p in DemoData.people) p.id: p};
    final staff = [
      for (final p in DemoData.people)
        if (p.role.isStaff && p.role != Role.secretaryGeneral) p,
    ];
    final dirs = {for (final d in DemoData.directorates) d.id: d};
    final visits = <Visit>[];
    final summons = <Summon>[];
    final instructions = <Instruction>[];
    final folders = <SignFolder>[];
    final audiences = <AudienceRequest>[];
    var n = 0;
    String id(String kind) => '$prefix$kind-${n++}';
    DateTime at(DateTime day, int fromHour, int toHour) => day.add(
      Duration(minutes: fromHour * 60 + r.nextInt((toHour - fromHour) * 60)),
    );

    for (var back = days; back >= 1; back--) {
      final day = today.subtract(Duration(days: back));
      if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
        continue;
      }
      // 0 two months ago, 1 yesterday: the waits get shorter.
      final progress = 1 - back / days;

      // Waiting room: both offices.
      for (final host in ['minister', 'minister', 'sg']) {
        final count = host == 'sg' ? 1 + r.nextInt(2) : 2 + r.nextInt(3);
        for (var i = 0; i < count; i++) {
          final (name, cat, org) = _visitors[r.nextInt(_visitors.length)];
          final arrived = at(day, 9, 13);
          final base = cat == 'diplomat' ? 4 : 10 + (30 * (1 - progress));
          final wait = (base + r.nextInt(18)).round();
          visits.add(
            Visit(
              id: id('v'),
              hostId: host,
              visitorName: name,
              organisation: org,
              categoryId: cat,
              arrivedAt: arrived,
              admittedAt: arrived.add(Duration(minutes: wait)),
              status: VisitStatus.done,
              rank: 1000.0 + i,
              registeredBy: 'demo',
            ),
          );
        }
      }

      // Summons: answered within minutes.
      for (var i = 0, c = 1 + r.nextInt(3); i < c; i++) {
        final p = staff[r.nextInt(staff.length)];
        final sent = at(day, 9, 16);
        summons.add(
          Summon(
            id: id('s'),
            toPersonId: p.id,
            toName: p.fullName,
            fromName: 'Monsieur le Ministre',
            urgency: SummonUrgency.values[r.nextInt(2)],
            createdAt: sent,
            status: SummonStatus.coming,
            respondedAt: sent.add(Duration(seconds: 40 + r.nextInt(540))),
            etaMinutes: 5,
          ),
        );
      }

      // Instructions: about every other day. Arts runs late more often.
      if (r.nextInt(2) == 0) {
        final p = staff[r.nextInt(staff.length)];
        final created = at(day, 9, 17);
        final due = created.add(Duration(days: 3 + r.nextInt(6)));
        final slow = p.directorateId == 'arts';
        final late = r.nextInt(10) < (slow ? 5 : 1);
        final finished = late
            ? due.add(Duration(hours: 10 + r.nextInt(60)))
            : created.add(
                Duration(
                  hours: 20 + r.nextInt(due.difference(created).inHours - 20),
                ),
              );
        // History only holds finished work.
        if (finished.isAfter(today)) continue;
        instructions.add(
          Instruction(
            id: id('i'),
            groupId: 'g-$n',
            title: _subjects[r.nextInt(_subjects.length)],
            toPersonId: p.id,
            toName: p.fullName,
            fromName: 'Monsieur le Ministre',
            priority: InstructionPriority.values[r.nextInt(2)],
            dueAt: due,
            createdAt: created,
            status: InstructionStatus.validated,
            updatedAt: finished,
          ),
        );
      }

      // Paper folders: one or two a day, signed within hours or days.
      for (var i = 0, c = 1 + r.nextInt(2); i < c; i++) {
        final dirId = ['heritage', 'arts', 'books', 'cabinet'][r.nextInt(4)];
        final d = dirs[dirId]!;
        final received = at(day, 8, 15);
        final decided = received.add(Duration(hours: 2 + r.nextInt(46)));
        folders.add(
          SignFolder(
            id: id('f'),
            subject: _subjects[r.nextInt(_subjects.length)],
            fromDirectorateId: dirId,
            fromNameFr: d.nameFr,
            fromNameAr: d.nameAr,
            priority: FolderPriority.values[r.nextInt(10) < 7 ? 0 : 1],
            receivedAt: received,
            receivedBy: 'Secrétariat du SG',
            // Past folders went back to their directorate long ago: only
            // today's demo folders wait to be handed back.
            status: FolderStatus.handedBack,
            decidedAt: decided,
            handedBackAt: decided.add(Duration(hours: 1 + r.nextInt(20))),
            visaAt: received.add(const Duration(hours: 1)),
            visaBy: 'Secrétaire général',
          ),
        );
      }

      // Audience requests: a few a week, answered within a day or two.
      if (r.nextInt(3) == 0) {
        final p = staff[r.nextInt(staff.length)];
        final created = at(day, 8, 17);
        audiences.add(
          AudienceRequest(
            id: id('a'),
            fromUid: 'demo-${p.id}',
            fromPersonId: p.id,
            fromName: p.fullName,
            fromTitleFr: people[p.id]!.titleFr,
            fromTitleAr: people[p.id]!.titleAr,
            subject: _subjects[r.nextInt(_subjects.length)],
            minutes: 30,
            createdAt: created,
            status: r.nextInt(5) == 0
                ? AudienceStatus.declined
                : AudienceStatus.accepted,
            decidedBy: 'Monsieur le Ministre',
            decidedAt: created.add(Duration(hours: 1 + r.nextInt(40))),
          ),
        );
      }
    }
    return DemoHistory._(
      visits: visits,
      summons: summons,
      instructions: instructions,
      folders: folders,
      audiences: audiences,
    );
  }
}
