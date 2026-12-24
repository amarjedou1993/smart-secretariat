import 'dart:math' as math;

/// A spoken French sentence, in two forms of the same length: as heard, to be
/// shown and written down, and folded (no accent, no capital), to be
/// understood.
class Said {
  const Said(this.raw, this.low);

  factory Said.of(String text) {
    final raw = text
        .replaceAll(RegExp('[’‘ʼ`]'), "'")
        .replaceAll(RegExp('[\\s\u00a0\u202f]+'), ' ')
        .replaceAll('œ', 'oe')
        .replaceAll('Œ', 'Oe')
        .replaceAll(RegExp(r'[.!?…,;]+(?=\s|$)'), ' ')
        .replaceAll(RegExp(' +'), ' ')
        .trim();
    final low = foldSpoken(raw);
    // A letter outside French could fold to two: then both are the folded one.
    return low.length == raw.length ? Said(raw, low) : Said(low, low);
  }

  final String raw;
  final String low;

  Said part(int from, [int? to]) =>
      Said(raw.substring(from, to), low.substring(from, to))._trimmed();

  Said _trimmed() {
    final end = low.trimRight().length;
    final start = math.min(end, low.length - low.trimLeft().length);
    return Said(raw.substring(start, end), low.substring(start, end));
  }

  /// Takes the first match of [what] out; the rest closes up.
  Said without(RegExp what) {
    final m = what.firstMatch(low);
    return m == null ? this : cut(m.start, m.end);
  }

  Said cut(int from, int to) {
    final before = part(0, from);
    final after = part(to);
    return Said(
      '${before.raw} ${after.raw}',
      '${before.low} ${after.low}',
    )._trimmed();
  }
}

/// Lower case, without the accents.
String foldSpoken(String s) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüÿý';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final b = StringBuffer();
  for (final ch
      in s.toLowerCase().replaceAll(RegExp('[\u0300-\u036f]'), '').split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

const _units = [
  '',
  'une?',
  'deux',
  'trois',
  'quatre',
  'cinq',
  'six',
  'sept',
  'huit',
  'neuf',
  'dix',
  'onze',
  'douze',
  'treize',
  'quatorze',
  'quinze',
  'seize',
  'dix.sept',
  'dix.huit',
  'dix.neuf',
];
const _tens = ['', '', 'vingt', 'trente', 'quarante', 'cinquante'];

/// Every number a clock or a calendar needs.
final Map<int, String> _numbers = {
  for (var n = 59; n > 0; n--)
    n: n < 20
        ? _units[n]
        : switch (n % 10) {
            0 => _tens[n ~/ 10],
            1 => '${_tens[n ~/ 10]}.et.une?',
            final unit => '${_tens[n ~/ 10]}.${_units[unit]}',
          },
};

/// The words of a number, the longest first, without a group around them.
final String numWords =
    '\\d{1,2}|${(_numbers.values.toList()..sort((a, b) => b.length - a.length)).join('|')}';

/// A number in digits or in words, as one group.
final String numGroup = '($numWords)';

int numberOf(String word) =>
    int.tryParse(word) ??
    _numbers.entries
        .where((e) => RegExp('^${e.value}\$').hasMatch(word))
        .firstOrNull
        ?.key ??
    0;

final _small =
    ('le la les l un une du de des d a au aux et en the mon ma mes notre nos '
            'son sa ses ce cet cette '
            'monsieur madame mademoiselle messieurs mesdames m mr mme maitre '
            'docteur dr '
            'ould wold ouldou mint ment ben bent bint el al chez avec pour '
            'dans qui est se svp merci')
        .split(' ')
        .toSet();

/// Feminine and plural forms of functions, said one way.
final _forms = [
  (RegExp(r'^directrices?$|^directeurs$'), 'directeur'),
  (RegExp(r'^conseill?eres?$|^conseillers$'), 'conseiller'),
  (RegExp(r'^cheff?es?$'), 'chef'),
  (RegExp(r'^charg?ees?$|^charges$'), 'charge'),
  (RegExp(r'^adjointe?s?$'), 'adjoint'),
  (RegExp(r'^inspectrices?$|^inspecteurs$'), 'inspecteur'),
  (RegExp(r'^conservatrices?$'), 'conservateur'),
  (RegExp(r'^ambassadrices?$'), 'ambassadeur'),
  (RegExp(r'^presidentes?$'), 'president'),
  (RegExp(r'^secretaires$'), 'secretaire'),
  (RegExp(r'^generale?s?$|^generaux$'), 'general'),
  (RegExp(r'^nationales?$|^nationaux$'), 'national'),
];

/// What carries meaning in a name or a function.
List<String> keyWords(String text) => [
  for (final w in foldSpoken(
    text,
  ).replaceAll('œ', 'oe').split(RegExp('[^a-z0-9\u0600-\u06ff]+')))
    if (w.isNotEmpty && !_small.contains(w))
      _forms.where((f) => f.$1.hasMatch(w)).firstOrNull?.$2 ??
          (w.length > 4 ? w.replaceFirst(RegExp(r'[sx]$'), '') : w),
];

/// As it sounds: « Mohammed » and « Mohamed », « Cheikh » and « Cheick » are
/// one.
String _sound(String w) => w
    .replaceAll('ph', 'f')
    .replaceAll(RegExp('ch|sh|sch'), 'S')
    .replaceAll(RegExp('ou|w'), 'u')
    .replaceAll(RegExp(r'ai|ei|ay|ey|e[tr]$'), 'e')
    .replaceAll(RegExp('au|eau'), 'o')
    .replaceAll(RegExp('y|j'), 'i')
    .replaceAll(RegExp('kh|gh|ck|qu?|c(?![eiy])'), 'k')
    .replaceAll(RegExp('c|z'), 's')
    .replaceAll('h', '')
    .replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);

