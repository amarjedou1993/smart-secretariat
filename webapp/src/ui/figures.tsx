import type { Icon } from '@phosphor-icons/react';
import type { ReactNode } from 'react';
import { Link } from 'react-router';
import { BoxTitle, type Tone } from './kit';

/** A small box with one large figure; it opens its page. */
export function FigureTile({
  icon,
  tone,
  label,
  value,
  unit,
  side,
  end,
  to,
  children,
}: {
  icon: Icon;
  tone: Tone;
  label: string;
  value: ReactNode;
  unit?: string;
  /** Before the figure: a ring. */
  side?: ReactNode;
  /** After it, on a tile twice as wide: a small chart. */
  end?: ReactNode;
  to?: string;
  /** Under the figure. */
  children?: ReactNode;
}) {
  const inside = (
    <>
      <BoxTitle icon={icon} tone={tone}>
        {label}
      </BoxTitle>
      <div className="figure">
        {side}
        <div>
          <p>
            <strong>{value}</strong> {unit}
          </p>
          {children}
        </div>
        {end}
      </div>
    </>
  );
  const look = `box figure-tile ${end ? 'wide' : ''}`;
  return to ? (
    <Link className={look} to={to}>
      {inside}
    </Link>
  ) : (
    <div className={look}>{inside}</div>
  );
}

/** What is left of a whole, beside the words that say it. */
export function Ring({ part, tone }: { part: number; tone: Tone }) {
  const r = 26;
  const round = 2 * Math.PI * r;
  return (
    <svg className={`ring-chart tone-${tone}`} viewBox="0 0 64 64" aria-hidden>
      <circle cx="32" cy="32" r={r} />
      {part > 0 && <circle cx="32" cy="32" r={r} strokeDasharray={`${Math.min(part, 1) * round} ${round}`} />}
    </svg>
  );
}

export interface DayBar {
  letter: string;
  /** Read out, and shown under the pointer. */
  label: string;
  done: number;
  total: number;
}
/** One bar a day: what is due, and in full colour what is done. */
export function WeekBars({ label, days, tone }: { label: string; days: DayBar[]; tone: Tone }) {
  const top = Math.max(1, ...days.map((d) => d.total));
  return (
    <div className={`week-bars tone-${tone}`} role="img" aria-label={`${label}. ${days.map((d) => d.label).join(', ')}`}>
      {days.map((d) => (
        <span key={d.label} title={d.label} aria-hidden>
          <i className="track">
            <i style={{ height: `${(d.total / top) * 100}%` }}>
              <i style={{ height: d.total ? `${(d.done / d.total) * 100}%` : 0 }} />
            </i>
          </i>
          {d.letter}
        </span>
      ))}
    </div>
  );
}
