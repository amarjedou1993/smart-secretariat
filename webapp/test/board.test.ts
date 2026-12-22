import { describe, expect, it } from 'vitest';
import {
  add,
  bigScreenScale,
  boardStart,
  boxSizes,
  crosses,
  decodeBoard,
  encodeBoard,
  isBigScreen,
  move,
  type OfficeBox,
  remove,
  resize,
  rows,
  sameSpots,
  settle,
  type Spot,
  spot,
  step,
  wide,
} from '../src/lib/board';

/* The same checks as the Android app's (test/office_board_test.dart). */
const start = boardStart[wide];
const at = (l: Spot[], b: OfficeBox) => l.find((s) => s.box === b)!;
function tidy(l: Spot[], columns: number) {
  for (const a of l) {
    const [w, h] = boxSizes[a.box].min;
    if (a.x < 0 || a.x + a.w > columns || a.w < w || a.h < h || l.some((o) => crosses(o, a)))
      throw new Error(`${JSON.stringify(a)} in ${JSON.stringify(l)}`);
  }
}
const screens = Object.entries(boardStart).map(([c, l]) => [Number(c), l] as const);

describe('the boxes of the big screen', () => {
  it('start on one screen, settled', () => {
    for (const [columns, l] of screens) {
      tidy(l, columns);
      expect(sameSpots(settle(l), l)).toBe(true);
    }
    expect(rows(start)).toBe(6);
  });

  it('stay tidy after any move, size, step, removal or addition', () => {
    for (const [columns, l] of screens) {
      for (const { box } of l) {
        for (let x = -1; x <= columns; x++) {
          for (let y = -1; y < 9; y++) {
            const m = move(l, box, x, y, columns);
            expect(m.length).toBe(l.length);
            tidy(m, columns);
            tidy(resize(l, box, x + 1, y + 1, columns), columns);
          }
        }
        for (const [dx, dy] of [
          [1, 0],
          [-1, 0],
          [0, 1],
          [0, -1],
        ])
          tidy(step(l, box, dx, dy, columns), columns);
        const less = remove(l, box);
        tidy(less, columns);
        tidy(add(less, box, columns), columns);
      }
    }
  });

  it('change places when they stand side by side', () => {
    const m = move([spot('now', 0, 0, 5, 2), spot('today', 5, 0, 4, 2)], 'today', 1, 0, wide);
    expect(at(m, 'today')).toEqual(spot('today', 0, 0, 4, 2));
    expect(at(m, 'now')).toEqual(spot('now', 4, 0, 5, 2));
  });

  it('take the place left free when pushed off the screen', () => {
    const m = move(start, 'today', 0, 0, wide);
    expect(at(m, 'today').x).toBe(0);
    expect(at(m, 'waiting')).toEqual(spot('waiting', 0, 4, 4, 2));
    expect(rows(m)).toBe(6);
  });

  it('take their room from the neighbour when pulled wider', () => {
    const m = resize([spot('now', 0, 0, 5, 2), spot('today', 5, 0, 4, 2)], 'now', 6, 2, wide);
    expect(at(m, 'now').w).toBe(6);
    expect(at(m, 'today')).toEqual(spot('today', 6, 0, 3, 2));
  });

  it('move the way of each arrow of the menu', () => {
    expect(at(step(start, 'now', 1, 0, wide), 'now').x).toBeGreaterThan(0);
    const down = step(start, 'now', 0, 1, wide);
    expect(at(down, 'now').y).toBe(4);
    expect(at(down, 'decide').y).toBe(0);
    expect(at(step(start, 'waiting', 0, -1, wide), 'waiting').y).toBe(0);
  });

  it('come back as saved; damaged or unknown entries do not', () => {
    expect(sameSpots(decodeBoard(encodeBoard(start), wide)!, start)).toBe(true);
    expect(decodeBoard('nonsense', wide)).toBeNull();
    expect(decodeBoard('[["now","a"]]', wide)).toBeNull();
    const odd = decodeBoard('[["fax",0,0,3,2],["now",20,0,40,2]]', wide)!;
    expect(odd.map((s) => s.box)).toEqual(['now']);
    tidy(odd, wide);
  });

  it('are offered on big screens, and grow on a wall', () => {
    expect(isBigScreen(960, 600)).toBe(false);
    expect(isBigScreen(1280, 800)).toBe(true);
    expect(bigScreenScale(1280, 800)).toBe(1);
    expect(bigScreenScale(1920, 1080)).toBeGreaterThan(1.4);
    expect(bigScreenScale(3840, 2160)).toBeGreaterThan(2.8);
  });
});
