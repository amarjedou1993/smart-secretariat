import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../app/admin.dart' show settingsProvider;
import '../../app/providers.dart' show clockProvider;
import '../../app/reception.dart' show visitorCategoryMapProvider;
import '../../app/weekly_report.dart';
import '../../core/theme/app_icons.dart';
import '../../core/office_text.dart' show instructionName;
import '../../core/widgets/urgency.dart' show eventKindName;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show latinDigits;
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

// Printed on white paper in the Ivoire look: ink, one amber accent.
const _green = PdfColor.fromInt(0xFF1C1917);
const _gold = PdfColor.fromInt(0xFFA16207);
const _ink = PdfColor.fromInt(0xFF1C1917);
const _muted = PdfColor.fromInt(0xFF57534E);
const _rule = PdfColor.fromInt(0xFFE7E5E4);
const _band = PdfColor.fromInt(0xFFF5F5F4);
const _alert = PdfColor.fromInt(0xFFB91C1C);
const _onInkSoft = PdfColor.fromInt(0xFFD6D3D1);

final _arabicRun = RegExp(
  r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
);

class _Fonts {
  _Fonts(this.serif, this.sans, this.arabic);
  final pw.Font serif;
  final pw.Font sans;
  final pw.Font arabic;

  static Future<_Fonts> load() async {
    Future<pw.Font> f(String name) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$name'));
    return _Fonts(
      await f('Inter-600.ttf'),
      await f('Inter-400.ttf'),
      await f('NotoKufiArabic-400.ttf'),
    );
  }
}

