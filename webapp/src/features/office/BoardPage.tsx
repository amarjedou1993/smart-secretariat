import { facts } from '../../lib/facts';
import { type CSSProperties, type PointerEvent, type ReactNode, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router';
import { useBigScreen, useBoard, useWindowSize } from '../../app/board';
import { useNow } from '../../app/clock';
import { useSession } from '../../app/session';
import { useNavPages } from '../../app/simple';
import { useI18n } from '../../i18n';
import {
  add,
  bigScreenScale,
  boardStart,
  boxSizes,
  move,
  type OfficeBox,
  officeBoxes,
  remove,
  resize,
  rows,
  sameSpots,
  settle,
  type Spot,
  step,
  tall,
  wide,
} from '../../lib/board';
import {
  ArrowCounterClockwiseIcon,
  ArrowDownIcon,
  ArrowLeftIcon,
  ArrowRightIcon,
  ArrowUpIcon,
  DeviceTabletIcon,
  DotsThreeIcon,
  ListIcon,
  MinusIcon,
  PlusIcon,
  SquaresFourIcon,
} from '../../ui/icons';
import { Button, Dialog, Menu, RoundButton, Square } from '../../ui/kit';
import { useHijri, usePageTitle } from '../../ui/tools';
import { Shrunk, useRoom } from '../../ui/WholeRows';
import { SpokenButton } from '../spoken/SpokenButton';
import { Availability, greeting, HeaderTools } from '../home';
import { boxContent, boxLooks, useBoxAvailable } from './boxes';

/** Between two boxes. */
const gap = 16;
/** Under this height of a row the screen scrolls instead. */
const lowest = 84;
/** How long a press lasts before the boxes loosen, as on an iPad. */
const holdFor = 500;

interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}
/** What the finger holds. */
interface Hold {
  box: OfficeBox;
  resizing: boolean;
  /** The arrangement when the finger came down, and the box's place in it. */
  from: Spot[];
  start: Rect;
  /** Where the box is now, under the finger. */
  rect: Rect;
  /** The size of a cell, kept while the finger is down. */
  cell: { w: number; h: number };
  /** Where the finger came down, and where it is. */
  at: { x: number; y: number };
  now: { x: number; y: number };
  /** How far the screen had scrolled then. */
  scrolled: number;
  /** The arrangement if it were let go here. */
  draft: Spot[];
}
const within = (v: number, low: number, high: number) => Math.max(low, Math.min(high, v));
const still = () => matchMedia('(prefers-reduced-motion: reduce)').matches;

/**
 * The big screen of the Minister's or the SG's office: boxes one moves,
 * resizes, hides and brings back, as the widgets of an iPad.
 */
