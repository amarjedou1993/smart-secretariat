import type { AppSettings } from '../data/models';

export const minute = 60_000;

export const startOfDay = (d: Date) =>
  new Date(d.getFullYear(), d.getMonth(), d.getDate());
/** Calendar days, not 24-hour blocks, so a clock change cannot shift them. */
export const addDays = (d: Date, n: number) =>
  new Date(d.getFullYear(), d.getMonth(), d.getDate() + n, d.getHours(), d.getMinutes());
export const addMinutes = (d: Date, n: number) => new Date(d.getTime() + n * minute);
export const sameDay = (a: Date, b: Date) =>
  startOfDay(a).getTime() === startOfDay(b).getTime();
export const mondayOf = (d: Date) => addDays(startOfDay(d), -((d.getDay() + 6) % 7));
/** The Monday on or before the first of the month: 6 weeks fill the grid. */
export const monthGridStart = (d: Date) =>
  mondayOf(new Date(d.getFullYear(), d.getMonth(), 1));
export const minuteOfDay = (d: Date) => d.getHours() * 60 + d.getMinutes();
export const atMinute = (day: Date, m: number) =>
  new Date(day.getFullYear(), day.getMonth(), day.getDate(), 0, m);

/** For <input type="date"> and <input type="time">, in local time. */
const two = (n: number) => String(n).padStart(2, '0');
export const dateValue = (d: Date) =>
  `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())}`;
export const timeValue = (d: Date) => `${two(d.getHours())}:${two(d.getMinutes())}`;
export function fromValues(date: string, time: string): Date | null {
  const m = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/.exec(`${date}T${time}`);
  return m ? new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5]) : null;
}

/** The next hour or half hour, inside office hours. */
export function nextSlot(now: Date): Date {
  const m = Math.ceil((minuteOfDay(now) + 1) / 30) * 30;
  if (m >= 18 * 60) return atMinute(addDays(now, 1), 9 * 60);
  return atMinute(now, Math.max(m, 8 * 60));
}

/** The dates of a repeated appointment; « daily » skips the weekend. */
export function repeatDates(
  start: Date,
  every: 'none' | 'daily' | 'weekly',
  times: number,
): Date[] {
  if (every === 'none') return [start];
  const out = [start];
  let at = start;
  while (out.length < times) {
    do at = addDays(at, every === 'weekly' ? 7 : 1);
    while (every === 'daily' && (at.getDay() === 0 || at.getDay() === 6));
    out.push(at);
  }
  return out;
}

const hijriMonths = {
  fr: ['Mouharram', 'Safar', 'Rabii al-Awwal', 'Rabii al-Akhir', 'Joumada al-Oula', 'Joumada al-Akhira', 'Rajab', 'Chaabane', 'Ramadan', 'Chawwal', 'Dhou al-Qiida', 'Dhou al-Hijja'],
  ar: ['محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'],
};
const hijriFormat = new Intl.DateTimeFormat('en-u-ca-islamic-umalqura-nu-latn', {
  day: 'numeric',
  month: 'numeric',
  year: 'numeric',
});

/** « 12 Rajab 1448 », moved by [adjust] days to follow the announced moon. */
export function hijriLabel(d: Date, lang: 'fr' | 'ar', adjust = 0): string {
  const parts = Object.fromEntries(
    hijriFormat.formatToParts(addDays(d, adjust)).map((p) => [p.type, p.value]),
  );
  const label = `${parts.day} ${hijriMonths[lang][+parts.month - 1]} ${parts.year}`;
  return lang === 'ar' ? `${label} هـ` : label;
}

/** The Friday prayer of that day, or null. */
export function fridayPrayer(day: Date, s: AppSettings) {
  if (day.getDay() !== 5 || s.modulesOff.includes('protocol')) return null;
  if (s.prayerEnd <= s.prayerStart) return null;
  return { start: atMinute(day, s.prayerStart), end: atMinute(day, s.prayerEnd) };
}

export function prayerClash(start: Date, minutes: number, s: AppSettings) {
  const p = fridayPrayer(start, s);
  return p && start < p.end && addMinutes(start, minutes) > p.start ? p : null;
}
