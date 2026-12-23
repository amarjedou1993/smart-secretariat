import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Locale;
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/widgets/app_shell.dart' show latinDigits, officeName;
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

// The day colours of the app, always on white paper. The web app draws the
// same page with the same lengths (.minutes in pages.css).
const _ink = PdfColor.fromInt(0xFF1C1C1E);
const _muted = PdfColor.fromInt(0xFF55555B);
const _box = PdfColor.fromInt(0xFFF2F2F7);
const _hair = PdfColor.fromInt(0xFFDCDCE1);

/// A colour for words and the soft ground under them.
typedef _Tone = (PdfColor, PdfColor);
const _Tone _tint = (
  PdfColor.fromInt(0xFF0062D6),
  PdfColor.fromInt(0xFFDFEAFA),
);
const _Tone _violet = (
  PdfColor.fromInt(0xFF6D28D9),
  PdfColor.fromInt(0xFFE9E0FA),
);
const _Tone _ok = (PdfColor.fromInt(0xFF166534), PdfColor.fromInt(0xFFDCEFE2));
const _Tone _info = (
  PdfColor.fromInt(0xFF1D4ED8),
  PdfColor.fromInt(0xFFDFE7FB),
);
const _Tone _alert = (
  PdfColor.fromInt(0xFFB91C1C),
  PdfColor.fromInt(0xFFF8DFDF),
);
const _Tone _amber = (
  PdfColor.fromInt(0xFF8A5005),
  PdfColor.fromInt(0xFFF7ECD2),
);
const _Tone _quiet = (_muted, PdfColor.fromInt(0xFFE3E3E8));

final _arabic = RegExp(
  r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
);
final _latin = RegExp(r'[A-Za-zÀ-ÿ]');

/// How far the letters of a font reach above and below their line, for a size
/// of 1 (assets/fonts).
typedef _Reach = ({double up, double down});
const _Reach _inter = (up: .919, down: .291);
const _Reach _kufi = (up: 1.282, down: .615);

/// Text in lines of [height] times its size, as a browser sets them: French
/// and Arabic then stand on the same line, in rows of the same height.
class _Lines extends pw.SingleChildWidget {
  _Lines(
    this.size,
    this.height,
    this.reach,
    pw.Widget Function(double gap) build,
  ) : super(child: build(size * (height - reach.up - reach.down)));

  final double size;
  final double height;
  final _Reach reach;

  @override
  bool get canSpan => false;

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    child!.layout(context, constraints, parentUsesSize: true);
    final text = child!.box!;
    final tall = text.height + size * (height - reach.up - reach.down);
    // Both languages stand where Inter stands in its line.
    final above = size * ((height + _inter.up - _inter.down) / 2 - reach.up);
    child!.box = PdfRect(
      0,
      tall - above - text.height,
      text.width,
      text.height,
    );
    box = PdfRect(0, 0, text.width, tall);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    paintChild(context);
  }
}

/// One line of a grey box. A long box goes on to the next page, and each of
/// its pieces keeps its round corners.
class _BoxLine extends pw.SingleChildWidget {
  _BoxLine(this._lines, this._index, pw.Widget child) : super(child: child);

  final List<_BoxLine> _lines;
  final int _index;
  PdfPage? _page;

  @override
  bool get canSpan => false;

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    child!.layout(context, constraints, parentUsesSize: true);
    box = PdfRect.fromPoints(PdfPoint.zero, child!.box!.size);
    _page = context.page;
  }

  bool _joins(int other) =>
      other >= 0 && other < _lines.length && _lines[other]._page == _page;

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final joinsAbove = _joins(_index - 1);
    final joinsBelow = _joins(_index + 1);
    pw.BoxDecoration(
      color: _box,
      borderRadius: pw.BorderRadius.vertical(
        top: pw.Radius.circular(joinsAbove ? 0 : 12),
        bottom: pw.Radius.circular(joinsBelow ? 0 : 12),
      ),
    ).paint(context, box!);
    if (joinsAbove) {
      final y = box!.top - .3;
      context.canvas
        ..setStrokeColor(_hair)
        ..setLineWidth(.6)
        ..drawLine(box!.left + 12, y, box!.right - 12, y)
        ..strokePath();
    }
    paintChild(context);
  }
}

