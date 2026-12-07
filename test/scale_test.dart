import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/theme/tokens.dart';

/// Keeps the type and spacing scale strict: an odd size anywhere in lib/
/// fails here, with the file and line.
void main() {
  const gaps = {0, 4, 8, 12, 16, 20, 24, 32, 40, 64};
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      // Printed documents (*_pdf.dart) are laid out in print points.
      .where(
        (f) =>
            f.path.endsWith('.dart') &&
            !f.path.contains('/theme/') &&
            !f.path.endsWith('_pdf.dart'),
      );

  List<String> offenders(RegExp re, bool Function(double) ok) => [
    for (final f in files)
      for (final (i, line) in f.readAsLinesSync().indexed)
        for (final m in re.allMatches(line))
          if (!ok(double.parse(m.group(1)!))) '${f.path}:${i + 1}  ${m[0]}',
  ];

  test('font sizes are on the type scale', () {
    expect(
      offenders(RegExp(r'fontSize: (\d+(?:\.\d+)?)'), typeScale.contains),
      isEmpty,
    );
  });

  test('gaps and paddings are on the spacing scale', () {
    bool onScale(double v) => v > 64 || gaps.contains(v);
    expect(
      offenders(
        RegExp(r'SizedBox\((?:height|width): (\d+(?:\.\d+)?)\)'),
        onScale,
      ),
      isEmpty,
    );
    expect(
      offenders(
        RegExp(r'EdgeInsets\.all\((\d+(?:\.\d+)?)\)'),
        (v) => v < 4 || onScale(v), // rings of 1-2 px are borders
      ),
      isEmpty,
    );
  });
}
