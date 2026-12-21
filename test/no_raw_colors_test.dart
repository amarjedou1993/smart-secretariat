import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// « Ivoire & encre » is one design system: every colour comes from the
/// scheme (lib/core/theme/scheme.dart) through Palette, so the night mode
/// and the later look settings reach every screen. A raw colour in a screen
/// would stay the same in both looks, so it is refused here.
void main() {
  test('screens use Palette, never a raw colour', () {
    final raw = RegExp(r'Color\(0x|Color\.fromARGB|Color\.fromRGBO');
    // Neutral constants: transparent, and black / white for photo shades.
    final named = RegExp(r'Colors\.(?!transparent\b|black\b|white\b)\w+');
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(r'\', '/');
      if (path.startsWith('lib/core/theme/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        if (raw.hasMatch(line) || named.hasMatch(line)) {
          offenders.add('$path:${i + 1}: ${line.trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