int _distance(String a, String b) {
  var row = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      next.add(
        [
          row[j] + 1,
          next[j - 1] + 1,
          row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
        ].reduce(math.min),
      );
    }
    row = next;
  }
  return row[b.length];
}

/// 1: the same word; 0: nothing alike.
double alike(String a, String b) {
  if (a == b) return 1;
  // A number or a short word is right or wrong.
  if (RegExp(r'\d').hasMatch(a + b) || math.min(a.length, b.length) < 3) {
    return 0;
  }
  final x = _sound(a), y = _sound(b);
  if (x == y) return 0.97;
  final longest = math.max(x.length, y.length);
  return math.max(0, 1 - _distance(x, y) / longest) * 0.95;
}

class Found<T> {
  const Found(this.items, {required this.sure});

  final List<T> items;

  /// Heard well enough to act without a second look.
  final bool sure;
}

/// Whom or what [slot] names among [items]. [fields] gives the ways to name
/// one: a name, a function… Several when they cannot be told apart.
Found<T> findSpoken<T>(
  String slot,
  Iterable<T> items,
  List<String?> Function(T item) fields,
) {
  final asked = keyWords(slot);
  if (asked.isEmpty) return const Found([], sure: false);
  const enough = 0.66;
  final scored = <({T item, double close, double whole})>[];
  for (final item in items) {
    final ways = [
      for (final f in fields(item))
        if (f != null && f.isNotEmpty) keyWords(f),
    ];
    final best = [
      for (final w in asked)
        ways.expand((x) => x).fold(0.0, (m, x) => math.max(m, alike(w, x))),
    ];
    // One word that fits nothing: it is someone else.
    if (best.any((b) => b < enough)) continue;
    scored.add((
      item: item,
      close: best.reduce((a, b) => a + b) / asked.length,
      // « Directeur des Arts » is the whole function of one, a part of
      // another's.
      whole: ways
          .where((way) => way.isNotEmpty)
          .map(
            (way) =>
                way
                    .where((x) => asked.any((w) => alike(w, x) >= enough))
                    .length /
                way.length,
          )
          .fold(0, math.max),
    ));
  }
  final best = scored.fold(0.0, (m, s) => math.max(m, s.close));
  var left = scored.where((s) => s.close > best - 0.09).toList();
  final full = left.where((s) => s.whole == 1).toList();
  if (left.length > 1 && full.isNotEmpty) left = full;
  return Found([
    for (final s in left) s.item,
  ], sure: left.length == 1 && best >= 0.9);
}