/// The cabinet's weekly report as an A4 PDF, French and Arabic side by side:
/// key figures, the week's meetings, late instructions, the coming week.
Future<Uint8List> buildWeeklyPdf(
  WeeklyStats s, {
  required String ministryFr,
  required String ministryAr,
  required Map<String, VisitorCategory> categories,
}) async {
  // Both languages' dates, whatever the interface language.
  await initializeDateFormatting('fr');
  await initializeDateFormatting('ar');
  final fonts = await _Fonts.load();
  final fr = lookupAppLocalizations(const Locale('fr'));
  final ar = lookupAppLocalizations(const Locale('ar'));
  String day(DateTime d, String loc) =>
      latinDigits(DateFormat.MMMMEEEEd(loc).format(d));
  String date(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
  String hm(DateTime d) => DateFormat('HH:mm').format(d);
  String minutes(Duration? d) => d == null ? '—' : '${d.inMinutes} min';
  // Signing takes hours or days, not minutes.
  String span(Duration? d) => d == null
      ? '—'
      : d.inHours < 1
      ? '${d.inMinutes} min'
      : d.inHours < 48
      ? '${d.inHours} h'
      : '${d.inDays} j';

  final theme = pw.ThemeData.withFont(
    base: fonts.sans,
    bold: fonts.sans,
    fontFallback: [fonts.arabic],
  );

  pw.Widget arText(String t, {double size = 9, PdfColor color = _ink}) =>
      pw.Text(
        t,
        textDirection: pw.TextDirection.rtl,
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(font: fonts.arabic, fontSize: size, color: color),
      );
  // French column; Arabic user text in it still gets a shaped RTL run.
  pw.Widget frText(String t, {double size = 9, PdfColor color = _ink}) =>
      _arabicRun.hasMatch(t)
      ? arText(t, size: size, color: color)
      : pw.Text(
          t,
          style: pw.TextStyle(fontSize: size, color: color),
        );

  // A section title: French at the start, Arabic at the end, gold rule.
  pw.Widget section(String f, String a) => pw.Container(
    margin: const pw.EdgeInsets.only(top: 18, bottom: 8),
    padding: const pw.EdgeInsets.only(bottom: 4),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _gold, width: .8)),
    ),
    child: pw.Row(
      children: [
        pw.Expanded(
          child: pw.Text(
            f,
            style: pw.TextStyle(font: fonts.serif, fontSize: 15, color: _green),
          ),
        ),
        arText(a, size: 12, color: _green),
      ],
    ),
  );

  pw.Widget none() => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 6),
    child: pw.Row(
      children: [
        pw.Expanded(child: frText(fr.reportNone, color: _muted)),
        arText(ar.reportNone, color: _muted),
      ],
    ),
  );

  // Key figures: French label, the figure, Arabic label.
  pw.Widget figure(String f, String value, String a, {bool alert = false}) =>
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _rule, width: .5)),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(flex: 5, child: frText(f, size: 10)),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                value,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  font: fonts.serif,
                  fontSize: 15,
                  color: alert ? _alert : _green,
                ),
              ),
            ),
            pw.Expanded(flex: 5, child: arText(a, size: 10)),
          ],
        ),
      );

  // A table whose header names each column in both languages.
  pw.Widget table(
    List<(String, String)> heads,
    List<List<String>> rows, {
    List<int>? flex,
    Set<int> alertCols = const {},
  }) {
    final widths = {
      for (var i = 0; i < heads.length; i++)
        i: pw.FlexColumnWidth((flex?[i] ?? 1).toDouble()),
    };
    return pw.Table(
      columnWidths: widths,
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _rule, width: .5),
        bottom: pw.BorderSide(color: _rule, width: .5),
      ),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _band),
          children: [
            for (final (f, a) in heads)
              pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    frText(f, size: 8, color: _muted),
                    arText(a, size: 8, color: _muted),
                  ],
                ),
              ),
          ],
        ),
        for (final r in rows)
          pw.TableRow(
            children: [
              for (var i = 0; i < r.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(5),
                  // User text (a meeting's title, a name) may be Arabic: it
                  // needs the Arabic font and a right-to-left run to be
                  // shaped, or its letters come out cut apart and reversed.
                  child: _arabicRun.hasMatch(r[i])
                      ? arText(
                          r[i],
                          color: alertCols.contains(i) ? _alert : _ink,
                        )
                      : pw.Text(
                          r[i],
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: alertCols.contains(i) ? _alert : _ink,
                          ),
                        ),
                ),
            ],
          ),
      ],
    );
  }

  // The whole week is named; the figures run from Monday to now.
  final sunday = s.from.add(const Duration(days: 6));
  final weekFr = fr.reportWeek(day(s.from, 'fr'), day(sunday, 'fr'));
  final weekAr = ar.reportWeek(day(s.from, 'ar'), day(sunday, 'ar'));
  final rate = s.onTimeRate;
  final generated = '${date(s.to)} ${hm(s.to)}';
  final today = DateTime(s.to.year, s.to.month, s.to.day);

  final doc = pw.Document(
    theme: theme,
    title: '${fr.reportTitle} · $weekFr',
    author: ministryFr,
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    child: frText(
                      '${fr.reportTitle} · $weekFr',
                      size: 8,
                      color: _muted,
                    ),
                  ),
                  arText(ar.reportTitle, size: 8, color: _muted),
                ],
              ),
            ),
      footer: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: _rule, width: .5)),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: frText(
                'Smart Secretariat · ${fr.reportFooter(generated)}',
                size: 7,
                color: _muted,
              ),
            ),
            frText(
              '${context.pageNumber} / ${context.pagesCount}',
              size: 7,
              color: _muted,
            ),
            pw.SizedBox(width: 12),
            arText(ar.reportFooter(generated), size: 7, color: _muted),
          ],
        ),
      ),
      build: (context) => [
        // Masthead: the ministry in both languages over the deep green band.
        pw.Container(
          padding: const pw.EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: const pw.BoxDecoration(
            color: _green,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(10)),
          ),
          child: pw.Column(
            children: [
              pw.Row(
                children: [
                  pw.Expanded(
                    child: frText(
                      ministryFr.toUpperCase(),
                      size: 8,
                      color: _gold,
                    ),
                  ),
                  arText(ministryAr, size: 9, color: _gold),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          fr.reportTitle,
                          style: pw.TextStyle(
                            font: fonts.serif,
                            fontSize: 22,
                            color: PdfColors.white,
                          ),
                        ),
                        frText(weekFr, size: 9, color: _onInkSoft),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      arText(ar.reportTitle, size: 16, color: PdfColors.white),
                      arText(weekAr, size: 8, color: _onInkSoft),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        section(fr.reportKeyFigures, ar.reportKeyFigures),
        figure(
          fr.reportAppointments,
          '${s.appointmentsHeld}',
          ar.reportAppointments,
        ),
        figure(fr.reportVip, '${s.vipVisits}', ar.reportVip),
        figure(fr.reportVisitors, '${s.visitors}', ar.reportVisitors),
        figure(fr.reportWait, minutes(s.averageWait), ar.reportWait),
        figure(
          fr.reportMeetingsHeld,
          '${s.meetingsHeld}',
          ar.reportMeetingsHeld,
        ),
        figure(fr.reportDecisions, '${s.decisions}', ar.reportDecisions),
        figure(fr.reportGiven, '${s.instructionsGiven}', ar.reportGiven),
        figure(fr.reportDone, '${s.instructionsDone}', ar.reportDone),
        figure(
          fr.reportOnTime,
          rate == null ? '—' : '$rate %',
          ar.reportOnTime,
        ),
        figure(
          fr.reportLateCount,
          '${s.late.length}',
          ar.reportLateCount,
          alert: s.late.isNotEmpty,
        ),
        figure(
          fr.reportRequests,
          '${s.requestsReceived} / ${s.requestsAnswered}',
          ar.reportRequests,
        ),
        figure(fr.reportSummons, '${s.summonsSent}', ar.reportSummons),
        figure(
          fr.reportSummonAnswer,
          minutes(s.averageSummonAnswer),
          ar.reportSummonAnswer,
        ),
        figure(
          fr.reportFolders,
          '${s.foldersReceived} / ${s.foldersSigned}',
          ar.reportFolders,
        ),
        figure(fr.reportSignTime, span(s.averageSignTime), ar.reportSignTime),
        section(fr.reportWeekMeetings, ar.reportWeekMeetings),
        if (s.meetings.isEmpty)
          none()
        else
          table(
            [
              (fr.reportColDate, ar.reportColDate),
              (fr.reportColSubject, ar.reportColSubject),
              (fr.reportColPeople, ar.reportColPeople),
              (fr.reportColDecisions, ar.reportColDecisions),
            ],
            [
              for (final m in s.meetings)
                [
                  '${date(m.start)} ${hm(m.start)}',
                  m.title,
                  '${m.invitees.length + m.guests.length}',
                  '${m.decisions.length}',
                ],
            ],
            flex: [2, 6, 2, 2],
          ),
        section(fr.reportLate, ar.reportLate),
        if (s.late.isEmpty)
          none()
        else
          table(
            [
              (fr.reportColSubject, ar.reportColSubject),
              (fr.reportColOwner, ar.reportColOwner),
              (fr.reportColDue, ar.reportColDue),
              (fr.reportColLate, ar.reportColLate),
            ],
            [
              for (final i in s.late)
                [
                  instructionName(fr, i),
                  i.toName,
                  date(i.dueAt!),
                  fr.reportDays(
                    today
                        .difference(
                          DateTime(i.dueAt!.year, i.dueAt!.month, i.dueAt!.day),
                        )
                        .inDays,
                  ),
                ],
            ],
            flex: [6, 3, 2, 1],
            alertCols: {3},
          ),
        if (s.oldFolders.isNotEmpty) ...[
          section(fr.reportOldFolders, ar.reportOldFolders),
          table(
            [
              (fr.reportColSubject, ar.reportColSubject),
              (fr.reportColOwner, ar.reportColOwner),
              (fr.reportColDate, ar.reportColDate),
              (fr.reportColLate, ar.reportColLate),
            ],
            [
              for (final f in s.oldFolders)
                [
                  f.subject,
                  f.fromNameFr,
                  date(f.receivedAt),
                  fr.reportDays(s.to.difference(f.receivedAt).inDays),
                ],
            ],
            flex: [6, 3, 2, 1],
            alertCols: {3},
          ),
        ],
        section(fr.reportUpcoming, ar.reportUpcoming),
        if (s.upcoming.isEmpty)
          none()
        else
          table(
            [
              (fr.reportColDate, ar.reportColDate),
              (fr.reportColVisitor, ar.reportColVisitor),
              (fr.reportColCategory, ar.reportColCategory),
              (fr.reportColSubject, ar.reportColSubject),
            ],
            [
              for (final a in s.upcoming)
                [
                  '${date(a.start)} ${hm(a.start)}',
                  a.visitorName,
                  a.kind.isVisit
                      ? categories[a.categoryId]?.nameFr ?? ''
                      : eventKindName(fr, a.kind),
                  a.subject ?? '',
                ],
            ],
            flex: [2, 4, 2, 4],
          ),
      ],
    ),
  );
  return doc.save();
}

