import 'dart:typed_data';

import 'package:intl/intl.dart' show DateFormat;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../app/admin.dart' show settingsProvider;
import '../../app/providers.dart' show clockProvider;
import '../../app/reception.dart'
    show officeProvider, visitorCategoryMapProvider;
import '../../app/weekly_report.dart';
import '../../core/theme/app_icons.dart';
import '../../core/office_text.dart' show headOf, instructionName;
import '../../core/paper_pdf.dart';
import '../../core/widgets/urgency.dart' show eventKindName;
import '../../core/theme/tokens.dart';
import '../../core/widgets/app_shell.dart' show latinDigits;
import '../../core/widgets/modal.dart';
import '../../core/widgets/ui.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

const _dash = '—';
const _tickEdge = PdfColor.fromInt(0xFF8E8E93);

/// « 45 min », « 1 h 30 », « 2 j 5 h »: the same in both languages.
String _span(Duration? d) {
  if (d == null) return _dash;
  final n = (d.inSeconds / 60).round();
  if (n < 60) return '$n min';
  if (n < 1440) return '${n ~/ 60} h ${'${n % 60}'.padLeft(2, '0')}';
  return '${n ~/ 1440} j ${n % 1440 ~/ 60} h';
}

DateTime _dayOf(DateTime d) => DateTime.utc(d.year, d.month, d.day);

String _line(List<String?> parts) =>
    parts.nonNulls.where((p) => p.isNotEmpty).join(' · ');

