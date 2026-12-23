import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/data/models.dart';
import 'package:smart_secretariat/features/meetings/minutes_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final start = DateTime(2026, 12, 21, 16);

  Meeting meeting(int decisions, {DateTime? closedAt}) => Meeting(
    id: 'm',
    title: 'Préparation du Festival des villes anciennes',
    start: start,
    minutes: 90,
    createdAt: start,
    createdBy: 'Monsieur le Ministre',
    closedAt: closedAt,
    location: 'قاعة الاجتماعات',
    agenda: 'Calendrier et sites retenus\nالميزانية والشركاء',
    organIds: const ['anp'],
    invitees: const [
      MeetingInvitee(
        personId: 'a',
        name: 'Mariem Mint Ahmed',
        titleFr: 'Directrice des Arts',
        titleAr: 'مديرة الفنون',
        response: MeetingResponse.present,
      ),
      MeetingInvitee(
        personId: 'b',
        name: 'Cheikh Ould Abdallahi',
        titleFr: 'Directeur du Livre',
        titleAr: 'مدير الكتاب',
        response: MeetingResponse.represented,
        delegate: 'Brahim Ould Ely',
      ),
    ],
    guests: const [MeetingGuest(name: 'محمد الأمين', organId: 'anp')],
    decisions: [
      for (var i = 0; i < decisions; i++)
        MeetingDecision(
          id: '$i',
          text: 'Lancer un appel à partenaires pour la numérisation, lot $i',
          personName: 'Mariem Mint Ahmed',
          dueAt: start,
        ),
    ],
  );
  const organ = Organ(
    id: 'anp',
    nameFr: 'Agence nationale de presse',
    nameAr: 'الوكالة الوطنية للصحافة',
  );

  // Without a decision, and with more than a page of them.
  for (final n in [0, 3, 60]) {
    test('minutes with $n decisions', () async {
      final bytes = await buildMinutesPdf(
        meeting(n, closedAt: n == 0 ? null : start),
        organs: const [organ],
        ministryFr: 'Ministère de la Culture',
        ministryAr: 'وزارة الثقافة',
        printedAt: start,
      );
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      final out = Platform.environment['MINUTES_OUT'];
      if (out != null) File('$out/minutes-$n.pdf').writeAsBytesSync(bytes);
    });
  }
}
