import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';

import '../data/models.dart';
import 'admin.dart';
import 'reception.dart';

/// Protocol extras: the Hijri date, the protocol calendar (Mauritanian
/// holidays, national days of partner countries, days the ministry marks)
/// and the Friday prayer kept free in every agenda. One switchable module.

/// A date on the Hijri calendar.
typedef HijriDate = ({int year, int month, int day});

/// The Hijri date of [date] (Umm al-Qura tables), moved by [adjust] days
/// to follow the moon sighting announced in Mauritania.
HijriDate hijriOf(DateTime date, {int adjust = 0}) {
  final d = DateTime(date.year, date.month, date.day + adjust);
  final h = HijriCalendar.fromDate(d);
  return (year: h.hYear, month: h.hMonth, day: h.hDay);
}

/// The Gregorian day of a Hijri date, with the same [adjust] as [hijriOf].
DateTime gregorianOf(int year, int month, int day, {int adjust = 0}) {
  final g = HijriCalendar().hijriToGregorian(year, month, day);
  return DateTime(g.year, g.month, g.day - adjust);
}

const hijriMonthsFr = [
  'Mouharram',
  'Safar',
  'Rabii al-Awwal',
  'Rabii al-Akhir',
  'Joumada al-Oula',
  'Joumada al-Akhira',
  'Rajab',
  'Chaabane',
  'Ramadan',
  'Chawwal',
  'Dhou al-Qiida',
  'Dhou al-Hijja',
];

const hijriMonthsAr = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

/// "29 Joumada al-Akhira 1448" or "29 جمادى الآخرة 1448 هـ" (Western
/// digits, as everywhere in the app).
String hijriLabel(HijriDate h, {required bool ar, bool year = true}) {
  final month = (ar ? hijriMonthsAr : hijriMonthsFr)[h.month - 1];
  if (!year) return '${h.day} $month';
  return ar ? '${h.day} $month ${h.year} هـ' : '${h.day} $month ${h.year}';
}

/// A protocol date falling on a given day.
typedef ProtocolEvent = ({ProtocolDay day, DateTime date});

/// The protocol dates on [date].
List<ProtocolEvent> protocolOn(
  DateTime date,
  List<ProtocolDay> calendar, {
  int adjust = 0,
}) {
  final h = hijriOf(date, adjust: adjust);
  final day = DateTime(date.year, date.month, date.day);
  final list = [
    for (final p in calendar)
      if (p.hijri
          ? (p.month == h.month && p.day == h.day)
          : (p.month == date.month && p.day == date.day))
        (day: p, date: day),
  ];
  list.sort((a, b) => a.day.kind.index.compareTo(b.day.kind.index));
  return list;
}

/// The protocol dates from [from] for [days] days, by date.
List<ProtocolEvent> protocolBetween(
  DateTime from,
  int days,
  List<ProtocolDay> calendar, {
  int adjust = 0,
}) => [
  for (var i = 0; i < days; i++)
    ...protocolOn(
      DateTime(from.year, from.month, from.day + i),
      calendar,
      adjust: adjust,
    ),
];

/// The next time [d] falls, today included.
DateTime nextProtocolDate(ProtocolDay d, DateTime today, {int adjust = 0}) {
  if (d.hijri) {
    final h = hijriOf(today, adjust: adjust);
    for (final y in [h.year, h.year + 1]) {
      final g = gregorianOf(y, d.month, d.day, adjust: adjust);
      if (!g.isBefore(today)) return g;
    }
    return today;
  }
  final g = DateTime(today.year, d.month, d.day);
  return g.isBefore(today) ? DateTime(today.year + 1, d.month, d.day) : g;
}

/// The Friday prayer on [day], or null on other days.
({DateTime start, DateTime end})? fridayPrayer(DateTime day, AppSettings s) {
  if (day.weekday != DateTime.friday) return null;
  final base = DateTime(day.year, day.month, day.day);
  return (
    start: base.add(Duration(minutes: s.prayerStart)),
    end: base.add(Duration(minutes: s.prayerEnd)),
  );
}

/// True when [start]..[start]+[minutes] overlaps the Friday prayer.
bool clashesWithPrayer(DateTime start, int minutes, AppSettings s) {
  final p = fridayPrayer(start, s);
  if (p == null) return false;
  final end = start.add(Duration(minutes: minutes));
  return start.isBefore(p.end) && end.isAfter(p.start);
}

/// The calendar in use: the super-admin's, or the built-in one.
List<ProtocolDay> protocolCalendar(AppSettings s) =>
    s.protocolDays ?? builtInProtocolDays;

/// Is the protocol module on?
final protocolOnProvider = Provider<bool>(
  (ref) => ref.watch(moduleOnProvider(AppModule.protocol)),
);

