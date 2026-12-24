import { type ReactNode, useEffect, useMemo, useRef, useState } from 'react';
import { useCleared } from '../app/data';
import { useSession } from '../app/session';
import { type Cleared, type ClearKind, clearKey } from '../data/models';
import { useI18n } from '../i18n';
import { TrashIcon } from './icons';
import { useAct } from './kit';

/** What to swipe away: its kind, its id, and the time it happened. */
export interface Clearable {
  kind: ClearKind;
  id: string;
  at: Date;
}

/** Leaves out what this account swiped away. */
export function useKept() {
  const cleared = useCleared();
  return useMemo(
    () =>
      <T,>(all: readonly T[], of: (x: T) => Clearable): T[] =>
        all.filter((x) => {
          const c = of(x);
          return c.at.getTime() > (cleared[clearKey(c.kind, c.id)] ?? 0);
        }),
    [cleared],
  );
}

/** Takes things out of this account's own lists, with a way back. */
export function useClear() {
  const { t } = useI18n();
  const { api, user } = useSession();
  const act = useAct();
  return (items: Clearable[]) => {
    const now: Cleared = Object.fromEntries(items.map((c) => [clearKey(c.kind, c.id), c.at.getTime()]));
    const back: Cleared = Object.fromEntries(Object.keys(now).map((k) => [k, 0]));
    return act(
      () => api.clear(user!.uid, now),
      t('removedToast', { count: items.length }),
      () => api.clear(user!.uid, back),
    );
  };
}

/** How far a row stays open, on its red button. */
const rest = 84;
/** Only one row is open at a time. */
let closeOpen: (() => void) | null = null;
const still = () => matchMedia('(prefers-reduced-motion: reduce)').matches;

type Tag = 'li' | 'div' | 'article';

/**
 * A row one can swipe away, as in the iPhone's Mail: a little opens the red
 * button, far or fast removes it. A mouse gets a small cross on the row, a
 * keyboard its Delete key.
 */
export function SwipeRow({
  as: As = 'div',
  clear: what,
  children,
  className = '',
}: {
  as?: Tag;
  /** Without it, a plain row. */
  clear?: Clearable;
  children: ReactNode;
  className?: string;
}) {
  if (!what) return <As className={className}>{children}</As>;
  return (
    <Swiped as={As} clear={what} className={className}>
      {children}
    </Swiped>
  );
}

