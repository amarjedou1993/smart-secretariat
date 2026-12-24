import { fold } from '../search';

/**
 * A spoken French sentence, in two forms of the same length: as heard, to be
 * shown and written down, and folded (no accent, no capital), to be understood.
 */
export interface Said {
  raw: string;
  low: string;
}

export function said(text: string): Said {
  const raw = text
    .normalize('NFC')
    .replace(/[’‘ʼ`]/g, "'")
    .replace(/[\s\u00a0\u202f]+/g, ' ')
    .replace(/œ/g, 'oe')
    .replace(/Œ/g, 'Oe')
    .replace(/[.!?…,;]+(?=\s|$)/g, ' ')
    .replace(/ +/g, ' ')
    .trim();
  const low = fold(raw);
  // A letter outside French could fold to two: then both are the folded one.
  return low.length === raw.length ? { raw, low } : { raw: low, low };
}

export const part = (s: Said, from: number, to?: number): Said =>
  trimmed({ raw: s.raw.slice(from, to), low: s.low.slice(from, to) });

function trimmed({ raw, low }: Said): Said {
  const start = low.length - low.trimStart().length;
  const end = low.trimEnd().length;
  return { raw: raw.slice(start, end), low: low.slice(start, end) };
}

/** Takes the first match of [what] out; the rest closes up. */
export function without(s: Said, what: RegExp): Said {
  const m = what.exec(s.low);
  return m ? cut(s, m.index, m.index + m[0].length) : s;
}
export function cut(s: Said, from: number, to: number): Said {
  const before = part(s, 0, from);
  const after = part(s, to);
  return trimmed({ raw: `${before.raw} ${after.raw}`, low: `${before.low} ${after.low}` });
}

const units = [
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
const tens = ['', '', 'vingt', 'trente', 'quarante', 'cinquante'];
/** Every number a clock or a calendar needs, the longest words first. */
const numbers = Array.from({ length: 59 }, (_, i) => {
  const n = i + 1;
  if (n < 20) return [n, units[n]] as const;
  const [ten, unit] = [tens[Math.floor(n / 10)], n % 10];
  return [n, unit === 0 ? ten : unit === 1 ? `${ten}.et.une?` : `${ten}.${units[unit]}`] as const;
}).reverse();
/** A number in digits or in words, as one group. */
export const num = `(\\d{1,2}|${[...numbers]
  .sort((a, b) => b[1].length - a[1].length)
  .map(([, w]) => w)
  .join('|')})`;

export function numberOf(word: string): number {
  if (/^\d+$/.test(word)) return Number(word);
  return numbers.find(([, w]) => new RegExp(`^${w}$`).test(word))?.[0] ?? NaN;
}

const small = new Set(
  (
    'le la les l un une du de des d a au aux et en the mon ma mes notre nos son sa ses ce cet cette ' +
    'monsieur madame mademoiselle messieurs mesdames m mr mme maitre docteur dr ' +
    'ould wold ouldou mint ment ben bent bint el al chez avec pour dans qui est se svp merci'
  ).split(' '),
);
/** Feminine and plural forms of functions, said one way. */
const forms: [RegExp, string][] = [
  [/^directrices?$|^directeurs$/, 'directeur'],
  [/^conseill?eres?$|^conseillers$/, 'conseiller'],
  [/^cheff?es?$/, 'chef'],
  [/^charg?ees?$|^charges$/, 'charge'],
  [/^adjointe?s?$/, 'adjoint'],
  [/^inspectrices?$|^inspecteurs$/, 'inspecteur'],
  [/^conservatrices?$/, 'conservateur'],
  [/^ambassadrices?$/, 'ambassadeur'],
  [/^presidentes?$/, 'president'],
  [/^secretaires$/, 'secretaire'],
  [/^generale?s?$|^generaux$/, 'general'],
  [/^nationales?$|^nationaux$/, 'national'],
];

/** What carries meaning in a name or a function. */
export const keyWords = (text: string) =>
  fold(text)
    .replace(/œ/g, 'oe')
    .split(/[^a-z0-9\u0600-\u06ff]+/)
    .filter((w) => w && !small.has(w))
    .map((w) => forms.find(([f]) => f.test(w))?.[1] ?? (w.length > 4 ? w.replace(/[sx]$/, '') : w));

/** As it sounds: « Mohammed » and « Mohamed », « Cheikh » and « Cheick » are one. */
const sound = (w: string) =>
  w
    .replace(/ph/g, 'f')
    .replace(/ch|sh|sch/g, 'S')
    .replace(/ou|w/g, 'u')
    .replace(/ai|ei|ay|ey|e[tr]$/g, 'e')
    .replace(/au|eau/g, 'o')
    .replace(/y|j/g, 'i')
    .replace(/kh|gh|ck|qu?|c(?![eiy])/g, 'k')
    .replace(/c|z/g, 's')
    .replace(/h/g, '')
    .replace(/(.)\1+/g, '$1');

function distance(a: string, b: string) {
  let row = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 1; i <= a.length; i++) {
    const next = [i];
    for (let j = 1; j <= b.length; j++) {
      next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
    }
    row = next;
  }
  return row[b.length];
}
/** 1: the same word; 0: nothing alike. */
export function alike(a: string, b: string): number {
  if (a === b) return 1;
  // A number or a short word is right or wrong.
  if (/\d/.test(a + b) || Math.min(a.length, b.length) < 3) return 0;
  const [x, y] = [sound(a), sound(b)];
  if (x === y) return 0.97;
  return Math.max(0, 1 - distance(x, y) / Math.max(x.length, y.length)) * 0.95;
}

export interface Found<T> {
  items: T[];
  /** Heard well enough to act without a second look. */
  sure: boolean;
}

/**
 * Whom or what [slot] names among [items]. [fields] gives the ways to name
 * one: a name, a function… Several when they cannot be told apart.
 */
export function find<T>(slot: string, items: readonly T[], fields: (item: T) => (string | null | undefined)[]): Found<T> {
  const asked = keyWords(slot);
  if (!asked.length) return { items: [], sure: false };
  const scored = items.flatMap((item) => {
    const ways = fields(item)
      .filter(Boolean)
      .map((f) => keyWords(f!));
    const all = ways.flat();
    let sum = 0;
    for (const w of asked) {
      const best = Math.max(0, ...all.map((x) => alike(w, x)));
      // One word that fits nothing: it is someone else.
      if (best < 0.66) return [];
      sum += best;
    }
    // « Directeur des Arts » is the whole function of one, a part of another's.
    const whole = Math.max(
      ...ways.map((way) => (way.length ? way.filter((x) => asked.some((w) => alike(w, x) >= 0.66)).length / way.length : 0)),
    );
    return [{ item, close: sum / asked.length, whole }];
  });
  const best = Math.max(0, ...scored.map((s) => s.close));
  let left = scored.filter((s) => s.close > best - 0.09);
  const full = left.filter((s) => s.whole === 1);
  if (left.length > 1 && full.length) left = full;
  return { items: left.map((s) => s.item), sure: left.length === 1 && best >= 0.9 };
}
