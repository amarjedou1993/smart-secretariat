import 'dart:typed_data';

import 'package:bidi/bidi.dart' show BidiString;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Locale;
import 'package:intl/date_symbol_data_local.dart' show initializeDateFormatting;
import 'package:intl/intl.dart' show DateFormat;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_localizations.dart';
import 'widgets/app_shell.dart' show latinDigits;

// What is printed: white A4 pages in the day colours of the app, French at the
// start of each line and Arabic at its end. The web app draws the same pages
// with the same lengths (webapp/src/ui/paper.tsx, .a4 in pages.css): change
// both together.
const paperInk = PdfColor.fromInt(0xFF1C1C1E);
const paperMuted = PdfColor.fromInt(0xFF55555B);
const _box = PdfColor.fromInt(0xFFF2F2F7);
const paperHair = PdfColor.fromInt(0xFFDCDCE1);

/// A colour for words and the soft ground under them.
typedef PaperTone = (PdfColor, PdfColor);
const PaperTone tintTone = (
  PdfColor.fromInt(0xFF0062D6),
  PdfColor.fromInt(0xFFDFEAFA),
);
const PaperTone violetTone = (
  PdfColor.fromInt(0xFF6D28D9),
  PdfColor.fromInt(0xFFE9E0FA),
);
const PaperTone okTone = (
  PdfColor.fromInt(0xFF166534),
  PdfColor.fromInt(0xFFDCEFE2),
);
const PaperTone infoTone = (
  PdfColor.fromInt(0xFF1D4ED8),
  PdfColor.fromInt(0xFFDFE7FB),
);
const PaperTone alertTone = (
  PdfColor.fromInt(0xFFB91C1C),
  PdfColor.fromInt(0xFFF8DFDF),
);
const PaperTone amberTone = (
  PdfColor.fromInt(0xFF8A5005),
  PdfColor.fromInt(0xFFF7ECD2),
);
const PaperTone quietTone = (paperMuted, PdfColor.fromInt(0xFFE3E3E8));

final _arabic = RegExp(
  r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
);
final _latin = RegExp(r'[A-Za-zÀ-ÿ]');
final _arabicRun = RegExp('${_arabic.pattern}+(?:[ ،]+${_arabic.pattern}+)*');

/// Arabic words inside a French line, joined and read from the right: the
/// PDF only does it for a whole text.
String _joined(String t) => t.replaceAllMapped(
  _arabicRun,
  (m) => [
    for (final p in BidiString.fromLogical(m[0]!).paragraphs)
      String.fromCharCodes(p.bidiText),
  ].join(),
);

/// What was typed reads from the side of its first letter.
bool _fromRight(String t) {
  final a = t.indexOf(_arabic);
  final l = t.indexOf(_latin);
  return a >= 0 && (l < 0 || a < l);
}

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
        ..setStrokeColor(paperHair)
        ..setLineWidth(.6)
        ..drawLine(box!.left + 12, y, box!.right - 12, y)
        ..strokePath();
    }
    paintChild(context);
  }
}

const _margin = 40.0;

/// The parts of a printed page.
class PdfPaper {
  PdfPaper._(
    this.regular,
    this.semi,
    this.bold,
    this.title,
    this.arRegular,
    this.arSemi,
    this.arBold,
  );

  static Future<PdfPaper> load() async {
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
    return PdfPaper._(regular, semi, bold, title, arRegular, arSemi, arBold);
  }