function Swiped({
  as: As,
  clear: what,
  children,
  className,
}: {
  as: Tag;
  clear: Clearable;
  children: ReactNode;
  className: string;
}) {
  const { t } = useI18n();
  const clear = useClear();
  const row = useRef<HTMLElement>(null);
  const [open, setOpen] = useState(false);
  const drag = useRef<{ x: number; y: number; from: number; on: boolean; at: number; last: number; speed: number } | null>(null);
  const swiped = useRef(false);

  /** [by] is how much of the red shows, whichever way one reads. */
  const show = (by: number, moving = false) => {
    const el = row.current;
    if (!el) return;
    el.toggleAttribute('data-moving', moving);
    el.style.setProperty('--by', `${by}px`);
  };
  const close = () => {
    setOpen(false);
    show(0);
    if (closeOpen === close) closeOpen = null;
  };
  const latest = useRef(close);
  useEffect(() => {
    latest.current = close;
  });
  // A touch anywhere else closes it.
  useEffect(() => {
    if (!open) return;
    const out = (e: PointerEvent) => !row.current?.contains(e.target as Node) && latest.current();
    document.addEventListener('pointerdown', out, true);
    return () => document.removeEventListener('pointerdown', out, true);
  }, [open]);

  const remove = async () => {
    const el = row.current;
    if (!el) return;
    drag.current = null;
    setOpen(false);
    const h = el.offsetHeight;
    show(el.offsetWidth);
    if (el.animate && !still()) {
      const style = getComputedStyle(el);
      await el
        .animate(
          [
            { height: `${h}px`, marginBlock: style.marginBlock, paddingBlock: style.paddingBlock, opacity: 1, offset: 0.4 },
            { height: 0, minHeight: 0, marginBlock: 0, paddingBlock: 0, opacity: 0 },
          ],
          { duration: 420, easing: 'cubic-bezier(0.32, 0.72, 0, 1)', fill: 'forwards' },
        )
        .finished.catch(() => {});
    }
    if (!(await clear([what]))) {
      el.getAnimations?.().forEach((a) => a.cancel());
      show(0);
    }
  };

  const end = (e: React.PointerEvent) => {
    const d = drag.current;
    drag.current = null;
    if (!d?.on) return;
    // The click that ends the swipe comes at once, or not at all.
    setTimeout(() => (swiped.current = false), 50);
    const el = row.current!;
    const by = d.last;
    if (e.type !== 'pointercancel' && (by > el.offsetWidth * 0.5 || (by > rest && d.speed > 0.9))) return void remove();
    if (e.type !== 'pointercancel' && (by > rest * 0.6 || (by > 20 && d.speed > 0.4))) {
      setOpen(true);
      closeOpen = close;
      show(rest);
    } else close();
  };

  return (
    <As
      ref={row as never}
      className={`${className} swipe`}
      data-open={open || undefined}
      onPointerDown={(e: React.PointerEvent) => {
        swiped.current = false;
        if (e.button || !e.isPrimary) return;
        if ((e.target as HTMLElement).closest('.swipe-red, .swipe-x')) return;
        if (closeOpen && closeOpen !== close && !open) closeOpen();
        drag.current = { x: e.clientX, y: e.clientY, from: open ? rest : 0, on: false, at: e.timeStamp, last: 0, speed: 0 };
      }}
      onPointerMove={(e: React.PointerEvent) => {
        const d = drag.current;
        if (!d) return;
        const way = getComputedStyle(row.current!).direction === 'rtl' ? 1 : -1;
        const dx = (e.clientX - d.x) * way;
        const dy = e.clientY - d.y;
        if (!d.on) {
          if (Math.abs(dy) > 10 && Math.abs(dy) > Math.abs(dx)) return void (drag.current = null);
          if (Math.abs(dx) < 8 || Math.abs(dx) < Math.abs(dy)) return;
          if (dx < 0 && !d.from) return void (drag.current = null);
          d.on = true;
          swiped.current = true;
          row.current!.setPointerCapture?.(e.pointerId);
          getSelection()?.removeAllRanges();
        }
        const by = Math.max(0, d.from + dx);
        d.speed = (by - d.last) / Math.max(1, e.timeStamp - d.at);
        d.at = e.timeStamp;
        d.last = by;
        show(by, true);
      }}
      onPointerUp={end}
      onPointerCancel={end}
      onDragStart={(e: React.DragEvent) => e.preventDefault()}
      onClickCapture={(e: React.MouseEvent) => {
        if ((e.target as HTMLElement).closest('.swipe-red, .swipe-x')) return;
        // The end of a swipe is not a tap; a tap on an open row closes it.
        if (!swiped.current && !open) return;
        e.preventDefault();
        e.stopPropagation();
        if (!swiped.current) close();
        swiped.current = false;
      }}
      onKeyDown={(e: React.KeyboardEvent) => {
        if (e.key !== 'Delete') return;
        e.preventDefault();
        void remove();
      }}
    >
      {children}
      <button type="button" className="swipe-red" tabIndex={-1} aria-hidden={!open} onClick={() => void remove()}>
        <span>
          <TrashIcon size={20} aria-hidden />
          {t('remove')}
        </span>
      </button>
      <button type="button" className="swipe-x" aria-label={t('remove')} title={t('remove')} onClick={() => void remove()}>
        <TrashIcon size={15} aria-hidden />
      </button>
    </As>
  );
}
