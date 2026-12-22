import type { AppSettings } from './models';
import { addDays, gregorianOf, hijriOf, sameDay, startOfDay } from '../lib/time';

/** Public holiday, a country's national day, or a day the ministry marks. */
export const protocolKinds = ['holiday', 'nationalDay', 'observance'] as const;
export type ProtocolKind = (typeof protocolKinds)[number];

/** One yearly date, on the Gregorian or the Hijri calendar. */
export interface ProtocolDay {
  id: string;
  kind: ProtocolKind;
  /** The holiday or the day's name; for a national day, the country. */
  nameFr: string;
  nameAr: string;
  month: number;
  day: number;
  hijri: boolean;
}
export interface ProtocolEvent {
  day: ProtocolDay;
  date: Date;
}

const g = (id: string, kind: ProtocolKind, nameFr: string, nameAr: string, month: number, day: number): ProtocolDay => ({
  id,
  kind,
  nameFr,
  nameAr,
  month,
  day,
  hijri: false,
});
const h = (...a: Parameters<typeof g>): ProtocolDay => ({ ...g(...a), hijri: true });

/** The calendar a ministry starts with; the super-admin edits it. */
export const builtInProtocolDays: ProtocolDay[] = [
  g('mr-new-year', 'holiday', 'Nouvel An', 'رأس السنة الميلادية', 1, 1),
  g('mr-labour', 'holiday', 'Fête du Travail', 'عيد العمال', 5, 1),
  g('mr-africa', 'holiday', "Journée de l'Afrique", 'يوم إفريقيا', 5, 25),
  g('mr-independence', 'holiday', "Fête de l'Indépendance", 'عيد الاستقلال الوطني', 11, 28),
  h('mr-hijri-year', 'holiday', "Nouvel An de l'Hégire", 'رأس السنة الهجرية', 1, 1),
  h('mr-mawlid', 'holiday', 'Mawlid', 'المولد النبوي الشريف', 3, 12),
  h('mr-fitr', 'holiday', 'Aïd el-Fitr', 'عيد الفطر', 10, 1),
  h('mr-adha', 'holiday', 'Aïd el-Adha', 'عيد الأضحى', 12, 10),
  h('mr-ramadan', 'observance', 'Début du Ramadan', 'بداية شهر رمضان', 9, 1),
  g('obs-francophonie', 'observance', 'Journée de la Francophonie', 'اليوم الدولي للفرنكوفونية', 3, 20),
  g('obs-monuments', 'observance', 'Journée des monuments et des sites', 'اليوم العالمي للتراث', 4, 18),
  g('obs-book', 'observance', 'Journée mondiale du livre', 'اليوم العالمي للكتاب', 4, 23),
  g('obs-museums', 'observance', 'Journée internationale des musées', 'اليوم الدولي للمتاحف', 5, 18),
  g('obs-arabic', 'observance', 'Journée mondiale de la langue arabe', 'اليوم العالمي للغة العربية', 12, 18),
  g('nd-dz', 'nationalDay', 'Algérie', 'الجزائر', 11, 1),
  g('nd-ma', 'nationalDay', 'Maroc', 'المغرب', 7, 30),
  g('nd-tn', 'nationalDay', 'Tunisie', 'تونس', 3, 20),
  g('nd-ly', 'nationalDay', 'Libye', 'ليبيا', 12, 24),
  g('nd-eg', 'nationalDay', 'Égypte', 'مصر', 7, 23),
  g('nd-sa', 'nationalDay', 'Arabie saoudite', 'المملكة العربية السعودية', 9, 23),
  g('nd-ae', 'nationalDay', 'Émirats arabes unis', 'الإمارات العربية المتحدة', 12, 2),
  g('nd-qa', 'nationalDay', 'Qatar', 'قطر', 12, 18),
  g('nd-kw', 'nationalDay', 'Koweït', 'الكويت', 2, 25),
  g('nd-om', 'nationalDay', 'Oman', 'سلطنة عُمان', 11, 20),
  g('nd-bh', 'nationalDay', 'Bahreïn', 'البحرين', 12, 16),
  g('nd-jo', 'nationalDay', 'Jordanie', 'الأردن', 5, 25),
  g('nd-ps', 'nationalDay', 'Palestine', 'فلسطين', 11, 15),
  g('nd-lb', 'nationalDay', 'Liban', 'لبنان', 11, 22),
  g('nd-iq', 'nationalDay', 'Irak', 'العراق', 10, 3),
  g('nd-sd', 'nationalDay', 'Soudan', 'السودان', 1, 1),
  g('nd-ye', 'nationalDay', 'Yémen', 'اليمن', 5, 22),
  g('nd-sn', 'nationalDay', 'Sénégal', 'السنغال', 4, 4),
  g('nd-ml', 'nationalDay', 'Mali', 'مالي', 9, 22),
  g('nd-gm', 'nationalDay', 'Gambie', 'غامبيا', 2, 18),
  g('nd-ci', 'nationalDay', "Côte d'Ivoire", 'كوت ديفوار', 8, 7),
  g('nd-ng', 'nationalDay', 'Nigeria', 'نيجيريا', 10, 1),
  g('nd-ne', 'nationalDay', 'Niger', 'النيجر', 12, 18),
  g('nd-bf', 'nationalDay', 'Burkina Faso', 'بوركينا فاسو', 12, 11),
  g('nd-gh', 'nationalDay', 'Ghana', 'غانا', 3, 6),
  g('nd-cm', 'nationalDay', 'Cameroun', 'الكاميرون', 5, 20),
  g('nd-ga', 'nationalDay', 'Gabon', 'الغابون', 8, 17),
  g('nd-za', 'nationalDay', 'Afrique du Sud', 'جنوب إفريقيا', 4, 27),
  g('nd-fr', 'nationalDay', 'France', 'فرنسا', 7, 14),
  g('nd-es', 'nationalDay', 'Espagne', 'إسبانيا', 10, 12),
  g('nd-de', 'nationalDay', 'Allemagne', 'ألمانيا', 10, 3),
  g('nd-it', 'nationalDay', 'Italie', 'إيطاليا', 6, 2),
  g('nd-us', 'nationalDay', 'États-Unis', 'الولايات المتحدة الأمريكية', 7, 4),
  g('nd-cn', 'nationalDay', 'Chine', 'الصين', 10, 1),
  g('nd-ru', 'nationalDay', 'Russie', 'روسيا', 6, 12),
  g('nd-jp', 'nationalDay', 'Japon', 'اليابان', 2, 23),
  g('nd-kr', 'nationalDay', 'Corée du Sud', 'كوريا الجنوبية', 10, 3),
  g('nd-tr', 'nationalDay', 'Turquie', 'تركيا', 10, 29),
  g('nd-ir', 'nationalDay', 'Iran', 'إيران', 2, 11),
  g('nd-in', 'nationalDay', 'Inde', 'الهند', 1, 26),
  g('nd-pk', 'nationalDay', 'Pakistan', 'باكستان', 3, 23),
  g('nd-id', 'nationalDay', 'Indonésie', 'إندونيسيا', 8, 17),
  g('nd-br', 'nationalDay', 'Brésil', 'البرازيل', 9, 7),
  g('nd-cu', 'nationalDay', 'Cuba', 'كوبا', 1, 1),
  g('nd-eu', 'nationalDay', 'Union européenne', 'الاتحاد الأوروبي', 5, 9),
];

