import { expect, it } from 'vitest';
import type { Person } from '../src/data/models';
import { padDigits, padMatches } from '../src/lib/keypad';

const person = (id: string, fullName: string, extension: string | null) => ({ id, fullName, extension }) as Person;
const people = [person('a', 'Ahmed Salem', '1201'), person('b', 'Mariem Ahmed', '120'), person('c', 'Élie Sow', null)];
const ids = (typed: string) => padMatches(people, typed).map((p) => p.id);

it('spells a name, accents aside', () => {
  expect(padDigits('Ahmed')).toBe('24633');
  expect(padDigits('Élie')).toBe('3543');
});
it('puts the exact extension first, then its beginnings, then the names', () => {
  expect(ids('120')).toEqual(['b', 'a']);
  expect(ids('24633')).toEqual(['a', 'b']);
  expect(ids('3543')).toEqual(['c']);
  expect(ids('')).toEqual([]);
  expect(ids('2')).toEqual([]);
});