export function BoardPage() {
  const { t, ar } = useI18n();
  const { width, height } = useWindowSize();
  const columns = width >= height ? wide : tall;
  const big = bigScreenScale(width, height);
  const [kept, keepAll] = useBoard(columns);
  const available = useBoxAvailable();
  const [editing, setEditing] = useState(false);
  const [adding, setAdding] = useState(false);
  const [back, setBack] = useState<Spot[][]>([]);
  const [hold, setHold] = useState<Hold | null>(null);
  const [leaving, setLeaving] = useState<OfficeBox | null>(null);
  const [frame, room] = useRoom<HTMLDivElement>();
  const scroller = useRef<HTMLDivElement | null>(null);
  // The boxes measure themselves: they wait for the page to be enlarged.
  const [enlarged, setEnlarged] = useState(false);
  const undoButton = useRef<HTMLDivElement>(null);
  usePageTitle(t('navNow'));

  useLayoutEffect(() => {
    // The whole page grows on a wall screen, its windows too (office.css).
    const root = document.documentElement;
    root.dataset.board = '';
    root.style.setProperty('--big', `${big}`);
    setEnlarged(true);
    return () => {
      delete root.dataset.board;
      root.style.removeProperty('--big');
    };
  }, [big]);

  const shown = settle(kept.filter((s) => available(s.box)));
  const spots = hold?.draft ?? shown;

  /** Keeps a new arrangement; the former one stays one tap away. */
  const keep = (next: Spot[]) => {
    // Boxes of a module switched off keep their place for later.
    const all = [...next, ...kept.filter((s) => !available(s.box))];
    if (sameSpots(all, kept)) return;
    setBack((b) => [...b, kept]);
    keepAll(all);
  };
  const edit = (on: boolean) => {
    setEditing(on);
    setBack([]);
  };
  const undo = () => {
    const last = back.at(-1);
    if (!last) return;
    setBack(back.slice(0, -1));
    keepAll(last);
  };
  const hide = (box: OfficeBox) => {
    if (leaving) return;
    setLeaving(box);
    // It fades away, then the others take its place.
    setTimeout(
      () => {
        setLeaving(null);
        keep(remove(shown, box));
        undoButton.current?.querySelector('button')?.focus({ preventScroll: true });
      },
      still() ? 0 : 180,
    );
  };
  const show = (box: OfficeBox) => {
    setAdding(false);
    keep(add(shown, box, columns));
    setEditing(true);
    // Brought into view when it went under the others.
    setTimeout(() =>
      document.querySelector(`[data-box=${box}]`)?.scrollIntoView({ block: 'nearest', behavior: still() ? 'auto' : 'smooth' }),
    );
  };

  useEffect(() => {
    if (!editing) return;
    const leave = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !hold && !document.querySelector('dialog[open]')) {
        setEditing(false);
        setBack([]);
      }
    };
    addEventListener('keydown', leave);
    return () => removeEventListener('keydown', leave);
  }, [editing, hold]);

  // ---- Places ----

  const used = rows(spots);
  // The boxes fill the screen; past a point they keep a readable height and
  // the screen scrolls instead.
  const fit = Math.max(used, columns === wide ? 4 : 6);
  const cell = hold?.cell ?? {
    w: (room.width - gap * (columns - 1)) / columns,
    h: Math.max((room.height - gap * (fit - 1)) / fit, lowest),
  };
  const rectOf = (s: Spot): Rect => ({
    x: s.x * (cell.w + gap),
    y: s.y * (cell.h + gap),
    w: s.w * cell.w + (s.w - 1) * gap,
    h: s.h * cell.h + (s.h - 1) * gap,
  });
  const length = Math.max(used * (cell.h + gap) - gap, hold ? hold.rect.y + hold.rect.h : 0);

  // ---- The finger ----

  const grab = (e: PointerEvent, s: Spot, resizing: boolean) => {
    if (hold || leaving || e.button) return;
    e.preventDefault();
    e.currentTarget.setPointerCapture(e.pointerId);
    const at = { x: e.clientX, y: e.clientY };
    const start = rectOf(s);
    const scrolled = scroller.current?.scrollTop ?? 0;
    setHold({ box: s.box, resizing, from: shown, start, rect: start, cell, at, now: at, scrolled, draft: shown });
  };
  /** Where the box and the others stand when the finger is at [now]. */
  const follow = (h: Hold, now: Hold['now']): Hold => {
    const dx = ((now.x - h.at.x) / big) * (ar ? -1 : 1);
    const dy = (now.y - h.at.y) / big + (scroller.current?.scrollTop ?? 0) - h.scrolled;
    const stepX = h.cell.w + gap;
    const stepY = h.cell.h + gap;
    if (h.resizing) {
      const [minW, minH] = boxSizes[h.box].min;
      const rect = {
        ...h.rect,
        w: within(h.start.w + dx, minW * stepX - gap, Math.max(minW * stepX - gap, room.width - h.start.x)),
        h: within(h.start.h + dy, minH * stepY - gap, 12 * stepY - gap),
      };
      const [w, tallness] = [Math.round((rect.w + gap) / stepX), Math.round((rect.h + gap) / stepY)];
      return { ...h, now, rect, draft: resize(h.from, h.box, w, tallness, columns) };
    }
    const rect = { ...h.rect, x: h.start.x + dx, y: h.start.y + dy };
    return { ...h, now, rect, draft: move(h.from, h.box, Math.round(rect.x / stepX), Math.round(rect.y / stepY), columns) };
  };
  const drag = (e: PointerEvent) => {
    const now = { x: e.clientX, y: e.clientY };
    setHold((h) => h && follow(h, now));
  };
  const drop = () => {
    if (!hold) return;
    setHold(null);
    keep(hold.draft);
  };
  const carrying = !!hold && !hold.resizing;
  const latest = useRef(follow);
  useLayoutEffect(() => {
    latest.current = follow;
  });
  useEffect(() => {
    if (!carrying) return;
    // A box held against the top or the bottom rolls the screen that way.
    let frame = 0;
    const roll = () => {
      const el = scroller.current;
      setHold((h) => {
        if (!h || !el) return h;
        const over = h.rect.y - el.scrollTop;
        const under = h.rect.y + h.rect.h - el.scrollTop - el.clientHeight;
        const by = over < -h.cell.h * 0.4 ? -8 : under > h.cell.h * 0.4 ? 8 : 0;
        const before = el.scrollTop;
        if (by) el.scrollTop += by;
        return el.scrollTop === before ? h : latest.current(h, h.now);
      });
      frame = requestAnimationFrame(roll);
    };
    frame = requestAnimationFrame(roll);
    return () => cancelAnimationFrame(frame);
  }, [carrying]);

  // ---- Screen ----

  const landing = hold && spots.find((s) => s.box === hold.box);
  return (
    <div className={`board ${editing ? 'editing' : ''} ${hold ? 'busy' : ''}`}>
      <header className="board-top" key={editing ? 'edit' : 'greeting'}>
        {editing ? (
          <>
            <div className="board-words">
              <h1>{t('boardEditTitle')}</h1>
              <p>{t('boardEditHint')}</p>
            </div>
            <div ref={undoButton}>
              <RoundButton
                icon={ArrowCounterClockwiseIcon}
                label={t('boardUndo')}
                aria-disabled={!back.length || undefined}
                onClick={undo}
              />
            </div>
            <Menu
              label={t('boardMore')}
              items={[
                {
                  label: t('boardReset'),
                  icon: SquaresFourIcon,
                  onPick: () => keep(boardStart[columns].filter((s) => available(s.box))),
                },
              ]}
              button={(p) => <RoundButton icon={DotsThreeIcon} label={t('boardMore')} {...p} />}
            />
            <Button kind="soft" icon={PlusIcon} onClick={() => setAdding(true)}>
              {t('boardAdd')}
            </Button>
            <Button onClick={() => edit(false)}>{t('boardDone')}</Button>
          </>
        ) : (
          <Greeting onEdit={() => edit(true)} />
        )}
      </header>
      {spots.length ? (
        <div className="board-roll" ref={scroller}>
          <div className={`board-room ${length > room.height + 1 ? 'rolls' : ''}`} ref={frame}>
            {enlarged && room.width > 0 && (
              <div className="board-grid" style={{ height: length }}>
                {landing && <i className="landing" style={placeOf(rectOf(landing))} />}
                {/* Always in the same order: moved in the page, a box would lose the finger that holds it. */}
                {[...spots]
                  .sort((a, b) => officeBoxes.indexOf(a.box) - officeBoxes.indexOf(b.box))
                  .map((s) => {
                    const held = hold?.box === s.box ? hold : null;
                    return (
                      <BoardBox
                        key={s.box}
                        spot={s}
                        columns={columns}
                        rect={held ? held.rect : rectOf(s)}
                        held={held ? (held.resizing ? 'sized' : 'carried') : undefined}
                        editing={editing}
                        leaving={leaving === s.box}
                        onHold={() => edit(true)}
                        onGrab={(e, resizing) => grab(e, s, resizing)}
                        onDrag={drag}
                        onDrop={drop}
                        onHide={() => hide(s.box)}
                        onResize={(w, h) => keep(resize(shown, s.box, w, h, columns))}
                        onStep={(dx, dy) => keep(step(shown, s.box, dx, dy, columns))}
                      />
                    );
                  })}
              </div>
            )}
          </div>
        </div>
      ) : (
        <div className="board-empty">
          <p>{t('boardEmpty')}</p>
          <Button icon={PlusIcon} onClick={() => setAdding(true)}>
            {t('boardAdd')}
          </Button>
        </div>
      )}
      {adding && (
        <Gallery
          boxes={officeBoxes.filter(available)}
          shown={new Set(shown.map((s) => s.box))}
          onPick={show}
          onClose={() => setAdding(false)}
        />
      )}
    </div>
  );
}