/// Today's Hijri date, or null when the module is off.
final hijriTodayProvider = Provider<HijriDate?>((ref) {
  if (!ref.watch(protocolOnProvider)) return null;
  final now = ref.watch(minuteProvider);
  return hijriOf(now, adjust: ref.watch(settingsProvider).hijriAdjust);
});

/// The Hijri date of [day], or null when the module is off.
final hijriOfDayProvider = Provider.family<HijriDate?, DateTime>((ref, day) {
  if (!ref.watch(protocolOnProvider)) return null;
  return hijriOf(day, adjust: ref.watch(settingsProvider).hijriAdjust);
});

/// The protocol dates of [day] (empty when the module is off).
final protocolOfDayProvider = Provider.family<List<ProtocolEvent>, DateTime>((
  ref,
  day,
) {
  if (!ref.watch(protocolOnProvider)) return const [];
  final s = ref.watch(settingsProvider);
  return protocolOn(day, protocolCalendar(s), adjust: s.hijriAdjust);
});

/// Today and the next 7 days (the brief: time to send congratulations).
final protocolWeekProvider = Provider<List<ProtocolEvent>>((ref) {
  if (!ref.watch(protocolOnProvider)) return const [];
  final now = ref.watch(minuteProvider);
  final s = ref.watch(settingsProvider);
  return protocolBetween(now, 8, protocolCalendar(s), adjust: s.hijriAdjust);
});

/// The Friday prayer of [day] when the module is on.
final prayerOfDayProvider =
    Provider.family<({DateTime start, DateTime end})?, DateTime>((ref, day) {
      if (!ref.watch(protocolOnProvider)) return null;
      return fridayPrayer(day, ref.watch(settingsProvider));
    });

ProtocolDay _g(
  String id,
  ProtocolKind kind,
  String fr,
  String ar,
  int month,
  int day,
) => ProtocolDay(
  id: id,
  kind: kind,
  nameFr: fr,
  nameAr: ar,
  month: month,
  day: day,
);

ProtocolDay _h(
  String id,
  ProtocolKind kind,
  String fr,
  String ar,
  int m,
  int d,
) => ProtocolDay(
  id: id,
  kind: kind,
  nameFr: fr,
  nameAr: ar,
  month: m,
  day: d,
  hijri: true,
);

const _hol = ProtocolKind.holiday;
const _nat = ProtocolKind.nationalDay;
const _obs = ProtocolKind.observance;

