import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/app/providers.dart';
import 'package:smart_secretariat/app/reception.dart';
import 'package:smart_secretariat/app/staff.dart';
import 'package:smart_secretariat/app/meetings.dart';
import 'package:smart_secretariat/app/weekly_report.dart';
import 'package:smart_secretariat/data/fake/demo_data.dart';
import 'package:smart_secretariat/data/fake/fake_repositories.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/brief/weekly_pdf.dart';

Instruction _done(String id, DateTime finished, DateTime? due) => Instruction(
  id: id,
  groupId: id,
  title: id,
  toPersonId: 'p',
  toName: 'P',
  fromName: 'M',
  createdAt: DateTime(2026, 12, 7, 9),
  dueAt: due,
  status: InstructionStatus.validated,
  updatedAt: finished,
);

void main() {
  test('weekly figures count from Monday to now', () {
    final now = DateTime(2026, 12, 10, 15); // Thursday
    final s = buildWeeklyStats(
      now: now,
      agenda: const [],
      upcoming: const [],
      categories: const {},
      visits: [
        Visit(
          id: 'v1',
          hostId: 'minister',
          visitorName: 'A',
          categoryId: 'c',
          arrivedAt: DateTime(2026, 12, 8, 10),
          admittedAt: DateTime(2026, 12, 8, 10, 20),
          rank: 1,
          status: VisitStatus.done,
        ),
        Visit(
          id: 'old',
          hostId: 'minister',
          visitorName: 'B',
          categoryId: 'c',
          arrivedAt: DateTime(2026, 12, 4, 10),
          rank: 1,
          status: VisitStatus.done,
        ),
      ],
      meetings: const [],
      instructions: [
        _done('ontime', DateTime(2026, 12, 8), DateTime(2026, 12, 9)),
        _done('late', DateTime(2026, 12, 9), DateTime(2026, 12, 8)),
      ],
      audiences: const [],
      summons: const [],
    );
    expect(weekStart(now), DateTime(2026, 12, 7));
    expect(s.visitors, 1);
    expect(s.averageWait, const Duration(minutes: 20));
    expect(s.instructionsDone, 2);
    expect(s.onTimeRate, 50);
  });

  testWidgets('the report is a PDF built from the demo week', (tester) async {
    final auth = FakeAuthRepository()..profile = DemoData.ministerProfile;
    await auth.signInWithPin(DemoData.ministerProfile, '1234');
    final now = DateTime(2026, 12, 10, 15);
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    final bytes = await tester.runAsync(() async {
      // Start the live lists the report reads.
      final subs = [
        c.listen(currentUserProvider, (_, _) {}),
        c.listen(meetingsProvider, (_, _) {}),
        c.listen(instructionsProvider, (_, _) {}),
        c.listen(audiencesProvider, (_, _) {}),
        c.listen(visitorCategoryMapProvider, (_, _) {}),
      ];
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final s = await gatherWeeklyStats(c.read);
      expect(s.meetings, isNotEmpty);
      final pdf = await buildWeeklyPdf(
        s,
        office: Office.minister,
        ministryFr: 'Ministère de la Culture',
        ministryAr: 'وزارة الثقافة',
        categories: c.read(visitorCategoryMapProvider),
      );
      for (final sub in subs) {
        sub.close();
      }
      return pdf;
    });
    expect(String.fromCharCodes(bytes!.take(4)), '%PDF');
    final out = Platform.environment['REPORT_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });

  // Nothing, an ordinary day, and more than a page of visitors.
  for (final n in [0, 6, 40]) {
    test('the sheet of a day with $n visitors is a PDF', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final day = DateTime(2026, 12, 24);
      final bytes = await buildDaySheetPdf(
        day: day,
        items: [
          for (var i = 0; i < n; i++)
            Appointment(
              id: '$i',
              hostId: 'minister',
              visitorName: i.isEven
                  ? 'Mariem Mint Ahmed'
                  : 'محمد الأمين ولد أحمد',
              categoryId: 'c',
              categoryDetail: i == 2 ? 'Éditeur' : null,
              kind: i == 3 ? EventKind.ceremony : EventKind.visit,
              start: day.add(Duration(minutes: 540 + 15 * i)),
              subject: i.isEven
                  ? 'Projet « مدينة شنقيط القديمة » avec les partenaires'
                  : 'ميزانية المهرجان',
              location: 'Salle de réunion',
              notes: 'Tenue traditionnelle',
              urgent: i == 1,
            ),
        ],
        office: Office.sg,
        ministryFr: 'Ministère de la Culture',
        ministryAr: 'وزارة الثقافة',
        categories: const {
          'c': VisitorCategory(
            id: 'c',
            nameFr: 'Officiel',
            nameAr: 'رسمي',
            priority: 1,
            alert: AlertStyle.priority,
          ),
        },
        printedAt: day,
      );
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      final out = Platform.environment['REPORT_OUT'];
      if (out != null) File('$out-day-$n.pdf').writeAsBytesSync(bytes);
    });
  }
}
