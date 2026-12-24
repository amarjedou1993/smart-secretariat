import 'text.dart';

/// What a sentence says of a day and an hour, and the sentence without it.
class When {
  const When(this.rest, {this.day, this.minute});

  final DateTime? day;

  /// Minutes after midnight.
  final int? minute;
  final Said rest;
}

DateTime dayOf(DateTime d, [int more = 0]) =>
    DateTime(d.year, d.month, d.day + more);
DateTime atMinute(DateTime day, int minute) =>
    DateTime(day.year, day.month, day.day, 0, minute);
int minuteOf(DateTime d) => d.hour * 60 + d.minute;

const _weekdays = [
  'dimanche',
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
];
const _months = [
  'janvier',
  'fevrier',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'aout',
  'septembre',
  'octobre',
  'novembre',
  'decembre',
];
const _lead =
    "(?:\\b(?:pour|avant|d'ici a|d'ici|des|a partir de|vers|a|de|au|du|en)\\s+)?";
const _end = "(?![a-z0-9'])";
RegExp _at(String body) => RegExp('$_lead(?<![a-z0-9])$body$_end');

typedef _Day = DateTime Function(RegExpMatch m, DateTime now);

/// How far the next [weekday] is; the same day of the week is in a week.
int _until(int weekday, DateTime now) {
  final days = (weekday - now.weekday) % 7;
  return days == 0 ? 7 : days;
}

final _afternoon = _at('(?:cet? apres.midi|cette apres.midi|ce soir)');
final List<(RegExp, _Day)> _dayRules = [
  (_at("(?:l')?apres.demain"), (_, now) => dayOf(now, 2)),
  (_at('demain(?: matin)?'), (_, now) => dayOf(now, 1)),
  (_at("(?:aujourd'hui|ce matin|la journee)"), (_, now) => dayOf(now)),
  (_afternoon, (_, now) => dayOf(now)),
  (_at('dans $numGroup jours?'), (m, now) => dayOf(now, numberOf(m[1]!))),
  (
    _at(
      '(?:le )?(?:(?:${_weekdays.join('|')}) )?(premier|1er|$numWords) '
      '(${_months.join('|')})',
    ),
    (m, now) {
      final n = m[1] == 'premier' || m[1] == '1er' ? 1 : numberOf(m[1]!);
      final month = _months.indexOf(m[2]!) + 1;
      final day = DateTime(now.year, month, n);
      return day.isBefore(dayOf(now)) ? DateTime(now.year + 1, month, n) : day;
    },
  ),
  (
    _at('(?:le |ce )?(${_weekdays.join('|')})(?: prochain)?'),
    (m, now) => dayOf(now, _until(_weekdays.indexOf(m[1]!), now)),
  ),
  (
    _at('(?:la )?semaine prochaine'),
    (_, now) => dayOf(now, _until(DateTime.monday, now)),
  ),
];

/// Minutes as people say them: « dix heures un » is the start of something
/// else.
const _past =
    '(\\d{2}|cinq|dix|quinze|vingt.cinq|vingt|trente.cinq|trente|'
    'quarante.cinq|quarante|cinquante.cinq|cinquante)';
const _half = "(?:du matin|de l'apres.midi|du soir)";
final _digits = _at('(\\d{1,2}):(\\d{2})(?: ($_half))?');
final _words = _at(
  '$numGroup ?(?:heures?|h)(?: ?$_past| (et demie?|et quart|moins le quart|'
  'moins (?:$numWords)))?(?: ($_half))?',
);
final _noon = _at('(midi|minuit)(?: (et demie?|et quart))?');

int _bit(String? words) => switch (words) {
  null => 0,
  'et demi' || 'et demie' => 30,
  'et quart' => 15,
  'moins le quart' => -15,
  _ => -numberOf(words.replaceFirst('moins ', '')),
};

/// « 3 heures » in an office is 15:00; « 3 heures du matin » is said in full.
int _officeHour(int h, String? half) {
  if (half != null) return half.contains('matin') || h >= 12 ? h : h + 12;
  return h >= 1 && h <= 6 ? h + 12 : h;
}

({int minute, RegExp what})? _hourOf(Said s) {
  var m = _digits.firstMatch(s.low);
  if (m != null) {
    return (
      minute: _officeHour(int.parse(m[1]!), m[3]) * 60 + int.parse(m[2]!),
      what: _digits,
    );
  }
  m = _words.firstMatch(s.low);
  if (m != null) {
    final minutes = m[2] == null ? _bit(m[3]) : numberOf(m[2]!);
    return (
      minute: _officeHour(numberOf(m[1]!), m[4]) * 60 + minutes,
      what: _words,
    );
  }
  m = _noon.firstMatch(s.low);
  if (m != null) {
    return (minute: (m[1] == 'midi' ? 720 : 0) + _bit(m[2]), what: _noon);
  }
  return null;
}

final _soon = _at(
  "dans (?:(une demi.heure|un quart d'heure)|$numGroup ?(heures?|minutes?|h|min))",
);

When whenOf(Said s, DateTime now) {
  final soon = _soon.firstMatch(s.low);
  if (soon != null) {
    final n = soon[1] != null
        ? (soon[1]!.contains('demi') ? 30 : 15)
        : numberOf(soon[2]!) * (soon[3]!.startsWith('h') ? 60 : 1);
    final then = now.add(Duration(minutes: n));
    return When(s.without(_soon), day: dayOf(then), minute: minuteOf(then));
  }
  var rest = s;
  DateTime? day;
  int? minute;
  var after = false;
  for (final (what, read) in _dayRules) {
    final found = what.firstMatch(rest.low);
    if (found == null) continue;
    day = read(found, now);
    after = identical(what, _afternoon);
    rest = rest.without(what);
    break;
  }
  final hour = _hourOf(rest);
  if (hour != null && hour.minute >= 0 && hour.minute < 1440) {
    minute = after && hour.minute < 720 ? hour.minute + 720 : hour.minute;
    rest = rest.without(hour.what);
  }
  return When(rest, day: day, minute: minute);
}

final List<(String, int Function(RegExpMatch m))> _spans = [
  ('une? demi.heure', (_) => 30),
  ("un quart d'heure", (_) => 15),
  ("trois quarts d'heure", (_) => 45),
  (
    '$numGroup ?(?:heures?|h)(?: ?(?:(et demie?)|$_past))?',
    (m) =>
        numberOf(m[1]!) * 60 +
        (m[2] != null
            ? 30
            : m[3] != null
            ? numberOf(m[3]!)
            : 0),
  ),
  ('$numGroup ?(?:minutes?|min)', (m) => numberOf(m[1]!)),
];

/// « pendant une heure », « d'une demi-heure »: a length of [most] minutes at
/// most, after one of [before]. The last one said: « le rendez-vous de 14
/// heures, de 30 minutes ».
({int? minutes, Said rest}) lasting(Said s, String before, {int most = 240}) {
  ({int at, int to, int minutes})? last;
  for (final (words, read) in _spans) {
    final what = RegExp('(?<![a-z0-9])(?:$before)\\s*$words$_end');
    for (final m in what.allMatches(s.low)) {
      final minutes = read(m);
      if (minutes <= most && (last == null || m.start > last.at)) {
        last = (at: m.start, to: m.end, minutes: minutes);
      }
    }
  }
  return last == null
      ? (minutes: null, rest: s)
      : (minutes: last.minutes, rest: s.cut(last.at, last.to));
}