/// The calendar the ministry starts with. The protocol service checks it
/// and edits it in Réglages › Calendrier protocolaire.
final builtInProtocolDays = <ProtocolDay>[
  // Public holidays in Mauritania.
  _g('mr-new-year', _hol, 'Nouvel An', 'رأس السنة الميلادية', 1, 1),
  _g('mr-labour', _hol, 'Fête du Travail', 'عيد العمال', 5, 1),
  _g('mr-africa', _hol, "Journée de l'Afrique", 'يوم إفريقيا', 5, 25),
  _g(
    'mr-independence',
    _hol,
    "Fête de l'Indépendance",
    'عيد الاستقلال الوطني',
    11,
    28,
  ),
  _h('mr-hijri-year', _hol, "Nouvel An de l'Hégire", 'رأس السنة الهجرية', 1, 1),
  _h('mr-mawlid', _hol, 'Mawlid', 'المولد النبوي الشريف', 3, 12),
  _h('mr-fitr', _hol, 'Aïd el-Fitr', 'عيد الفطر', 10, 1),
  _h('mr-adha', _hol, 'Aïd el-Adha', 'عيد الأضحى', 12, 10),
  _h('mr-ramadan', _obs, 'Début du Ramadan', 'بداية شهر رمضان', 9, 1),
  // Days a ministry of culture marks.
  _g(
    'obs-francophonie',
    _obs,
    'Journée de la Francophonie',
    'اليوم الدولي للفرنكوفونية',
    3,
    20,
  ),
  _g(
    'obs-monuments',
    _obs,
    'Journée des monuments et des sites',
    'اليوم العالمي للتراث',
    4,
    18,
  ),
  _g(
    'obs-book',
    _obs,
    'Journée mondiale du livre',
    'اليوم العالمي للكتاب',
    4,
    23,
  ),
  _g(
    'obs-museums',
    _obs,
    'Journée internationale des musées',
    'اليوم الدولي للمتاحف',
    5,
    18,
  ),
  _g(
    'obs-arabic',
    _obs,
    'Journée mondiale de la langue arabe',
    'اليوم العالمي للغة العربية',
    12,
    18,
  ),
  // National days of partner countries.
  _g('nd-dz', _nat, 'Algérie', 'الجزائر', 11, 1),
  _g('nd-ma', _nat, 'Maroc', 'المغرب', 7, 30),
  _g('nd-tn', _nat, 'Tunisie', 'تونس', 3, 20),
  _g('nd-ly', _nat, 'Libye', 'ليبيا', 12, 24),
  _g('nd-eg', _nat, 'Égypte', 'مصر', 7, 23),
  _g('nd-sa', _nat, 'Arabie saoudite', 'المملكة العربية السعودية', 9, 23),
  _g('nd-ae', _nat, 'Émirats arabes unis', 'الإمارات العربية المتحدة', 12, 2),
  _g('nd-qa', _nat, 'Qatar', 'قطر', 12, 18),
  _g('nd-kw', _nat, 'Koweït', 'الكويت', 2, 25),
  _g('nd-om', _nat, 'Oman', 'سلطنة عُمان', 11, 20),
  _g('nd-bh', _nat, 'Bahreïn', 'البحرين', 12, 16),
  _g('nd-jo', _nat, 'Jordanie', 'الأردن', 5, 25),
  _g('nd-ps', _nat, 'Palestine', 'فلسطين', 11, 15),
  _g('nd-lb', _nat, 'Liban', 'لبنان', 11, 22),
  _g('nd-iq', _nat, 'Irak', 'العراق', 10, 3),
  _g('nd-sd', _nat, 'Soudan', 'السودان', 1, 1),
  _g('nd-ye', _nat, 'Yémen', 'اليمن', 5, 22),
  _g('nd-sn', _nat, 'Sénégal', 'السنغال', 4, 4),
  _g('nd-ml', _nat, 'Mali', 'مالي', 9, 22),
  _g('nd-gm', _nat, 'Gambie', 'غامبيا', 2, 18),
  _g('nd-ci', _nat, "Côte d'Ivoire", 'كوت ديفوار', 8, 7),
  _g('nd-ng', _nat, 'Nigeria', 'نيجيريا', 10, 1),
  _g('nd-ne', _nat, 'Niger', 'النيجر', 12, 18),
  _g('nd-bf', _nat, 'Burkina Faso', 'بوركينا فاسو', 12, 11),
  _g('nd-gh', _nat, 'Ghana', 'غانا', 3, 6),
  _g('nd-cm', _nat, 'Cameroun', 'الكاميرون', 5, 20),
  _g('nd-ga', _nat, 'Gabon', 'الغابون', 8, 17),
  _g('nd-za', _nat, 'Afrique du Sud', 'جنوب إفريقيا', 4, 27),
  _g('nd-fr', _nat, 'France', 'فرنسا', 7, 14),
  _g('nd-es', _nat, 'Espagne', 'إسبانيا', 10, 12),
  _g('nd-de', _nat, 'Allemagne', 'ألمانيا', 10, 3),
  _g('nd-it', _nat, 'Italie', 'إيطاليا', 6, 2),
  _g('nd-us', _nat, 'États-Unis', 'الولايات المتحدة الأمريكية', 7, 4),
  _g('nd-cn', _nat, 'Chine', 'الصين', 10, 1),
  _g('nd-ru', _nat, 'Russie', 'روسيا', 6, 12),
  _g('nd-jp', _nat, 'Japon', 'اليابان', 2, 23),
  _g('nd-kr', _nat, 'Corée du Sud', 'كوريا الجنوبية', 10, 3),
  _g('nd-tr', _nat, 'Turquie', 'تركيا', 10, 29),
  _g('nd-ir', _nat, 'Iran', 'إيران', 2, 11),
  _g('nd-in', _nat, 'Inde', 'الهند', 1, 26),
  _g('nd-pk', _nat, 'Pakistan', 'باكستان', 3, 23),
  _g('nd-id', _nat, 'Indonésie', 'إندونيسيا', 8, 17),
  _g('nd-br', _nat, 'Brésil', 'البرازيل', 9, 7),
  _g('nd-cu', _nat, 'Cuba', 'كوبا', 1, 1),
  _g('nd-eu', _nat, 'Union européenne', 'الاتحاد الأوروبي', 5, 9),
];

/// "Mercredi 9 décembre · 29 Joumada al-Akhira 1448", or [date] alone when
/// the module is off ([h] null).
/// The Hijri part never breaks inside: when the line is too short it moves
/// to the next line whole (« 29 جمادى الآخرة 1448 هـ », not « … 1448 » then
/// « هـ » alone).
String withHijri(String date, HijriDate? h, {required bool ar}) => h == null
    ? date
    : '$date · ${hijriLabel(h, ar: ar).replaceAll(' ', '\u00A0')}';
