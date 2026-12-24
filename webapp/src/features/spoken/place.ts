import { type CSSProperties, type KeyboardEvent, type PointerEvent, useRef, useState } from 'react';

/** Where the button was left: an edge, and how far down the free height. */
interface Place {
  left: boolean;
  down: number;
}
const key = 'ss.spoken.place';
const edge = 16;
/** Less than this is a tap, not a move. */
const slack = 8;
/** Let go this near its own place, it goes back into it. */
const homeward = 56;

function kept(): Place | null {
  try {
    const p = JSON.parse(localStorage.getItem(key) ?? 'null') as Place | null;
    return p && Number.isFinite(p.down) ? { left: !!p.left, down: Math.min(1, Math.max(0, p.down)) } : null;
  } catch {
    return null;
  }
}
function keep(p: Place | null) {
  try {
    if (p) localStorage.setItem(key, JSON.stringify(p));
    else localStorage.removeItem(key);
  } catch {
    // A browser that keeps nothing: it is back in its place next time.
  }
}

/** What stands at the foot of the page is never covered. */
const foot = () => {
  const bar = document.querySelector('.frame > .tabs')?.getBoundingClientRect();
  return bar?.height ? window.innerHeight - bar.top + 12 : edge;
};

/**
 * A round button that can be dragged and stays at the edge where it is let
 * go, as on an iPhone. The arrows move it too; Home brings it back.
 */
export function useMovable(onTap: () => void) {
  const [place, setPlace] = useState(kept);
  const [drag, setDrag] = useState<{ x: number; y: number } | null>(null);
  const from = useRef<{ x: number; y: number; box: DOMRect; home: DOMRect | null; moved: boolean } | null>(null);
  /** Its own place, measured while it stands there. */
  const home = useRef<DOMRect | null>(null);
  const skip = useRef(false);

  const settle = (p: Place | null) => {
    keep(p);
    setPlace(p);
  };
  const room = (height: number) => Math.max(1, window.innerHeight - edge - foot() - height);

  const style: CSSProperties | undefined = drag
    ? { inset: `${drag.y}px auto auto ${drag.x}px` }
    : place
      ? {
          inset: `calc(${edge}px + ${place.down} * (100dvh - var(--spoken-foot) - 64px - ${edge}px)) ${place.left ? 'auto' : `${edge}px`} auto ${place.left ? `${edge}px` : 'auto'}`,
        }
      : undefined;

  return {
    style,
    className: `${place || drag ? 'moved' : ''} ${drag ? 'dragged' : ''}`,
    onPointerDown: (e: PointerEvent<HTMLButtonElement>) => {
      if (e.button) return;
      const box = e.currentTarget.getBoundingClientRect();
      if (!place) home.current = box;
      from.current = { x: e.clientX, y: e.clientY, box, home: home.current, moved: false };
      e.currentTarget.setPointerCapture?.(e.pointerId);
    },
    onPointerMove: (e: PointerEvent<HTMLButtonElement>) => {
      const f = from.current;
      if (!f) return;
      const [dx, dy] = [e.clientX - f.x, e.clientY - f.y];
      if (!f.moved && Math.hypot(dx, dy) < slack) return;
      f.moved = true;
      setDrag({
        x: Math.min(window.innerWidth - f.box.width - 4, Math.max(4, f.box.left + dx)),
        y: Math.min(window.innerHeight - f.box.height - 4, Math.max(4, f.box.top + dy)),
      });
    },
    onPointerUp: () => {
      const f = from.current;
      from.current = null;
      if (!f?.moved || !drag) return;
      skip.current = true;
      setTimeout(() => (skip.current = false));
      setDrag(null);
      if (f.home && Math.hypot(drag.x - f.home.left, drag.y - f.home.top) < homeward) return settle(null);
      settle({
        left: drag.x + f.box.width / 2 < window.innerWidth / 2,
        down: Math.min(1, Math.max(0, (drag.y - edge) / room(f.box.height))),
      });
    },
    onPointerCancel: () => {
      from.current = null;
      setDrag(null);
    },
    onKeyDown: (e: KeyboardEvent) => {
      const now = place ?? { left: false, down: 1 };
      const next: Record<string, Place | null> = {
        ArrowLeft: { ...now, left: true },
        ArrowRight: { ...now, left: false },
        ArrowUp: { ...now, down: Math.max(0, now.down - 0.1) },
        ArrowDown: { ...now, down: Math.min(1, now.down + 0.1) },
        Home: null,
      };
      if (!(e.key in next)) return;
      e.preventDefault();
      settle(next[e.key]);
    },
    onClick: () => {
      if (!skip.current) onTap();
    },
  };
}