/** In use here: the super-admin's calendar, or the built-in one. */
export const protocolCalendar = (s: AppSettings) => s.protocolDays ?? builtInProtocolDays;
const isOn = (s: AppSettings) => !s.modulesOff.includes('protocol');

export function protocolOn(date: Date, s: AppSettings): ProtocolEvent[] {
  if (!isOn(s)) return [];
  const moon = hijriOf(date, s.hijriAdjust);
  return protocolCalendar(s)
    .filter((p) =>
      p.hijri
        ? p.month === moon.month && p.day === moon.day
        : p.month === date.getMonth() + 1 && p.day === date.getDate(),
    )
    .map((day) => ({ day, date: startOfDay(date) }))
    .sort((a, b) => protocolKinds.indexOf(a.day.kind) - protocolKinds.indexOf(b.day.kind));
}

export const protocolBetween = (from: Date, days: number, s: AppSettings) =>
  Array.from({ length: days }, (_, i) => protocolOn(addDays(from, i), s)).flat();

/** Its next occurrence, today included. */
export function nextDate(p: ProtocolDay, today: Date, adjust: number): Date {
  const day = startOfDay(today);
  if (p.hijri) {
    const { year } = hijriOf(day, adjust);
    const now = gregorianOf(year, p.month, p.day, adjust);
    return now >= day ? now : gregorianOf(year + 1, p.month, p.day, adjust);
  }
  const now = new Date(day.getFullYear(), p.month - 1, p.day);
  return now >= day || sameDay(now, day) ? now : new Date(day.getFullYear() + 1, p.month - 1, p.day);
}
