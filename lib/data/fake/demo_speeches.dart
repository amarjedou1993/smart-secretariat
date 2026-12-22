import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models.dart';

/// Fictional speeches for demos and tests.
abstract final class DemoSpeeches {
  static List<Speech> speeches(DateTime now) => [
    for (final (n, name, ago) in [
      (1, 'Discours ouverture du festival, projet.pdf', 26),
      (2, 'Discours ouverture du festival.pdf', 3),
    ])
      Speech(
        id: 'sp-demo-$n',
        hostId: 'minister',
        appointmentId: 'e1',
        file: 'demo:festival-$n',
        name: name,
        number: n,
        uploadedBy: 'u-be',
        uploadedByName: 'Brahim Ould Ely',
        uploadedAt: now.subtract(Duration(hours: ago)),
      ),
  ];

  static const _paragraphs = [
    'Mesdames et Messieurs,',
    'C’est un honneur d’ouvrir avec vous cette nouvelle édition du Festival '
        'des villes anciennes. Chinguetti, Ouadane, Tichitt et Oualata ne sont '
        'pas seulement des lieux de mémoire : ce sont des villes vivantes, où '
        'des familles gardent, génération après génération, un savoir unique.',
    'Cette année, trois chantiers nous rassemblent. Le premier est la '
        'numérisation des manuscrits. Le deuxième est la formation des jeunes '
        'aux métiers du patrimoine. Le troisième est l’accueil de ceux qui '
        'viennent découvrir nos villes.',
    'Je remercie les autorités locales, les familles, les artistes et nos '
        'partenaires. Ce festival est d’abord le leur.',
    'Je déclare ouvert le Festival des villes anciennes.',
  ];

  static Future<Uint8List> pdf(String address) async {
    Future<pw.Font> font(String f) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$f.ttf'));
    final body = await font('PlusJakartaSans-400');
    final bold = await font('PlusJakartaSans-700');
    final doc = pw.Document(title: 'Discours');
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(64),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Ouverture du Festival des villes anciennes',
              style: pw.TextStyle(font: bold, fontSize: 22),
            ),
            pw.SizedBox(height: 28),
            for (final p in _paragraphs)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 16),
                child: pw.Text(
                  p,
                  style: pw.TextStyle(font: body, fontSize: 15, lineSpacing: 6),
                ),
              ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  /// A soft murmur in place of a recording: 6 seconds, WAV, mono, 8 kHz.
  static Uint8List voice() {
    const rate = 8000, length = rate * 6;
    final out = ByteData(44 + length);
    void text(int at, String s) {
      for (var i = 0; i < s.length; i++) {
        out.setUint8(at + i, s.codeUnitAt(i));
      }
    }

    text(0, 'RIFF');
    out.setUint32(4, 36 + length, Endian.little);
    text(8, 'WAVEfmt ');
    out.setUint32(16, 16, Endian.little);
    out.setUint16(20, 1, Endian.little);
    out.setUint16(22, 1, Endian.little);
    out.setUint32(24, rate, Endian.little);
    out.setUint32(28, rate, Endian.little);
    out.setUint16(32, 1, Endian.little);
    out.setUint16(34, 8, Endian.little);
    text(36, 'data');
    out.setUint32(40, length, Endian.little);
    for (var i = 0; i < length; i++) {
      final t = i / rate;
      final syllable = pow(sin(pi * 2.4 * t), 2) * (.6 + .4 * sin(1.7 * t));
      final v = sin(2 * pi * (140 + 18 * sin(2.1 * t)) * t) * syllable;
      out.setUint8(44 + i, 128 + (v * 46).round());
    }
    return out.buffer.asUint8List();
  }
}