/// The cabinet's weekly report as an A4 PDF, French and Arabic side by side:
/// key figures, the week's meetings, what is late, the coming week.
Future<Uint8List> buildWeeklyPdf(
  WeeklyStats s, {
  required Office office,
  required String ministryFr,
  required String ministryAr,
  required Map<String, VisitorCategory> categories,
}) async {
  final paper = await PdfPaper.load();
  final PdfPaper(:fr, :ar) = paper;
  final sunday = DateTime(s.from.year, s.from.month, s.from.day + 6);
  final weekFr = PdfPaper.daySpan(s.from, sunday, 'fr');
  final rate = s.onTimeRate;

  // Whole days, whatever the hour.
  pw.Widget late(DateTime since, PaperTone tone) {
    final days = _dayOf(s.to).difference(_dayOf(since)).inDays;
    return paper.pill(fr.reportDays(days), ar.reportDays(days), tone);
  }

  pw.Widget at(DateTime d, pw.Widget rest) => paper.timed(
    PdfPaper.hm(d),
    latinDigits(DateFormat('E dd/MM', 'fr').format(d)),
    rest,
  );

  return paper.document(
    name: '${fr.reportTitle} · $weekFr',
    titleFr: fr.reportTitle,
    titleAr: ar.reportTitle,
    ministryFr: ministryFr,
    ministryAr: ministryAr,
    printedAt: s.to,
    children: [
      ...paper.box(firstInset: 11, [
        paper.days(weekFr, PdfPaper.daySpan(s.from, sunday, 'ar')),
        paper.about(
          fr.navGroupCabinet,
          ar.navGroupCabinet,
          headOf(fr, office),
          headOf(ar, office),
        ),
      ]),
      // Whom the office saw, what was decided, asked, and answered.
      ...paper.figures(fr.reportKeyFigures, ar.reportKeyFigures, [
        [
          (
            '${s.appointmentsHeld}',
            fr.reportAppointments,
            ar.reportAppointments,
            tintTone,
          ),
          ('${s.vipVisits}', fr.reportVip, ar.reportVip, tintTone),
          ('${s.visitors}', fr.reportVisitors, ar.reportVisitors, tintTone),
          (_span(s.averageWait), fr.reportWait, ar.reportWait, tintTone),
        ],
        [
          (
            '${s.meetings.length}',
            fr.reportMeetingsHeld,
            ar.reportMeetingsHeld,
            violetTone,
          ),
          (
            '${s.decisions}',
            fr.reportDecisions,
            ar.reportDecisions,
            violetTone,
          ),
          (
            '${s.foldersReceived} / ${s.foldersSigned}',
            fr.reportFolders,
            ar.reportFolders,
            okTone,
          ),
          (
            _span(s.averageSignTime),
            fr.reportSignTime,
            ar.reportSignTime,
            okTone,
          ),
        ],
        [
          ('${s.instructionsGiven}', fr.reportGiven, ar.reportGiven, amberTone),
          ('${s.instructionsDone}', fr.reportDone, ar.reportDone, amberTone),
          (
            rate == null ? _dash : '$rate %',
            fr.reportOnTime,
            ar.reportOnTime,
            amberTone,
          ),
          (
            '${s.late.length}',
            fr.reportLateCount,
            ar.reportLateCount,
            s.late.isEmpty ? amberTone : alertTone,
          ),
        ],
        [
          (
            '${s.requestsReceived} / ${s.requestsAnswered}',
            fr.reportRequests,
            ar.reportRequests,
            infoTone,
          ),
          ('${s.summonsSent}', fr.reportSummons, ar.reportSummons, infoTone),
          (
            _span(s.averageSummonAnswer),
            fr.reportSummonAnswer,
            ar.reportSummonAnswer,
            infoTone,
          ),
        ],
      ]),
      ...paper.section(
        fr.reportWeekMeetings,
        ar.reportWeekMeetings,
        violetTone,
        count: s.meetings.length,
        [
          for (final m in s.meetings)
            at(
              m.start,
              paper.person(
                m.title,
                '${fr.reportColPeople} : ${m.invitees.length + m.guests.length}',
                m.decisions.isEmpty
                    ? paper.pill(fr.noDecisions, ar.noDecisions, quietTone)
                    : paper.pill(
                        '${fr.reportColDecisions} : ${m.decisions.length}',
                        '${ar.reportColDecisions}: ${m.decisions.length}',
                        okTone,
                      ),
              ),
            ),
        ],
      ),
      ...paper.section(
        fr.reportLate,
        ar.reportLate,
        alertTone,
        count: s.late.length,
        [
          for (final i in s.late)
            paper.person(
              instructionName(fr, i),
              _line([
                '${fr.reportColOwner} : ${i.toName}',
                '${fr.reportColDue} : ${PdfPaper.date(i.dueAt!)}',
              ]),
              late(i.dueAt!, alertTone),
            ),
        ],
      ),
      if (s.oldFolders.isNotEmpty)
        ...paper.section(
          fr.reportOldFolders,
          ar.reportOldFolders,
          amberTone,
          count: s.oldFolders.length,
          [
            for (final f in s.oldFolders)
              paper.person(
                f.subject,
                _line([f.fromNameFr, PdfPaper.date(f.receivedAt)]),
                late(f.receivedAt, amberTone),
              ),
          ],
        ),
      ...paper.section(
        fr.reportUpcoming,
        ar.reportUpcoming,
        tintTone,
        count: s.upcoming.length,
        [
          for (final a in s.upcoming)
            at(
              a.start,
              paper.person(
                a.visitorName,
                _line([
                  a.kind.isVisit
                      ? a.categoryDetail ?? categories[a.categoryId]?.nameFr
                      : eventKindName(fr, a.kind),
                  a.subject ?? a.notes,
                ]),
                a.urgent
                    ? paper.pill(fr.urgentPill, ar.urgentPill, alertTone)
                    : null,
              ),
            ),
        ],
      ),
    ],
  );
}

