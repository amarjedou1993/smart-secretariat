import { CaretLeftIcon, CaretRightIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useVisitorCategories } from '../../app/data';
import { type Appointment, endOf } from '../../data/models';
import { useI18n } from '../../i18n';
import { addDays, monthGridStart, sameDay } from '../../lib/time';
import { categoryTone } from '../../ui/kit';
import { lookOf } from '../events';

const cells = (month: Date) => Array.from({ length: 42 }, (_, i) => addDays(monthGridStart(month), i));
const shownPerDay = 3;

export function MonthView({
  month,
  items,
  onDay,
  onOpen,
}: {
  month: Date;
  items: Appointment[];
  onDay: (d: Date) => void;
  onOpen: (a: Appointment) => void;
}) {
  const i18n = useI18n();
  const { t, weekday, longDay, hm } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const days = cells(month);
  return (
    <div className="box cal">
      <div className="month">
        {days.slice(0, 7).map((d) => (
          <span key={d.getTime()} className="kicker">
            {weekday(d)}
          </span>
        ))}
        {days.map((d) => {
          const day = items.filter((a) => sameDay(a.start, d));
          const cls = [
            'month-day',
            d.getMonth() !== month.getMonth() && 'out',
            sameDay(d, now) && 'today',
          ];
          return (
            <div
              key={d.getTime()}
              className={cls.filter(Boolean).join(' ')}
              onClick={(e) => e.target === e.currentTarget && onDay(d)}
            >
              <button
                type="button"
                aria-label={`${longDay(d)} · ${t('appointmentsCount', { count: day.length })}`}
                onClick={() => onDay(d)}
              >
                {d.getDate()}
              </button>
              {day.slice(0, shownPerDay).map((a) => (
                <span
                  key={a.id}
                  className={`month-ev tone-${lookOf(a, cats.get(a.categoryId), i18n).tone}`}
                  onClick={() => onOpen(a)}
                >
                  <time>{hm(a.start)}</time>
                  <span className="clip">{a.visitorName}</span>
                </span>
              ))}
              {day.length > shownPerDay && <small className="muted">+ {day.length - shownPerDay}</small>}
            </div>
          );
        })}
      </div>
    </div>
  );
}

export function MiniMonth({
  day,
  items,
  onPick,
}: {
  day: Date;
  items: Appointment[];
  onPick: (d: Date) => void;
}) {
  const { t, month, weekday, longDay } = useI18n();
  const now = useNow();
  const [browsed, setBrowsed] = useState<Date | null>(null);
  const shown = browsed ?? day;
  const go = (n: number) => setBrowsed(new Date(shown.getFullYear(), shown.getMonth() + n, 1));
  const days = cells(shown);
  return (
    <section className="box pad">
      <div style={{ display: 'flex', alignItems: 'center', marginBlockEnd: 8 }}>
        <h3 style={{ flex: 1, fontSize: '1rem' }}>{month(shown)}</h3>
        <button type="button" className="fold" aria-label={t('previousMonth')} onClick={() => go(-1)}>
          <CaretLeftIcon size={16} weight="bold" className="flip" aria-hidden />
        </button>
        <button type="button" className="fold" aria-label={t('nextMonth')} onClick={() => go(1)}>
          <CaretRightIcon size={16} weight="bold" className="flip" aria-hidden />
        </button>
      </div>
      <div className="mini">
        {days.slice(0, 7).map((d) => (
          <span key={d.getTime()} aria-hidden>
            {weekday(d).charAt(0).toUpperCase()}
          </span>
        ))}
        {days.map((d) => (
          <button
            key={d.getTime()}
            type="button"
            className={`${d.getMonth() !== shown.getMonth() ? 'out' : ''} ${sameDay(d, now) ? 'today' : ''} ${
              items.some((a) => sameDay(a.start, d)) ? 'busy' : ''
            }`}
            aria-label={longDay(d)}
            aria-pressed={sameDay(d, day)}
            onClick={() => {
              setBrowsed(null);
              onPick(d);
            }}
          >
            {d.getDate()}
          </button>
        ))}
      </div>
    </section>
  );
}

export function DaySummary({
  day,
  items,
  onOpen,
}: {
  day: Date;
  items: Appointment[];
  onOpen: (a: Appointment) => void;
}) {
  const { t, pick, longDay, hm } = useI18n();
  const now = useNow();
  const { list } = useVisitorCategories();
  const next = items.find((a) => a.status === 'scheduled' && endOf(a) > now);
  return (
    <section className="box pad" style={{ marginBlockStart: 'var(--gap)' }}>
      <p className="muted" style={{ fontSize: '0.875rem' }}>
        {longDay(day)}
      </p>
      <h3 style={{ fontSize: '1.375rem', marginBlock: '2px 14px' }}>{t('appointmentsCount', { count: items.length })}</h3>
      {next && (
        <>
          <p className="kicker" style={{ marginBlockEnd: 8 }}>
            {t('nextAppointment')}
          </p>
          <button type="button" className="focus-card slot" style={{ width: '100%', padding: 14 }} onClick={() => onOpen(next)}>
            <span className="when" style={{ marginBlockEnd: 2 }}>
              <time style={{ fontSize: '1.25rem' }}>{hm(next.start)}</time>
              {next.start <= now && <small>{t('statusNow')}</small>}
            </span>
            <b style={{ fontSize: '1rem' }}>{next.visitorName}</b>
            <span className="muted" style={{ fontSize: '0.875rem' }}>
              {next.organisation}
            </span>
          </button>
        </>
      )}
      <ul style={{ marginBlockStart: 14, display: 'grid', gap: 8 }}>
        {list
          .map((c) => ({ c, n: items.filter((a) => a.categoryId === c.id).length }))
          .filter((x) => x.n)
          .map(({ c, n }) => (
            <li key={c.id} className={`legend tone-${categoryTone(c)}`}>
              <i aria-hidden />
              {pick(c.nameFr, c.nameAr)}
              <b>{n}</b>
            </li>
          ))}
      </ul>
    </section>
  );
}
