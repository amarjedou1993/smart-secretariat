import { addDays, addMinutes, startOfDay } from '../time';
import { cut, num, numberOf, type Said, without } from './text';

/** What a sentence says of a day and an hour, and the sentence without it. */
export interface When {
  day?: Date;
  /** Minutes after midnight. */
  minute?: number;
  rest: Said;
}

const weekdays = ['dimanche', 'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi'];
const months = [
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
const lead = "(?:\\b(?:pour|avant|d'ici a|d'ici|des|a partir de|vers|a|de|au|du|en)\\s+)?";
const end = "(?![a-z0-9'])";
const at = (body: string) => new RegExp(`${lead}(?<![a-z0-9])${body}${end}`);

type Rule = [RegExp, (m: RegExpExecArray, now: Date) => { day?: Date; minute?: number; noon?: 'after' }];

const today = (now: Date) => startOfDay(now);
const dayRules: Rule[] = [
  [at("(?:l')?apres.demain"), (_, now) => ({ day: addDays(today(now), 2) })],
  [at('demain(?: matin)?'), (_, now) => ({ day: addDays(today(now), 1) })],
  [at("(?:aujourd'hui|ce matin|la journee)"), (_, now) => ({ day: today(now) })],
  [at('(?:cet? apres.midi|cette apres.midi|ce soir)'), (_, now) => ({ day: today(now), noon: 'after' })],
  [at(`dans ${num} jours?`), (m, now) => ({ day: addDays(today(now), numberOf(m[1])) })],
  [
    at(`(?:le )?(?:(?:${weekdays.join('|')}) )?(premier|1er|\\d{1,2}|${num.slice(1, -1)}) (${months.join('|')})`),
    (m, now) => {
      const n = /^(premier|1er)$/.test(m[1]) ? 1 : numberOf(m[1]);
      const month = months.indexOf(m[2]);
      const day = new Date(now.getFullYear(), month, n);
      return { day: day < today(now) ? new Date(now.getFullYear() + 1, month, n) : day };
    },
  ],
  [
    at(`(?:le |ce )?(${weekdays.join('|')})(?: prochain)?`),
    (m, now) => ({ day: addDays(today(now), (weekdays.indexOf(m[1]) - now.getDay() + 7) % 7 || 7) }),
  ],
  [at('(?:la )?semaine prochaine'), (_, now) => ({ day: addDays(today(now), (8 - now.getDay()) % 7 || 7) })],
];

/** Minutes as people say them: « dix heures un » is the start of something else. */
const past = '(\\d{2}|cinq|dix|quinze|vingt.cinq|vingt|trente.cinq|trente|quarante.cinq|quarante|cinquante.cinq|cinquante)';
const half = "(?:du matin|de l'apres.midi|du soir)";
const hourRules: RegExp[] = [
  at(`(\\d{1,2}):(\\d{2})(?: (${half}))?`),
  at(`${num} ?(?:heures?|h)(?: ?${past}| (et demie?|et quart|moins le quart|moins ${num.replace('(', '(?:')}))?(?: (${half}))?`),
  at('(midi|minuit)(?: (et demie?|et quart))?'),
];

const bit = (words: string | undefined) => {
  if (!words) return 0;
  if (/demi/.test(words)) return 30;
  if (/^et quart/.test(words)) return 15;
  if (/le quart/.test(words)) return -15;
  return -numberOf(words.replace('moins ', ''));
};
/** « 3 heures » in an office is 15:00; « 3 heures du matin » is said in full. */
const officeHour = (h: number, half: string | undefined) => {
  if (half) return /matin/.test(half) || h >= 12 ? h : h + 12;
  return h >= 1 && h <= 6 ? h + 12 : h;
};

function hourOf(s: Said): { minute: number; what: RegExp } | null {
  const [digits, words, noon] = hourRules;
  let m = digits.exec(s.low);
  if (m) return { minute: officeHour(Number(m[1]), m[3]) * 60 + Number(m[2]), what: digits };
  m = words.exec(s.low);
  if (m) {
    const minutes = m[2] ? numberOf(m[2]) : bit(m[3]);
    return { minute: officeHour(numberOf(m[1]), m[4]) * 60 + minutes, what: words };
  }
  m = noon.exec(s.low);
  if (m) return { minute: (m[1] === 'midi' ? 720 : 0) + bit(m[2]), what: noon };
  return null;
}

export function when(s: Said, now: Date): When {
  let rest = s;
  let day: Date | undefined;
  let minute: number | undefined;
  let after = false;
  const soon = at(`dans (?:(une demi.heure|un quart d'heure)|${num} ?(heures?|minutes?|h|min))`);
  const m = soon.exec(rest.low);
  if (m) {
    const n = m[1] ? (/demi/.test(m[1]) ? 30 : 15) : numberOf(m[2]) * (m[3].startsWith('h') ? 60 : 1);
    const then = addMinutes(now, n);
    return { day: startOfDay(then), minute: then.getHours() * 60 + then.getMinutes(), rest: without(rest, soon) };
  }
  for (const [what, read] of dayRules) {
    const found = what.exec(rest.low);
    if (!found) continue;
    const r = read(found, now);
    day = r.day;
    after = r.noon === 'after';
    rest = without(rest, what);
    break;
  }
  const hour = hourOf(rest);
  if (hour && hour.minute >= 0 && hour.minute < 1440) {
    minute = after && hour.minute < 720 ? hour.minute + 720 : hour.minute;
    rest = without(rest, hour.what);
  }
  return { day, minute, rest };
}

const spans: [string, (m: RegExpMatchArray) => number][] = [
  ['une? demi.heure', () => 30],
  ["un quart d'heure", () => 15],
  ["trois quarts d'heure", () => 45],
  [`${num} ?(?:heures?|h)(?: ?(?:(et demie?)|${past}))?`, (m) => numberOf(m[1]) * 60 + (m[2] ? 30 : m[3] ? numberOf(m[3]) : 0)],
  [`${num} ?(?:minutes?|min)`, (m) => numberOf(m[1])],
];
/**
 * « pendant une heure », « d'une demi-heure »: a length of [most] minutes at
 * most, after one of [before]. The last one said: « le rendez-vous de 14
 * heures, de 30 minutes ».
 */
export function lasting(s: Said, before: string, most = 240): { minutes?: number; rest: Said } {
  let last: { at: number; to: number; minutes: number } | null = null;
  for (const [words, read] of spans) {
    for (const m of s.low.matchAll(new RegExp(`(?<![a-z0-9])(?:${before})\\s*${words}${end}`, 'g'))) {
      const minutes = read(m);
      if (minutes <= most && (!last || m.index > last.at)) last = { at: m.index, to: m.index + m[0].length, minutes };
    }
  }
  return last ? { minutes: last.minutes, rest: cut(s, last.at, last.to) } : { rest: s };
}
