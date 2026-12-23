import { type ReactNode, type RefObject, useCallback, useLayoutEffect, useRef, useState } from 'react';

/** Runs [fit] after each drawing, and when the element or what it holds changes size. */
function useFit<T extends HTMLElement>(fit: (el: T) => void): RefObject<T | null> {
  const ref = useRef<T>(null);
  useLayoutEffect(() => fit(ref.current!));
  useLayoutEffect(() => {
    if (typeof ResizeObserver === 'undefined') return;
    const el = ref.current!;
    const seen = new ResizeObserver(() => fit(el));
    seen.observe(el);
    for (const c of el.children) seen.observe(c);
    // The letters may arrive after the page.
    document.fonts?.ready.then(() => el.isConnected && fit(el));
    return () => seen.disconnect();
  }, [fit]);
  return ref;
}

/** Air over and under each line, at most. */
const airiest = 14;

function fitRows(list: HTMLElement) {
  const rows = [...list.children] as HTMLElement[];
  const room = list.clientHeight;
  let used = 0;
  let n = 0;
  let open = true;
  for (const r of rows) {
    const h = r.offsetHeight;
    open &&= used + h <= room + 0.5;
    r.toggleAttribute('data-out', !open);
    if (open) {
      used += h;
      n++;
    }
  }
  // Lines left out: those shown share the height that is left, so the box
  // looks full, not cut short.
  const air = open || !n ? 0 : Math.max(0, Math.min(airiest, (room - 8 - used) / (2 * n)));
  list.style.setProperty('--air', `${air}px`);
}

/**
 * A list in a box of a set height: only the lines that fit whole, never one
 * cut in two. The others are out of reach of the eye, the finger and the
 * screen reader alike; the count in the title says how many there are.
 */
export function WholeRows({ className = '', children }: { className?: string; children: ReactNode }) {
  const ref = useFit<HTMLUListElement>(fitRows);
  return (
    <ul ref={ref} className={`whole ${className}`}>
      {children}
    </ul>
  );
}

function shrink(el: HTMLElement) {
  const inner = el.firstElementChild as HTMLElement;
  const k = Math.min(1, el.clientHeight / Math.max(1, inner.offsetHeight), el.clientWidth / Math.max(1, inner.offsetWidth));
  inner.style.scale = k < 1 ? `${k}` : '';
}

/** Words at the foot of their room, smaller before they are cut. */
export function Shrunk({ children, inline }: { children: ReactNode; inline?: boolean }) {
  const ref = useFit<HTMLDivElement>(shrink);
  if (inline)
    return (
      <span ref={ref} className="shrunk">
        <span>{children}</span>
      </span>
    );
  return (
    <div ref={ref} className="shrunk">
      <div>{children}</div>
    </div>
  );
}

/** The room an element has, in its own pixels, however enlarged. */
export function useRoom<T extends HTMLElement>(): [(el: T | null) => void, { width: number; height: number }] {
  const [room, setRoom] = useState({ width: 0, height: 0 });
  const seen = useRef<ResizeObserver | null>(null);
  const ref = useCallback((el: T | null) => {
    seen.current?.disconnect();
    if (!el) return;
    const read = () => {
      const [width, height] = [el.clientWidth, el.clientHeight];
      setRoom((r) => (r.width === width && r.height === height ? r : { width, height }));
    };
    read();
    if (typeof ResizeObserver === 'undefined') return;
    seen.current = new ResizeObserver(read);
    seen.current.observe(el);
  }, []);
  return [ref, room];
}
