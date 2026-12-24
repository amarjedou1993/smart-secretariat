import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../../core/paper_pdf.dart';
import '../../core/widgets/app_shell.dart' show officeName;
import '../../data/models.dart';

/// The minutes of a meeting on A4, French at the start of each line and
/// Arabic at its end: subject, agenda, who came, decisions, signatures.
Future<Uint8List> buildMinutesPdf(
  Meeting m, {
  required List<Organ> organs,
  required String ministryFr,
  required String ministryAr,
  required DateTime printedAt,
}) async {
  final paper = await PdfPaper.load();
  final PdfPaper(:fr, :ar) = paper;
  final organOf = {for (final o in organs) o.id: o};

  (String, String, PaperTone) answer(MeetingResponse r) => switch (r) {
    MeetingResponse.present => (fr.responsePresent, ar.responsePresent, okTone),
    MeetingResponse.represented => (
      fr.responseRepresented,
      ar.responseRepresented,
      infoTone,
    ),
    MeetingResponse.absent => (fr.responseAbsent, ar.responseAbsent, alertTone),
    MeetingResponse.pending => (
      fr.responsePending,
      ar.responsePending,
      quietTone,
    ),
  };

  final points = [
    for (final p in (m.agenda ?? '').split('\n'))
      if (p.trim().isNotEmpty) p.trim(),
  ];
  final bodies = [for (final id in m.organIds) ?organOf[id]];
  final chairFr = officeName(fr, m.createdBy);
  final chairAr = officeName(ar, m.createdBy);
  final closed = m.closedAt != null;

  pw.Widget sign(String f, String a) => pw.Expanded(
    child: pw.Container(
      height: 78,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      alignment: pw.Alignment.topCenter,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: paperHair, width: .6),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: paper.both(f, a, size: 9, color: paperMuted),
    ),
  );

  return paper.document(
    name: '${fr.minutesTitle} · ${m.title}',
    titleFr: fr.minutesTitle,
    titleAr: ar.minutesTitle,
    ministryFr: ministryFr,
    ministryAr: ministryAr,
    printedAt: printedAt,
    children: [
      ...paper.box(firstInset: 11, [
        pw.Row(
          children: [
            pw.Expanded(
              child: paper.say(
                m.title,
                size: 13,
                font: paper.bold,
                height: 1.3,
              ),
            ),
            pw.SizedBox(width: 10),
            closed
                ? paper.pill(fr.meetingClosed, ar.meetingClosed, okTone)
                : paper.pill(fr.minutesDraft, ar.minutesDraft, amberTone),
          ],
        ),
        paper.about(
          fr.reportColDate,
          ar.reportColDate,
          PdfPaper.longDate(m.start, 'fr'),
          PdfPaper.longDate(m.start, 'ar'),
        ),
        paper.about(
          fr.daySheetColTime,
          ar.daySheetColTime,
          '${PdfPaper.hm(m.start)} – ${PdfPaper.hm(m.end)}',
        ),
        if (m.location case final place? when place.isNotEmpty)
          paper.about(fr.locationLabel, ar.locationLabel, place),
        if (m.createdBy.isNotEmpty)
          paper.about(
            fr.meetingChair,
            ar.meetingChair,
            chairFr,
            chairAr == chairFr ? null : chairAr,
          ),
        if (bodies.isNotEmpty)
          paper.about(
            fr.bodiesLabel,
            ar.bodiesLabel,
            [for (final o in bodies) o.nameFr].join(' · '),
            [for (final o in bodies) o.nameAr].join(' · '),
          ),
      ]),
      if (points.isNotEmpty)
        ...paper.section(fr.agendaSection, ar.agendaSection, tintTone, [
          for (final (i, p) in points.indexed)
            pw.Row(
              children: [
                paper.number(i + 1, tintTone),
                pw.SizedBox(width: 10),
                pw.Expanded(child: paper.say(p)),
              ],
            ),
        ]),
      if (m.invitees.isNotEmpty)
        ...paper.section(
          fr.participants,
          ar.participants,
          violetTone,
          count: m.invitees.length,
          [
            for (final i in m.invitees)
              paper.person(
                i.name,
                i.response == MeetingResponse.represented && i.delegate != null
                    ? fr.representedBy(i.delegate!)
                    : i.titleFr,
                switch (answer(i.response)) {
                  (final f, final a, final tone) => paper.pill(f, a, tone),
                },
              ),
          ],
        ),
      if (m.guests.isNotEmpty)
        ...paper.section(
          fr.outsideGuests,
          ar.outsideGuests,
          violetTone,
          count: m.guests.length,
          [
            for (final g in m.guests)
              paper.person(
                g.name,
                [
                  ?g.title,
                  ?organOf[g.organId]?.nameFr,
                ].where((t) => t.isNotEmpty).join(' · '),
              ),
          ],
        ),
      ...paper.section(
        fr.decisions,
        ar.decisions,
        okTone,
        count: m.decisions.length,
        none: (fr.noDecisions, ar.noDecisions),
        [
          for (final (i, d) in m.decisions.indexed)
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                paper.number(i + 1, okTone),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      paper.say(d.text),
                      if (d.personName != null || d.dueAt != null)
                        paper.say(
                          [
                            if (d.personName != null)
                              '${fr.reportColOwner} : ${d.personName}',
                            if (d.dueAt != null)
                              '${fr.reportColDue} : ${PdfPaper.date(d.dueAt!)}',
                          ].join('  ·  '),
                          size: 8.5,
                          color: paperMuted,
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 22),
        child: pw.Row(
          children: [
            sign(fr.minutesChair, ar.minutesChair),
            pw.SizedBox(width: 12),
            sign(fr.minutesSecretary, ar.minutesSecretary),
          ],
        ),
      ),
    ],
  );
}