/// One day of an office's agenda on A4, for the desk, the protocol or the
/// guard at the gate: time, length, visitor, category, subject, place.
/// French and Arabic side by side, like the weekly report.
Future<Uint8List> buildDaySheetPdf({
  required DateTime day,
  required List<Appointment> items,
  required String officeFr,
  required String officeAr,
  required String ministryFr,
  required String ministryAr,
  required Map<String, VisitorCategory> categories,
  required DateTime printedAt,
}) async {
  await initializeDateFormatting('fr');
  await initializeDateFormatting('ar');
  final fonts = await _Fonts.load();
  final fr = lookupAppLocalizations(const Locale('fr'));
  final ar = lookupAppLocalizations(const Locale('ar'));
  String longDay(DateTime d, String loc) =>
      latinDigits(DateFormat.yMMMMEEEEd(loc).format(d));
  String hm(DateTime d) => DateFormat('HH:mm').format(d);
  final dayFr = longDay(day, 'fr');
  final dayAr = longDay(day, 'ar');
  final printed =
      '${DateFormat('dd/MM/yyyy').format(printedAt)} ${hm(printedAt)}';
  final rows = [
    for (final a in items)
      if (a.status != AppointmentStatus.cancelled) a,
  ]..sort((a, b) => a.start.compareTo(b.start));

  pw.Widget arText(String t, {double size = 9, PdfColor color = _ink}) =>
      pw.Text(
        t,
        textDirection: pw.TextDirection.rtl,
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(font: fonts.arabic, fontSize: size, color: color),
      );
  pw.Widget frText(
    String t, {
    double size = 9,
    PdfColor color = _ink,
    pw.Font? font,
  }) => _arabicRun.hasMatch(t)
      ? arText(t, size: size, color: color)
      : pw.Text(
          t,
          style: pw.TextStyle(font: font, fontSize: size, color: color),
        );
  pw.Widget head(String f, String a) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      frText(f, size: 7.5, color: _muted),
      arText(a, size: 7.5, color: _muted),
    ],
  );

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(
      base: fonts.sans,
      bold: fonts.serif,
      fontFallback: [fonts.arabic],
    ),
    title: '${fr.daySheetTitle} · $dayFr',
    author: ministryFr,
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
      footer: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: _rule, width: .5)),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: frText(
                'Smart Secretariat · ${fr.reportFooter(printed)}',
                size: 7,
                color: _muted,
              ),
            ),
            frText(
              '${context.pageNumber} / ${context.pagesCount}',
              size: 7,
              color: _muted,
            ),
            pw.SizedBox(width: 12),
            arText(ar.reportFooter(printed), size: 7, color: _muted),
          ],
        ),
      ),
      build: (context) => [
        // Masthead: the ministry, the office and the day, on an ink band.
        pw.Container(
          padding: const pw.EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: const pw.BoxDecoration(
            color: _green,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(10)),
          ),
          child: pw.Column(
            children: [
              pw.Row(
                children: [
                  pw.Expanded(
                    child: frText(
                      ministryFr.toUpperCase(),
                      size: 8,
                      color: const PdfColor.fromInt(0xFFFBBF24),
                    ),
                  ),
                  arText(
                    ministryAr,
                    size: 9,
                    color: const PdfColor.fromInt(0xFFFBBF24),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '${fr.daySheetTitle} · $officeFr',
                          style: pw.TextStyle(
                            font: fonts.serif,
                            fontSize: 20,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        frText(dayFr, size: 10, color: _onInkSoft),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      arText(
                        '${ar.daySheetTitle} · $officeAr',
                        size: 15,
                        color: PdfColors.white,
                      ),
                      arText(dayAr, size: 9, color: _onInkSoft),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Row(
          children: [
            pw.Expanded(
              child: frText(
                fr.appointmentsCount(rows.length),
                size: 10,
                color: _gold,
              ),
            ),
            arText(ar.appointmentsCount(rows.length), size: 10, color: _gold),
          ],
        ),
        pw.SizedBox(height: 8),
        if (rows.isEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 24),
            child: pw.Row(
              children: [
                pw.Expanded(child: frText(fr.reportNone, color: _muted)),
                arText(ar.reportNone, color: _muted),
              ],
            ),
          )
        else
          pw.Table(
            columnWidths: const {
              0: pw.FixedColumnWidth(58),
              1: pw.FlexColumnWidth(5),
              2: pw.FlexColumnWidth(2.2),
              3: pw.FlexColumnWidth(4),
              4: pw.FixedColumnWidth(54),
            },
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _rule, width: .5),
              bottom: pw.BorderSide(color: _rule, width: .5),
            ),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _band),
                children: [
                  for (final (f, a) in [
                    (fr.daySheetColTime, ar.daySheetColTime),
                    (fr.reportColVisitor, ar.reportColVisitor),
                    (fr.reportColCategory, ar.reportColCategory),
                    (fr.reportColSubject, ar.reportColSubject),
                    (fr.daySheetColSeen, ar.daySheetColSeen),
                  ])
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: head(f, a),
                    ),
                ],
              ),
              for (final a in rows)
                pw.TableRow(
                  verticalAlignment: pw.TableCellVerticalAlignment.top,
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            hm(a.start),
                            style: pw.TextStyle(
                              font: fonts.serif,
                              fontSize: 12,
                              color: _ink,
                            ),
                          ),
                          frText('${a.minutes} min', size: 7.5, color: _muted),
                        ],
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          frText(a.visitorName, size: 10, font: fonts.serif),
                          if (a.organisation != null)
                            frText(a.organisation!, size: 8, color: _muted),
                          if (a.location != null)
                            frText(a.location!, size: 8, color: _muted),
                        ],
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          frText(
                            a.kind.isVisit
                                ? categories[a.categoryId]?.nameFr ?? ''
                                : eventKindName(fr, a.kind),
                            size: 8.5,
                          ),
                          arText(
                            a.kind.isVisit
                                ? categories[a.categoryId]?.nameAr ?? ''
                                : eventKindName(ar, a.kind),
                            size: 8,
                            color: _muted,
                          ),
                        ],
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: frText(a.subject ?? '', size: 9),
                    ),
                    // An empty box the desk ticks by hand as each visitor
                    // is received.
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: pw.Align(
                        alignment: pw.Alignment.topLeft,
                        child: pw.Container(
                          width: 12,
                          height: 12,
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: _muted, width: .8),
                            borderRadius: const pw.BorderRadius.all(
                              pw.Radius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
      ],
    ),
  );
  return doc.save();
}