/// The minutes of a meeting on A4, French at the start of each line and
/// Arabic at its end: subject, agenda, who came, decisions, signatures.
Future<Uint8List> buildMinutesPdf(
  Meeting m, {
  required List<Organ> organs,
  required String ministryFr,
  required String ministryAr,
  required DateTime printedAt,
}) async {
  await initializeDateFormatting('fr');
  await initializeDateFormatting('ar');
  Future<pw.Font> font(String name) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  final [regular, semi, bold, title, arRegular, arSemi, arBold] = await [
    font('Inter-400'),
    font('Inter-600'),
    font('Inter-700'),
    font('InterDisplay-700'),
    font('NotoKufiArabic-400'),
    font('NotoKufiArabic-600'),
    font('NotoKufiArabic-700'),
  ].wait;
  final fr = lookupAppLocalizations(const Locale('fr'));
  final ar = lookupAppLocalizations(const Locale('ar'));
  final organOf = {for (final o in organs) o.id: o};

  pw.Font arabicOf(pw.Font f) => f == regular
      ? arRegular
      : f == semi
      ? arSemi
      : arBold;

  /// Arabic, joined and read from the right.
  pw.Widget arText(
    String t, {
    double size = 10,
    pw.Font? font,
    PdfColor color = _ink,
    pw.TextAlign align = pw.TextAlign.right,
    double height = 1.4,
  }) => _Lines(
    size,
    height,
    _kufi,
    (gap) => pw.Text(
      t,
      textDirection: pw.TextDirection.rtl,
      textAlign: align,
      style: pw.TextStyle(
        font: arabicOf(font ?? regular),
        // A date or a name in Latin letters inside the Arabic.
        fontFallback: [font ?? regular],
        fontSize: size,
        color: color,
        lineSpacing: gap,
      ),
    ),
  );

  /// French, or what was typed: Arabic then needs its own letters.
  pw.Widget say(
    String t, {
    double size = 10,
    pw.Font? font,
    PdfColor color = _ink,
    double height = 1.4,
  }) => _arabic.hasMatch(t) && !_latin.hasMatch(t)
      ? arText(
          t,
          size: size,
          font: font,
          color: color,
          align: pw.TextAlign.left,
          height: height,
        )
      : _Lines(
          size,
          height,
          _inter,
          (gap) => pw.Text(
            t,
            style: pw.TextStyle(
              font: font ?? regular,
              fontFallback: [arabicOf(font ?? regular)],
              fontSize: size,
              color: color,
              letterSpacing: font == title ? size * -.02 : 0,
              lineSpacing: gap,
            ),
          ),
        );

  /// The same words at both ends of a line.
  pw.Widget both(
    String f,
    String a, {
    double size = 10,
    double? arSize,
    pw.Font? font,
    PdfColor color = _ink,
    double height = 1.4,
  }) => pw.Row(
    children: [
      pw.Expanded(
        child: say(f, size: size, font: font, color: color, height: height),
      ),
      arText(
        a,
        size: arSize ?? size,
        font: font == title ? bold : font,
        color: color,
        // The smaller Arabic stands in lines as tall as the French.
        height: height * size / (arSize ?? size),
      ),
    ],
  );

  pw.Widget pill(String f, String a, _Tone tone) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
    decoration: pw.BoxDecoration(
      color: tone.$2,
      borderRadius: pw.BorderRadius.circular(8.4),
    ),
    child: pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        say('$f · ', size: 8.5, font: semi, color: tone.$1),
        arText(a, size: 8.5, font: semi, color: tone.$1),
      ],
    ),
  );

  pw.Widget number(int n, _Tone tone) => pw.Container(
    width: 16,
    height: 16,
    alignment: pw.Alignment.center,
    decoration: pw.BoxDecoration(color: tone.$2, shape: pw.BoxShape.circle),
    child: say('$n', size: 8.5, font: bold, color: tone.$1),
  );

  /// One grey box of lines. Each line is its own piece, so that a long list
  /// goes on to the next page.
  List<pw.Widget> box(List<pw.Widget> rows, {double firstInset = 8}) {
    final lines = <_BoxLine>[];
    for (final (i, row) in rows.indexed) {
      lines.add(
        _BoxLine(
          lines,
          i,
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(
              horizontal: 12,
              vertical: i == 0 ? firstInset : 8,
            ),
            child: row,
          ),
        ),
      );
    }
    return lines;
  }

  /// Its coloured title never stays alone at the foot of a page.
  List<pw.Widget> section(
    String f,
    String a,
    _Tone tone,
    List<pw.Widget> rows, {
    int? count,
  }) {
    final lines = box(rows);
    return [
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(10, 18, 10, 6),
            child: pw.Row(
              children: [
                say(f, size: 12, font: bold, color: tone.$1, height: 1.3),
                if (count != null) ...[
                  pw.SizedBox(width: 6),
                  say('$count', color: _muted),
                ],
                pw.Spacer(),
                arText(a, size: 11, font: bold, color: tone.$1, height: 1.3),
              ],
            ),
          ),
          lines.first,
        ],
      ),
      ...lines.skip(1),
    ];
  }

  pw.Widget about(String f, String a, String value, [String? valueAr]) =>
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 72,
            child: say(f, size: 9, color: _muted, height: 14 / 9),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(child: say(value)),
          if (valueAr != null) ...[
            pw.SizedBox(width: 10),
            pw.Expanded(child: arText(valueAr)),
          ],
          pw.SizedBox(width: 10),
          pw.SizedBox(
            width: 72,
            child: arText(a, size: 9, color: _muted, height: 14 / 9),
          ),
        ],
      );

  /// A name, what is said under it, and what stands at the end.
  pw.Widget person(String name, String under, [pw.Widget? end]) => pw.Row(
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            say(name, size: 10.5, font: semi),
            if (under.isNotEmpty) say(under, size: 8.5, color: _muted),
          ],
        ),
      ),
      if (end != null) ...[pw.SizedBox(width: 10), end],
    ],
  );

  (String, String, _Tone) answer(MeetingResponse r) => switch (r) {
    MeetingResponse.present => (fr.responsePresent, ar.responsePresent, _ok),
    MeetingResponse.represented => (
      fr.responseRepresented,
      ar.responseRepresented,
      _info,
    ),
    MeetingResponse.absent => (fr.responseAbsent, ar.responseAbsent, _alert),
    MeetingResponse.pending => (fr.responsePending, ar.responsePending, _quiet),
  };

  String day(DateTime d, String locale) =>
      latinDigits(DateFormat.yMMMMEEEEd(locale).format(d));
  String date(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
  String hm(DateTime d) => DateFormat('HH:mm').format(d);
  final made = '${date(printedAt)} ${hm(printedAt)}';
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
        border: pw.Border.all(color: _hair, width: .6),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: both(f, a, size: 9, color: _muted),
    ),
  );

  final doc = pw.Document(
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    title: '${fr.minutesTitle} · ${m.title}',
    author: ministryFr,
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      footer: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: say(fr.reportFooter(made), size: 7.5, color: _muted),
            ),
            if (context.pagesCount > 1)
              say(
                '${context.pageNumber} / ${context.pagesCount}',
                size: 7.5,
                color: _muted,
              ),
            pw.Expanded(
              child: arText(ar.reportFooter(made), size: 7.5, color: _muted),
            ),
          ],
        ),
      ),
      build: (_) => [
        both(ministryFr, ministryAr, size: 9, font: semi, color: _muted),
        pw.SizedBox(height: 12),
        both(
          fr.minutesTitle,
          ar.minutesTitle,
          size: 22,
          arSize: 18,
          font: title,
          height: 1.2,
        ),
        pw.SizedBox(height: 16),
        ...box(firstInset: 11, [
          pw.Row(
            children: [
              pw.Expanded(
                child: say(m.title, size: 13, font: bold, height: 1.3),
              ),
              pw.SizedBox(width: 10),
              closed
                  ? pill(fr.meetingClosed, ar.meetingClosed, _ok)
                  : pill(fr.minutesDraft, ar.minutesDraft, _amber),
            ],
          ),
          about(
            fr.reportColDate,
            ar.reportColDate,
            day(m.start, 'fr'),
            day(m.start, 'ar'),
          ),
          about(
            fr.daySheetColTime,
            ar.daySheetColTime,
            '${hm(m.start)} – ${hm(m.end)}',
          ),
          if (m.location case final place? when place.isNotEmpty)
            about(fr.locationLabel, ar.locationLabel, place),
          if (m.createdBy.isNotEmpty)
            about(
              fr.meetingChair,
              ar.meetingChair,
              chairFr,
              chairAr == chairFr ? null : chairAr,
            ),
          if (bodies.isNotEmpty)
            about(
              fr.bodiesLabel,
              ar.bodiesLabel,
              [for (final o in bodies) o.nameFr].join(' · '),
              [for (final o in bodies) o.nameAr].join(' · '),
            ),
        ]),
        if (points.isNotEmpty)
          ...section(fr.agendaSection, ar.agendaSection, _tint, [
            for (final (i, p) in points.indexed)
              pw.Row(
                children: [
                  number(i + 1, _tint),
                  pw.SizedBox(width: 10),
                  pw.Expanded(child: say(p)),
                ],
              ),
          ]),
        if (m.invitees.isNotEmpty)
          ...section(
            fr.participants,
            ar.participants,
            _violet,
            count: m.invitees.length,
            [
              for (final i in m.invitees)
                person(
                  i.name,
                  i.response == MeetingResponse.represented &&
                          i.delegate != null
                      ? fr.representedBy(i.delegate!)
                      : i.titleFr,
                  switch (answer(i.response)) {
                    (final f, final a, final tone) => pill(f, a, tone),
                  },
                ),
            ],
          ),
        if (m.guests.isNotEmpty)
          ...section(
            fr.outsideGuests,
            ar.outsideGuests,
            _violet,
            count: m.guests.length,
            [
              for (final g in m.guests)
                person(
                  g.name,
                  [
                    ?g.title,
                    ?organOf[g.organId]?.nameFr,
                  ].where((t) => t.isNotEmpty).join(' · '),
                ),
            ],
          ),
        ...section(fr.decisions, ar.decisions, _ok, count: m.decisions.length, [
          if (m.decisions.isEmpty)
            both(fr.noDecisions, ar.noDecisions, color: _muted),
          for (final (i, d) in m.decisions.indexed)
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                number(i + 1, _ok),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      say(d.text),
                      if (d.personName != null || d.dueAt != null)
                        say(
                          [
                            if (d.personName != null)
                              '${fr.reportColOwner} : ${d.personName}',
                            if (d.dueAt != null)
                              '${fr.reportColDue} : ${date(d.dueAt!)}',
                          ].join('  ·  '),
                          size: 8.5,
                          color: _muted,
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ]),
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
    ),
  );
  return doc.save();
}