/// One day of an office's agenda on A4, for the desk, the protocol or the
/// guard at the gate: time, length, visitor, category, subject, place.
Future<Uint8List> buildDaySheetPdf({
  required DateTime day,
  required List<Appointment> items,
  required Office office,
  required String ministryFr,
  required String ministryAr,
  required Map<String, VisitorCategory> categories,
  required DateTime printedAt,
}) async {
  final paper = await PdfPaper.load();
  final PdfPaper(:fr, :ar) = paper;
  final dayFr = PdfPaper.longDate(day, 'fr');
  final rows = [
    for (final a in items)
      if (a.status != AppointmentStatus.cancelled) a,
  ]..sort((a, b) => a.start.compareTo(b.start));

  pw.Widget head(String f, String a) => pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: [
      paper.say('$f · ', size: 8.5, color: paperMuted),
      paper.arText(a, size: 8.5, color: paperMuted),
    ],
  );

  /// Ticked by hand as each visitor is received.
  pw.Widget tick(bool shown) => pw.Container(
    width: 15,
    height: 15,
    margin: const pw.EdgeInsets.only(left: 20, right: 4),
    decoration: shown
        ? pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: _tickEdge),
            shape: pw.BoxShape.circle,
          )
        : null,
  );

  pw.Widget row(Appointment a) {
    final visit = a.kind.isVisit;
    final c = categories[a.categoryId];
    final kindFr = visit
        ? a.categoryDetail ?? c?.nameFr ?? ''
        : eventKindName(fr, a.kind);
    final kindAr = visit
        ? a.categoryDetail ?? c?.nameAr ?? ''
        : eventKindName(ar, a.kind);
    final tone = !visit
        ? infoTone
        : switch (c?.alert) {
            AlertStyle.special => violetTone,
            AlertStyle.priority => amberTone,
            _ => quietTone,
          };
    return paper.timed(
      PdfPaper.hm(a.start),
      '${a.minutes} min',
      pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                paper.say(a.visitorName, size: 10.5, font: paper.semi),
                for (final under in [
                  (visit ? a.subject : a.notes) ?? '',
                  _line([a.organisation, a.location]),
                ])
                  if (under.isNotEmpty)
                    paper.say(under, size: 8.5, color: paperMuted),
              ],
            ),
          ),
          if (a.urgent) ...[
            pw.SizedBox(width: 10),
            paper.pill(fr.urgentPill, ar.urgentPill, alertTone),
          ],
          if (kindFr.isNotEmpty) ...[
            pw.SizedBox(width: 10),
            paper.pill(kindFr, kindAr, tone),
          ],
          tick(visit),
        ],
      ),
    );
  }

  return paper.document(
    name: '${fr.daySheetTitle} · $dayFr',
    titleFr: fr.daySheetTitle,
    titleAr: ar.daySheetTitle,
    ministryFr: ministryFr,
    ministryAr: ministryAr,
    printedAt: printedAt,
    children: [
      ...paper.box(firstInset: 11, [
        paper.days(dayFr, PdfPaper.longDate(day, 'ar')),
        paper.about(
          fr.navGroupCabinet,
          ar.navGroupCabinet,
          headOf(fr, office),
          headOf(ar, office),
        ),
        paper.about(
          fr.navAgenda,
          ar.navAgenda,
          fr.appointmentsCount(rows.length),
          ar.appointmentsCount(rows.length),
        ),
      ]),
      if (rows.isNotEmpty) ...[
        pw.SizedBox(height: 12),
        ...paper.box([
          pw.Row(
            children: [
              pw.SizedBox(
                width: 58,
                child: head(fr.daySheetColTime, ar.daySheetColTime),
              ),
              pw.SizedBox(width: 10),
              head(fr.reportColVisitor, ar.reportColVisitor),
              pw.Spacer(),
              head(fr.daySheetColSeen, ar.daySheetColSeen),
            ],
          ),
          for (final a in rows) row(a),
        ]),
      ],
    ],
  );
}

/// Opens the weekly report: a preview of the PDF with print and share
/// (download on the web).
Future<void> showWeeklyReport(BuildContext context) => showPdfViewer(
  context,
  title: (l) => l.reportTitle,
  fileName: (l, now) =>
      '${l.reportFile}-${DateFormat('yyyy-MM-dd').format(weekStart(now))}.pdf',
  make: (ref) async {
    final settings = ref.read(settingsProvider);
    final categories = ref.read(visitorCategoryMapProvider);
    final office = ref.read(officeProvider);
    final stats = await gatherWeeklyStats(ref.read);
    return buildWeeklyPdf(
      stats,
      office: office,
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