/// Opens the weekly report: a preview of the PDF with print and share
/// (download on the web).
Future<void> showWeeklyReport(BuildContext context) => showPdfViewer(
  context,
  title: (l) => l.reportTitle,
  fileName: (l, now) =>
      '${l.reportFile}-${DateFormat('yyyy-MM-dd').format(now)}.pdf',
  make: (ref) async {
    final settings = ref.read(settingsProvider);
    final categories = ref.read(visitorCategoryMapProvider);
    final stats = await gatherWeeklyStats(ref.read);
    return buildWeeklyPdf(
      stats,
      ministryFr: settings.ministry(false),
      ministryAr: settings.ministry(true),
      categories: categories,
    );
  },
);

/// A PDF in a sheet: its pages, « Imprimer · PDF » below them, and at the
/// top the sharing to other apps (a download on the web).
Future<void> showPdfViewer(
  BuildContext context, {
  required String Function(AppLocalizations) title,
  required String Function(AppLocalizations, DateTime) fileName,
  required Future<Uint8List> Function(WidgetRef) make,
}) => showAppDialog<void>(
  context: context,
  builder: (_) => SheetFrame(
    maxWidth: 880,
    child: _PdfViewer(title: title, fileName: fileName, make: make),
  ),
);

class _PdfViewer extends ConsumerStatefulWidget {
  const _PdfViewer({
    required this.title,
    required this.fileName,
    required this.make,
  });

  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations, DateTime) fileName;
  final Future<Uint8List> Function(WidgetRef) make;

  @override
  ConsumerState<_PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends ConsumerState<_PdfViewer> {
  /// Made once: the preview asks again on every resize.
  late final Future<Uint8List> _pdf = widget.make(ref);

  int _pages = 1;

  Future<void> _print(String name) async {
    final bytes = await _pdf;
    await Printing.layoutPdf(onLayout: (_) => bytes, name: name);
  }

  /// Download on the web, the share sheet on a phone or a tablet.
  Future<void> _share(String name) async =>
      Printing.sharePdf(bytes: await _pdf, filename: name);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = ref.read(clockProvider)();
    final fileName = widget.fileName(l, now);
    final phone = isPhoneWidth(context);
    final side = phone ? Space.m : 25.0;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            title: widget.title(l),
            end: SheetRound(
              icon: AppIcons.share,
              iconSize: 20,
              tooltip: l.minutesShare,
              onPressed: () => _share(fileName),
            ),
          ),
          _PagesRoom(
            pages: _pages,
            side: side,
            child: PdfPreview.builder(
              build: (_) => _pdf,
              pdfFileName: fileName,
              // The window has its own buttons.
              useActions: false,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              onError: (context, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: Text(
                    AppLocalizations.of(context).speechOpenFailed,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              maxPageWidth: 880,
              scrollViewDecoration: const BoxDecoration(
                color: Colors.transparent,
              ),
              pagesBuilder: (context, pages) {
                if (pages.length != _pages) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _pages = pages.length);
                  });
                }
                return _PdfPages(pages: pages, side: side);
              },
              loadingWidget: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Palette.brand),
                    const SizedBox(height: Space.m),
                    Text(
                      l.reportPreparing,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              side,
              phone ? 8 : 10,
              side,
              phone ? 14 : 25,
            ),
            child: PillButton(
              label: '${l.reportPrint} · PDF',
              height: 52,
              expand: true,
              onPressed: () => _print(fileName),
            ),
          ),
        ],
      ),
    );
  }
}