  final pw.Font regular, semi, bold, title, arRegular, arSemi, arBold;
  final fr = lookupAppLocalizations(const Locale('fr'));
  final ar = lookupAppLocalizations(const Locale('ar'));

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
    PdfColor color = paperInk,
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
    PdfColor color = paperInk,
    double height = 1.4,
  }) => _fromRight(t)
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
            _joined(t),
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
    PdfColor color = paperInk,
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

  pw.Widget pill(String f, String a, PaperTone tone) => pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
    decoration: pw.BoxDecoration(
      color: tone.$2,
      borderRadius: pw.BorderRadius.circular(8.4),
    ),
    child: pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        say(a == f ? f : '$f · ', size: 8.5, font: semi, color: tone.$1),
        if (a != f) arText(a, size: 8.5, font: semi, color: tone.$1),
      ],
    ),
  );

  pw.Widget number(int n, PaperTone tone) => pw.Container(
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

  pw.Widget _title(String f, String a, PdfColor color, {int? count}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.fromLTRB(10, 18, 10, 6),
        child: pw.Row(
          children: [
            say(f, size: 12, font: bold, color: color, height: 1.3),
            if (count != null) ...[
              pw.SizedBox(width: 6),
              say('$count', color: paperMuted),
            ],
            pw.Spacer(),
            arText(a, size: 11, font: bold, color: color, height: 1.3),
          ],
        ),
      );

  /// A coloured title over a box; [none] is what an empty one says. The title
  /// stays alone at the foot of a page.
  List<pw.Widget> section(
    String f,
    String a,
    PaperTone tone,
    List<pw.Widget> rows, {
    int? count,
    (String, String)? none,
  }) {
    final (noneFr, noneAr) = none ?? (fr.reportNone, ar.reportNone);
    final lines = box([
      if (rows.isEmpty) both(noneFr, noneAr, color: paperMuted),
      ...rows,
    ]);
    return [
      pw.Inseparable(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _title(f, a, tone.$1, count: count),
            lines.first,
          ],
        ),
      ),
      ...lines.skip(1),
    ];
  }

  /// Lines of tiles, each with its figure over its name in both languages.
  /// Four to a line; the first of a line of three is as wide as two.
  List<pw.Widget> figures(
    String f,
    String a,
    List<List<(String, String, String, PaperTone)>> lines,
  ) {
    const gap = 8.0;
    final one = (PdfPageFormat.a4.width - 2 * _margin - 3 * gap) / 4;
    pw.Widget tile((String, String, String, PaperTone) t) => pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: pw.BoxDecoration(
        color: _box,
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          say(t.$1, size: 17, font: title, color: t.$4.$1, height: 1.3),
          say(t.$2, size: 8, height: 1.35),
          pw.SizedBox(height: 1),
          arText(t.$3, size: 8, color: paperMuted, height: 1.35),
        ],
      ),
    );
    // A table makes the tiles of a line as tall as each other.
    pw.Widget line(List<(String, String, String, PaperTone)> tiles) => pw.Table(
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      columnWidths: {
        for (final i in tiles.indexed.map((t) => t.$1)) ...{
          2 * i: pw.FixedColumnWidth(
            i == 0 && tiles.length < 4 ? 2 * one + gap : one,
          ),
          2 * i + 1: const pw.FixedColumnWidth(gap),
        },
      },
      children: [
        pw.TableRow(
          children: [
            for (final (i, t) in tiles.indexed) ...[
              if (i > 0) pw.SizedBox(),
              tile(t),
            ],
          ],
        ),
      ],
    );
    return [
      pw.Inseparable(
        child: pw.Column(children: [_title(f, a, paperInk), line(lines.first)]),
      ),
      for (final l in lines.skip(1))
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: gap),
          child: line(l),
        ),
    ];
  }

  pw.Widget about(String f, String a, String value, [String? valueAr]) =>
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 72,
            child: say(f, size: 9, color: paperMuted, height: 14 / 9),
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
            child: arText(a, size: 9, color: paperMuted, height: 14 / 9),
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
            if (under.isNotEmpty) say(under, size: 8.5, color: paperMuted),
          ],
        ),
      ),
      if (end != null) ...[pw.SizedBox(width: 10), end],
    ],
  );

  /// The first line of the first box: a day or days, in both languages.
  pw.Widget days(String f, String a) => pw.Row(
    children: [
      pw.Expanded(
        child: say(
          f[0].toUpperCase() + f.substring(1),
          size: 13,
          font: bold,
          height: 1.3,
        ),
      ),
      pw.SizedBox(width: 10),
      arText(a, size: 12, font: bold),
    ],
  );

  /// The hour over the day or the length, then the rest of the line.
  pw.Widget timed(String hour, String under, pw.Widget rest) => pw.Row(
    children: [
      pw.SizedBox(
        width: 58,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            say(hour, size: 10.5, font: semi),
            say(under, size: 8.5, color: paperMuted),
          ],
        ),
      ),
      pw.SizedBox(width: 10),
      pw.Expanded(child: rest),
    ],
  );

  /// The whole document: the ministry, the title, what is said, and at the
  /// foot of each page when it was made.
  Future<Uint8List> document({
    required String name,
    required String titleFr,
    required String titleAr,
    required String ministryFr,
    required String ministryAr,
    required DateTime printedAt,
    required List<pw.Widget> children,
  }) {
    final made = '${date(printedAt)} ${hm(printedAt)}';
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      title: name,
      author: ministryFr,
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(_margin),
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 14),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: say(fr.reportFooter(made), size: 7.5, color: paperMuted),
              ),
              if (context.pagesCount > 1)
                say(
                  '${context.pageNumber} / ${context.pagesCount}',
                  size: 7.5,
                  color: paperMuted,
                ),
              pw.Expanded(
                child: arText(
                  ar.reportFooter(made),
                  size: 7.5,
                  color: paperMuted,
                ),
              ),
            ],
          ),
        ),
        build: (_) => [
          both(ministryFr, ministryAr, size: 9, font: semi, color: paperMuted),
          pw.SizedBox(height: 12),
          both(
            titleFr,
            titleAr,
            size: 22,
            arSize: 18,
            font: title,
            height: 1.2,
          ),
          pw.SizedBox(height: 16),
          ...children,
        ],
      ),
    );
    return doc.save();
  }

  /// « 21/12/2026 »
  static String date(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  /// « 09:30 »
  static String hm(DateTime d) => DateFormat('HH:mm').format(d);

  /// « lundi 21 décembre 2026 »
  static String longDate(DateTime d, String locale) =>
      latinDigits(DateFormat.yMMMMEEEEd(locale).format(d));

  /// « 21 – 27 décembre 2026 », « 28 décembre – 3 janvier 2027 »
  static String daySpan(DateTime from, DateTime to, String locale) {
    String day(DateTime d) =>
        latinDigits(DateFormat('d MMMM', locale).format(d));
    final start = from.month == to.month ? '${from.day}' : day(from);
    return '$start – ${day(to)} ${to.year}';
  }
}