const placeOf = (r: Rect): CSSProperties => ({ insetInlineStart: r.x, top: r.y, width: r.w, height: r.h });

/** The date, who is greeted, and where one goes from here. */
function Greeting({ onEdit }: { onEdit: () => void }) {
  const i18n = useI18n();
  const { t, ar, longDay } = i18n;
  const { office } = useSession();
  const now = useNow();
  const hijri = useHijri()(now);
  const pages = useNavPages().filter((p) => p.path !== '/');
  const go = useNavigate();
  const { set } = useBigScreen();
  return (
    <>
      <div className="board-words">
        <p className="clip">{facts([longDay(now), hijri])}</p>
        <Shrunk>
          <h1 className="hi">
            {greeting(i18n, now)}
            {ar ? '،' : ','} {t(office === 'sg' ? 'sgAddress' : 'ministerAddress')}
          </h1>
        </Shrunk>
      </div>
      <Availability />
      <SpokenButton inBar />
      <Button kind="soft" icon={SquaresFourIcon} onClick={onEdit}>
        {t('boardEdit')}
      </Button>
      <Menu
        label={t('boardPages')}
        items={[
          ...pages.map((p) => ({ label: t(p.label), icon: p.icon, onPick: () => void go(p.path) })),
          {
            label: t('bigScreenLeave'),
            hint: t('bigScreenLeaveHint'),
            icon: DeviceTabletIcon,
            apart: true,
            onPick: () => set(false),
          },
        ]}
        button={(p) => <RoundButton icon={ListIcon} label={t('boardPages')} {...p} />}
      />
      <HeaderTools />
    </>
  );
}

