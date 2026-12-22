import { describe, expect, it } from 'vitest';
import { defaultSettings, type Visit, type VisitorCategory } from '../src/data/models';
import { rankBetween, rankForNewVisit, ticketOf } from '../src/data/queue';
import { lanes } from '../src/lib/lanes';
import { matches } from '../src/lib/search';
import {
  addDays,
  fridayPrayer,
  fromValues,
  hijriLabel,
  mondayOf,
  monthGridStart,
  nextSlot,
  prayerClash,
  repeatDates,
} from '../src/lib/time';
import { photoUrl } from '../src/ui/photos';

const at = (h: number, m = 0, day = 21) => new Date(2026, 11, day, h, m);

describe('queue', () => {
  const cats = new Map(
    Object.entries({ citizen: 1, vip: 5 }).map(([id, priority]) => [id, { id, priority } as VisitorCategory]),
  );
  const v = (id: string, categoryId: string, rank: number, min: number) =>
    ({ id, categoryId, rank, arrivedAt: at(9, min) }) as Visit;
  const waiting = [v('a', 'vip', 1000, 0), v('b', 'citizen', 2000, 5)];
  it('puts a VIP after the VIPs and before the citizens', () => {
    const rank = rankForNewVisit(waiting, 5, cats);
    expect(rank).toBeGreaterThan(1000);
    expect(rank).toBeLessThan(2000);
  });
  it('puts a citizen last', () => expect(rankForNewVisit(waiting, 1, cats)).toBeGreaterThan(2000));
  it('starts an empty queue', () => expect(rankBetween()).toBeGreaterThan(0));
  it('numbers by arrival, whatever the order in the queue', () => {
    expect(ticketOf(waiting[1], [...waiting].reverse())).toBe(2);
  });
});

describe('time', () => {
  it('offers the next half hour inside office hours', () => {
    expect(nextSlot(at(9, 20))).toEqual(at(9, 30));
    expect(nextSlot(at(9, 30))).toEqual(at(10));
    expect(nextSlot(at(3))).toEqual(at(8));
    expect(nextSlot(at(19))).toEqual(at(9, 0, 22));
  });
  it('skips the weekend in a daily series', () => {
    // From Thursday 24: Friday, then Monday.
    expect(repeatDates(at(9, 0, 24), 'daily', 3).map((d) => d.getDate())).toEqual([24, 25, 28]);
    expect(repeatDates(at(9), 'weekly', 2).map((d) => d.getDate())).toEqual([21, 28]);
  });
  it('starts weeks and month grids on Monday', () => {
    expect(mondayOf(at(9, 0, 27)).getDate()).toBe(21);
    expect(monthGridStart(at(9))).toEqual(new Date(2026, 10, 30));
  });
  it('refuses the Friday prayer, not the minutes around it', () => {
    const friday = addDays(at(0), 4);
    expect(fridayPrayer(friday, defaultSettings)).not.toBeNull();
    expect(prayerClash(new Date(2026, 11, 25, 13, 0), 45, defaultSettings)).not.toBeNull();
    expect(prayerClash(new Date(2026, 11, 25, 13, 0), 30, defaultSettings)).toBeNull();
    expect(prayerClash(new Date(2026, 11, 25, 15, 0), 30, defaultSettings)).toBeNull();
    expect(prayerClash(at(14), 30, defaultSettings)).toBeNull();
  });
  it('writes the Hijri date, moved when the moon was announced late', () => {
    expect(hijriLabel(at(9), 'fr')).toBe('12 Rajab 1448');
    expect(hijriLabel(at(9), 'fr', -1)).toBe('11 Rajab 1448');
  });
  it('reads form values, and nothing else', () => {
    expect(fromValues('2026-12-21', '09:30')).toEqual(at(9, 30));
    expect(fromValues('', '09:30')).toBeNull();
    expect(fromValues('drop table', '09:30')).toBeNull();
  });
});

it('puts overlapping appointments side by side, and only those', () => {
  const x = (n: string, from: Date, to: Date) => ({ n, start: from, end: to });
  const out = lanes([x('a', at(9), at(10)), x('b', at(9, 30), at(11)), x('c', at(10), at(10, 30)), x('d', at(12), at(13))]);
  expect(out.map(({ item, lane, of }) => [item.n, lane, of])).toEqual([
    ['a', 0, 2],
    ['b', 1, 2],
    ['c', 0, 2],
    ['d', 0, 1],
  ]);
});

it('searches without accents, in both alphabets', () => {
  expect(matches('aicha brahim', 'Aïcha Mint Brahim')).toBe(true);
  expect(matches('الامين', 'الأمين العام')).toBe(true);
  expect(matches('zzz', 'Aïcha', null)).toBe(false);
});

it('never loads a picture from an address found in the data', () => {
  expect(photoUrl('asset:assets/demo/p-as.jpg')).toBeTruthy();
  expect(photoUrl('data:image/jpeg;base64,AAAA')).toBeTruthy();
  expect(photoUrl('/api/files/3f2a-11')).toBeTruthy();
  for (const bad of [
    'https://evil.example/track.gif',
    '//evil.example/x.jpg',
    'javascript:alert(1)',
    'data:image/svg+xml;base64,AAAA',
    '/api/files/../auth/me',
  ]) {
    expect(photoUrl(bad)).toBeNull();
  }
});
