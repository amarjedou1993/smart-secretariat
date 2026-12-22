/**
 * The rules of the office's big screen: which boxes there are, where they sit
 * and how they give way to one another. The same as the Android app's
 * (lib/app/office_board.dart), so both arrange a screen alike.
 */

type Cells = readonly [w: number, h: number];
interface Sizes {
  /** Smallest size at which the box still says something. */
  min: Cells;
  small: Cells;
  medium: Cells;
  large: Cells;
}
/** The names are saved on the browser: never rename one. */
export const boxSizes = {
  now: { min: [3, 2], small: [3, 2], medium: [5, 2], large: [6, 3] },
  decide: { min: [3, 2], small: [3, 2], medium: [5, 4], large: [7, 5] },
  today: { min: [3, 2], small: [3, 3], medium: [4, 4], large: [6, 6] },
  waiting: { min: [2, 2], small: [3, 2], medium: [4, 3], large: [6, 4] },
  people: { min: [2, 2], small: [3, 3], medium: [4, 3], large: [8, 2] },
  voice: { min: [2, 1], small: [3, 1], medium: [4, 1], large: [4, 2] },
  clock: { min: [2, 1], small: [2, 1], medium: [3, 2], large: [5, 3] },
  next: { min: [2, 2], small: [3, 3], medium: [4, 4], large: [6, 5] },
  month: { min: [3, 3], small: [3, 3], medium: [4, 4], large: [6, 5] },
  instructions: { min: [2, 2], small: [3, 2], medium: [4, 4], large: [6, 5] },
} satisfies Record<string, Sizes>;

export type OfficeBox = keyof typeof boxSizes;
export const officeBoxes = Object.keys(boxSizes) as OfficeBox[];

/** Where a box sits, in cells of the grid. */
export interface Spot {
  box: OfficeBox;
  x: number;
  y: number;
  w: number;
  h: number;
}
export const spot = (box: OfficeBox, x: number, y: number, w: number, h: number): Spot => ({ box, x, y, w, h });

/** Columns lying flat, and upright. */
export const wide = 12;
export const tall = 8;
const tallest = 12;

const right = (s: Spot) => s.x + s.w;
const bottom = (s: Spot) => s.y + s.h;
const clamp = (v: number, low: number, high: number) => Math.max(low, Math.min(high, v));
export const crosses = (a: Spot, b: Spot) =>
  a.box !== b.box && a.x < right(b) && b.x < right(a) && a.y < bottom(b) && b.y < bottom(a);
export const rows = (l: Spot[]) => l.reduce((r, s) => Math.max(r, bottom(s)), 0);
const find = (l: Spot[], box: OfficeBox) => l.find((s) => s.box === box)!;

export const sameSpots = (a: Spot[], b: Spot[]) =>
  a.length === b.length &&
  b.every((s) => a.some((o) => o.box === s.box && o.x === s.x && o.y === s.y && o.w === s.w && o.h === s.h));

/**
 * Every box as high as it can go. [lead] is the box in hand, with the height
 * (in half cells) that decides who goes over whom.
 */
export function settle(spots: Spot[], lead?: { box: OfficeBox; key: number }): Spot[] {
  const key = (s: Spot) => (s.box === lead?.box ? lead.key : 2 * s.y + s.h); // its middle
  const order = [...spots].sort((a, b) => {
    const k = key(a) - key(b);
    if (k) return k;
    if (a.box === lead?.box) return -1;
    if (b.box === lead?.box) return 1;
    return a.x - b.x;
  });
  const done: Spot[] = [];
  for (const s of order) {
    let y = 0;
    for (const d of done) if (s.x < right(d) && d.x < right(s)) y = Math.max(y, bottom(d));
    done.push({ ...s, y });
  }
  return done;
}

/** [box] carried to cell ([x], [y]) from the arrangement [from]. */
export function move(from: Spot[], box: OfficeBox, x: number, y: number, columns: number): Spot[] {
  const old = find(from, box);
  let to: Spot = { ...old, x: clamp(x, 0, columns - old.w), y: Math.max(0, y) };
  const met = from.filter((s) => crosses(s, to));
  // Sideways, onto boxes that stood beside it: they change places.
  const beside = met.length > 0 && met.every((s) => s.x >= right(old) || right(s) <= old.x);
  const moved = new Map<OfficeBox, Spot>();
  if (beside) {
    const left = to.x < old.x;
    const start = Math.min(...met.map((s) => s.x));
    const end = Math.max(...met.map(right));
    const span = left ? right(old) - start : end - old.x;
    const others = end - start;
    if (Math.abs(to.x - old.x) * 2 < others) {
      // Not yet half way over them: nothing gives way.
      to = { ...to, x: old.x };
    } else if (others + old.w <= span) {
      to = { ...to, x: left ? start : end - old.w };
      for (const s of met) moved.set(s.box, { ...s, x: s.x - start + (left ? right(old) - others : old.x) });
    }
  }
  const key = to.y > old.y ? 2 * bottom(to) : to.y < old.y ? 2 * to.y : 2 * to.y + to.h;
  const next = from.map((s) => (s.box === box ? to : (moved.get(s.box) ?? s)));
  return tuck(from, settle(next, { box, key }), box, columns);
}

/** A box pushed under the screen takes a free place on it instead, when one is left that it fits. */
function tuck(from: Spot[], to: Spot[], lead: OfficeBox, columns: number): Spot[] {
  const end = rows(from);
  let all = to;
  for (const s of to) {
    if (s.box === lead || bottom(s) <= end) continue;
    const others = all.filter((o) => o.box !== s.box);
    const free = firstFree(others, s.box, s.w, s.h, end, columns);
    if (free) all = [...others, free];
  }
  return settle(all);
}