/// As tall as its A4 pages, and no taller than what the window has left.
class _PagesRoom extends StatelessWidget {
  const _PagesRoom({
    required this.pages,
    required this.side,
    required this.child,
  });

  final int pages;
  final double side;
  final Widget child;

  @override
  Widget build(BuildContext context) => Flexible(
    child: LayoutBuilder(
      builder: (context, box) => SizedBox(
        height:
            8 +
            pages * (box.maxWidth - 2 * side) * 297 / 210 +
            (pages - 1) * Space.m +
            20,
        child: child,
      ),
    ),
  );
}

/// White pages under each other. A double tap brings one closer, right where
/// the finger is; another one goes back to them all.
class _PdfPages extends StatefulWidget {
  const _PdfPages({required this.pages, required this.side});

  final List<PdfPreviewPageData> pages;
  final double side;

  @override
  State<_PdfPages> createState() => _PdfPagesState();
}

class _PdfPagesState extends State<_PdfPages> {
  final _view = TransformationController();
  int? _near;
  Offset _finger = Offset.zero;

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  Widget _page(int i) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: Elevation.lifted,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: widget.pages[i].aspectRatio,
        child: Image(
          image: widget.pages[i].image,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          // The words come softly on the white page.
          frameBuilder: (_, page, frame, _) => AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: page,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final near = _near;
    if (near != null && near < widget.pages.length) {
      return GestureDetector(
        onDoubleTap: () => setState(() => _near = null),
        child: InteractiveViewer(
          transformationController: _view,
          maxScale: 5,
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.side),
              child: _page(near),
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(widget.side, 8, widget.side, 20),
      itemCount: widget.pages.length,
      separatorBuilder: (_, _) => const SizedBox(height: Space.m),
      itemBuilder: (_, i) => GestureDetector(
        onDoubleTapDown: (d) => _finger = d.localPosition,
        onDoubleTap: () {
          const closer = 2.4;
          _view.value = Matrix4.diagonal3Values(closer, closer, 1)
            ..setTranslationRaw(
              -_finger.dx * (closer - 1),
              -_finger.dy * (closer - 1),
              0,
            );
          setState(() => _near = i);
        },
        child: _page(i),
      ),
    );
  }
}
