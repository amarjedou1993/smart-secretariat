import type { Person } from '../data/models';

export const keyLetters: Record<string, string> = {
  2: 'ABC',
  3: 'DEF',
  4: 'GHI',
  5: 'JKL',
  6: 'MNO',
  7: 'PQRS',
  8: 'TUV',
  9: 'WXYZ',
};

/** The digits that spell [word] on a keypad: « Ahmed » is 24633. */
export const padDigits = (word: string) =>
  [...word.normalize('NFD').toUpperCase()]
    .map((c) => Object.keys(keyLetters).find((k) => keyLetters[k].includes(c)) ?? '')
    .join('');

/**
 * Who [typed] may be: first the one whose extension it is, then those whose
 * extension begins with it, then those whose name it spells.
 */
export function padMatches(people: Person[], typed: string): Person[] {
  if (!typed) return [];
  const exact: Person[] = [];
  const begins: Person[] = [];
  const spells: Person[] = [];
  for (const p of people) {
    const ext = p.extension?.replace(/\D/g, '') ?? '';
    if (ext === typed) exact.push(p);
    else if (ext && ext.startsWith(typed)) begins.push(p);
    else if (typed.length > 1 && p.fullName.split(' ').some((w) => padDigits(w).startsWith(typed))) spells.push(p);
  }
  return [...exact, ...begins, ...spells];
}