/** One box: its content, and while arranging, what moves, resizes or hides it. */
function BoardBox({
  spot: s,
  columns,
  rect,
  held,
  editing,
  leaving,
  onHold,
  onGrab,
  onDrag,
  onDrop,
  onHide,
  onResize,
  onStep,
}: {
  spot: Spot;
  columns: number;
  rect: Rect;
  held?: 'carried' | 'sized';
  editing: boolean;
  leaving: boolean;
  onHold: () => void;
  onGrab: (e: PointerEvent, resizing: boolean) => void;
  onDrag: (e: PointerEvent) => void;
  onDrop: () => void;
  onHide: () => void;
  onResize: (w: number, h: number) => void;
  onStep: (dx: number, dy: number) => void;
}) {
  const { t, ar } = useI18n();
  const name = t(boxLooks[s.box].name);
  const Content = boxContent[s.box];
  const { small, medium, large } = boxSizes[s.box];
  const press = useLongPress(onHold, !editing);
  const follows = { onPointerMove: held && onDrag, onPointerUp: onDrop, onPointerCancel: onDrop };
  // Apple's wiggle: a pixel or two at the edge however wide the box, and
  // neighbours lean opposite ways.
  const lean = ((officeBoxes.indexOf(s.box) % 2 ? -1 : 1) * 0.011) / Math.max(s.w, s.h);
  return (
    <section
      className={`bx ${held ?? ''} ${leaving ? 'leaving' : ''}`}
      data-box={s.box}
      aria-label={name}
      style={{ ...placeOf(rect), '--lean': `${lean}rad` } as CSSProperties}
      {...press}
    >
      <div className="bx-lean">
        <div className="bx-face" inert={editing}>
          <Content />
        </div>
        {editing && (
          <>
            <div className="bx-handle" onPointerDown={(e) => onGrab(e, false)} {...follows} />
            <button type="button" className="bx-tool" aria-label={t('boardHideNamed', { name })} onClick={onHide}>
              <MinusIcon size={16} aria-hidden />
            </button>
            <div className="bx-tool-end">
              <Menu
                label={t('boardMenu', { name })}
                items={[
                  ...(
                    [
                      ['boardSmall', small],
                      ['boardMedium', medium],
                      ['boardLarge', large],
                    ] as const
                  ).map(([word, [w, h]]) => ({
                    label: t(word),
                    checked: s.w === Math.min(w, columns) && s.h === h,
                    onPick: () => onResize(w, h),
                  })),
                  { label: t('boardLeft'), icon: ArrowLeftIcon, apart: true, onPick: () => onStep(ar ? 1 : -1, 0) },
                  { label: t('boardRight'), icon: ArrowRightIcon, onPick: () => onStep(ar ? -1 : 1, 0) },
                  { label: t('boardUp'), icon: ArrowUpIcon, onPick: () => onStep(0, -1) },
                  { label: t('boardDown'), icon: ArrowDownIcon, onPick: () => onStep(0, 1) },
                  { label: t('boardHide'), icon: MinusIcon, danger: true, apart: true, onPick: onHide },
                ]}
                button={(p) => (
                  <button type="button" className="bx-tool" aria-label={t('boardMenu', { name })} {...p}>
                    <DotsThreeIcon size={16} aria-hidden />
                  </button>
                )}
              />
            </div>
            <div className="bx-corner" title={t('boardResize', { name })} onPointerDown={(e) => onGrab(e, true)} {...follows}>
              <svg viewBox="0 0 56 56" aria-hidden>
                <path d="M43 18v2a23 23 0 0 1-23 23h-2" />
                <path d="M43 18v2a23 23 0 0 1-23 23h-2" />
              </svg>
            </div>
          </>
        )}
      </div>
    </section>
  );
}

