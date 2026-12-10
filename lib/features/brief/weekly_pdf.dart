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
import '../../core/theme/phosphor.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show latinDigits;
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

// Printed on white paper: the app's deep green and gold as ink.
const _green = PdfColor.fromInt(0xFF0A2C22);
const _gold = PdfColor.fromInt(0xFFB08A2E);
const _ink = PdfColor.fromInt(0xFF1B2B25);
const _muted = PdfColor.fromInt(0xFF5E6E66);
const _rule = PdfColor.fromInt(0xFFDCD6C6);
const _band = PdfColor.fromInt(0xFFF6F2E8);
const _alert = PdfColor.fromInt(0xFFB3412E);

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
      await f('EBGaramond-500.ttf'),
      await f('PlusJakartaSans.ttf'),
      await f('NotoKufiArabic.ttf'),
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
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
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
                        frText(
                          weekFr,
                          size: 9,
                          color: const PdfColor.fromInt(0xFFD9D2BF),
                        ),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      arText(ar.reportTitle, size: 16, color: PdfColors.white),
                      arText(
                        weekAr,
                        size: 8,
                        color: const PdfColor.fromInt(0xFFD9D2BF),
                      ),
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
                  i.title,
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
                  categories[a.categoryId]?.nameFr ?? '',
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

/// Opens the weekly report: a preview of the PDF with print and share
/// (download on the web).
Future<void> showWeeklyReport(BuildContext context) => showAppDialog<void>(
  context: context,
  builder: (_) => const SheetFrame(maxWidth: 860, child: _ReportViewer()),
);

class _ReportViewer extends ConsumerStatefulWidget {
  const _ReportViewer();

  @override
  ConsumerState<_ReportViewer> createState() => _ReportViewerState();
}

class _ReportViewerState extends ConsumerState<_ReportViewer> {
  /// Made once: the preview asks again on every resize.
  late final Future<Uint8List> _pdf = _make();

  Future<Uint8List> _make() async {
    final settings = ref.read(settingsProvider);
    final categories = ref.read(visitorCategoryMapProvider);
    final stats = await gatherWeeklyStats(ref.read);
    return buildWeeklyPdf(
      stats,
      ministryFr: settings.ministry(false),
      ministryAr: settings.ministry(true),
      categories: categories,
    );
  }

  Future<void> _print(String name) async {
    final bytes = await _pdf;
    await Printing.layoutPdf(onLayout: (_) => bytes, name: name);
  }

  /// Download on the web, the share sheet on a tablet.
  Future<void> _share(String name) async =>
      Printing.sharePdf(bytes: await _pdf, filename: name);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = ref.read(clockProvider)();
    final fileName =
        '${l.reportFile}-${DateFormat('yyyy-MM-dd').format(now)}.pdf';
    final height = MediaQuery.sizeOf(context).height * .86;
    final phone = isPhoneWidth(context);
    return SizedBox(
      height: height,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.l,
              Space.l,
              Space.s,
              Space.s,
            ),
            child: Row(
              children: [
                if (!phone) ...[
                  const IconBadge(PhosphorIconsLight.newspaper, size: 40),
                  const SizedBox(width: Space.sm),
                ],
                Expanded(
                  child: Text(
                    phone ? l.reportButton : l.reportTitle,
                    style: text.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!phone) ...[
                  PillButton(
                    label: l.reportDownload,
                    kind: PillKind.ghost,
                    height: 44,
                    icon: const Icon(
                      PhosphorIconsLight.downloadSimple,
                      size: 20,
                    ),
                    onPressed: () => _share(fileName),
                  ),
                  const SizedBox(width: Space.s),
                ],
                if (phone)
                  IconButton.filled(
                    tooltip: l.reportPrint,
                    style: IconButton.styleFrom(
                      backgroundColor: Palette.gold,
                      foregroundColor: Palette.night,
                    ),
                    onPressed: () => _print(fileName),
                    icon: const Icon(PhosphorIconsLight.printer, size: 20),
                  )
                else
                  PillButton(
                    label: l.reportPrint,
                    height: 44,
                    icon: const Icon(PhosphorIconsLight.printer, size: 20),
                    onPressed: () => _print(fileName),
                  ),
                const SizedBox(width: Space.s),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(PhosphorIconsLight.x, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: PdfPreview(
              build: (_) => _pdf,
              pdfFileName: fileName,
              // The app's own buttons sit in the header instead.
              useActions: false,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              maxPageWidth: 720,
              scrollViewDecoration: const BoxDecoration(
                color: Colors.transparent,
              ),
              pdfPreviewPageDecoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: Elevation.card,
              ),
              loadingWidget: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Palette.gold),
                    const SizedBox(height: Space.m),
                    Text(l.reportPreparing, style: text.bodyMedium),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