/** The first place a box fits, reading from the top. */
function firstFree(others: Spot[], box: OfficeBox, w: number, h: number, end: number, columns: number) {
  for (let y = 0; y + h <= end; y++) {
    for (let x = 0; x + w <= columns; x++) {
      const s = spot(box, x, y, w, h);
      if (!others.some((o) => crosses(o, s))) return s;
    }
  }
}

/**
 * [box] pulled to [w] by [h] cells. A neighbour gives up room while it can,
 * as two halves of a screen do; otherwise it goes under.
 */
export function resize(from: Spot[], box: OfficeBox, w: number, h: number, columns: number): Spot[] {
  const old = find(from, box);
  const [minW, minH] = boxSizes[box].min;
  const to = { ...old, w: clamp(w, Math.min(minW, columns), columns - old.x), h: clamp(h, minH, tallest) };
  const next = from.map((s) => {
    if (s.box === box) return to;
    if (!crosses(s, to)) return s;
    const [sw, sh] = boxSizes[s.box].min;
    if (s.x >= right(old) && right(s) - right(to) >= sw) return { ...s, x: right(to), w: right(s) - right(to) };
    if (s.y >= bottom(old) && bottom(s) - bottom(to) >= sh) return { ...s, y: bottom(to), h: bottom(s) - bottom(to) };
    return s;
  });
  return tuck(from, settle(next, { box, key: 2 * old.y }), box, columns);
}

/**
 * One step with the menu, for whoever does not drag: past the nearest box that
 * way, or one cell when nothing stands there.
 */
export function step(from: Spot[], box: OfficeBox, dx: number, dy: number, columns: number): Spot[] {
  const s = find(from, box);
  if (dx) {
    const near = from
      .filter((o) => o.y < bottom(s) && s.y < bottom(o) && (dx > 0 ? o.x >= right(s) : right(o) <= s.x))
      .sort((a, b) => (dx > 0 ? a.x - b.x : right(b) - right(a)))[0];
    const gap = !near ? 1 : dx > 0 ? near.x - right(s) : s.x - right(near);
    if (!near || gap > 0) return move(from, box, s.x + dx, s.y, columns);
    return move(from, box, dx > 0 ? right(near) - s.w : near.x, s.y, columns);
  }
  const near = from
    .filter((o) => o.x < right(s) && s.x < right(o) && (dy > 0 ? o.y >= bottom(s) : bottom(o) <= s.y))
    .sort((a, b) => (dy > 0 ? a.y - b.y : bottom(b) - bottom(a)))[0];
  if (!near) return from;
  return move(from, box, s.x, dy > 0 ? s.y + near.h : near.y, columns);
}

/** [box] at the first free place, reading from the top. */
export function add(from: Spot[], box: OfficeBox, columns: number): Spot[] {
  const { medium, small } = boxSizes[box];
  const w = Math.min(medium[0], columns);
  const end = rows(from);
  const free = firstFree(from, box, w, medium[1], end, columns) ?? firstFree(from, box, small[0], small[1], end, columns);
  return settle([...from, free ?? spot(box, 0, end, w, medium[1])]);
}

export const remove = (from: Spot[], box: OfficeBox) => settle(from.filter((s) => s.box !== box));

/**
 * The arrangement one starts with: what a head of office asks first, on one
 * screen without scrolling.
 */
export const boardStart: Record<number, Spot[]> = {
  [wide]: [
    spot('now', 0, 0, 5, 2),
    spot('decide', 0, 2, 5, 4),
    spot('today', 5, 0, 4, 4),
    spot('waiting', 5, 4, 4, 2),
    spot('clock', 9, 0, 3, 2),
    spot('people', 9, 2, 3, 3),
    spot('voice', 9, 5, 3, 1),
  ],
  [tall]: [
    spot('now', 0, 0, 5, 2),
    spot('clock', 5, 0, 3, 2),
    spot('decide', 0, 2, 8, 4),
    spot('today', 0, 6, 4, 4),
    spot('people', 4, 6, 4, 3),
    spot('voice', 4, 9, 4, 1),
  ],
};

/**
 * Screens the big layout is offered on: a big tablet either way up, a wall
 * screen, a computer. A small tablet keeps the usual home.
 */
export const isBigScreen = (w: number, h: number) => Math.min(w, h) >= 640 && Math.max(w, h) >= 1000;

/**
 * How much everything grows on a wall screen: the layout is drawn as on a big
 * tablet, then enlarged whole, so nothing moves out of place.
 */
export function bigScreenScale(w: number, h: number) {
  if (!isBigScreen(w, h)) return 1;
  return clamp(w >= h ? Math.min(w / 1280, h / 760) : Math.min(w / 834, h / 1194), 1, 4);
}

export const encodeBoard = (l: Spot[]) => JSON.stringify(l.map((s) => [s.box, s.x, s.y, s.w, s.h]));

/**
 * Null when nothing usable was saved. A box this version does not know is left
 * out; sizes are brought back inside the grid.
 */
export function decodeBoard(saved: string | null, columns: number): Spot[] | null {
  if (!saved) return null;
  try {
    const spots = new Map<OfficeBox, Spot>();
    for (const [name, ...cells] of JSON.parse(saved) as [string, ...number[]][]) {
      if (cells.length !== 4 || !cells.every(Number.isInteger)) return null;
      const box = officeBoxes.find((b) => b === name);
      if (!box) continue;
      const [minW, minH] = boxSizes[box].min;
      const w = clamp(cells[2], minW, columns);
      spots.set(box, spot(box, clamp(cells[0], 0, columns - w), clamp(cells[1], 0, 200), w, clamp(cells[3], minH, tallest)));
    }
    return settle([...spots.values()]);
  } catch {
    return null;
  }
}