/** A long press loosens the boxes, and does not count as a tap on what lies under it. */
function useLongPress(done: () => void, on: boolean) {
  const press = useRef<{ timer: number; x: number; y: number } | null>(null);
  const fired = useRef(false);
  const stop = () => {
    if (press.current) clearTimeout(press.current.timer);
    press.current = null;
  };
  useEffect(() => stop, []);
  if (!on) return { onClickCapture: swallow };
  function swallow(e: React.MouseEvent) {
    if (!fired.current) return;
    fired.current = false;
    e.preventDefault();
    e.stopPropagation();
  }
  return {
    onPointerDown: (e: PointerEvent) => {
      fired.current = false;
      // A window opened from the box is not the box.
      if (e.button || (e.target as Element).closest('dialog')) return;
      const timer = window.setTimeout(() => {
        press.current = null;
        fired.current = true;
        done();
      }, holdFor);
      press.current = { timer, x: e.clientX, y: e.clientY };
    },
    onPointerMove: (e: PointerEvent) => {
      const p = press.current;
      if (p && Math.hypot(e.clientX - p.x, e.clientY - p.y) > 10) stop();
    },
    onPointerUp: stop,
    onPointerCancel: stop,
    onClickCapture: swallow,
    // The browser's own menu would come up under the finger.
    onContextMenu: (e: React.MouseEvent) => (press.current || fired.current) && e.preventDefault(),
  };
}

/** Every box one can have, with a word on each; those already on the screen are said so. */
function Gallery({
  boxes,
  shown,
  onPick,
  onClose,
}: {
  boxes: OfficeBox[];
  shown: Set<OfficeBox>;
  onPick: (b: OfficeBox) => void;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const order = [...boxes.filter((b) => !shown.has(b)), ...boxes.filter((b) => shown.has(b))];
  const row = (b: OfficeBox, end: ReactNode) => {
    const { name, about, tone, icon } = boxLooks[b];
    return (
      <>
        <Square icon={icon} tone={tone} />
        <span>
          <b>{t(name)}</b>
          <small>{t(about)}</small>
        </span>
        {end}
      </>
    );
  };
  return (
    <Dialog title={t('boardAddTitle')} onClose={onClose}>
      <ul className="box gallery">
        {order.map((b) => (
          <li key={b}>
            {shown.has(b) ? (
              <div>{row(b, <em>{t('boardShown')}</em>)}</div>
            ) : (
              <button type="button" onClick={() => onPick(b)}>
                {row(
                  b,
                  <i className="plus" aria-hidden>
                    <PlusIcon size={18} />
                  </i>,
                )}
              </button>
            )}
          </li>
        ))}
      </ul>
    </Dialog>
  );
}
