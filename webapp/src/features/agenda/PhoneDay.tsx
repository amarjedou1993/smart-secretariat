import { CaretRightIcon, CoffeeIcon, MosqueIcon, SunHorizonIcon } from '@phosphor-icons/react';
import { Fragment, type ReactNode } from 'react';
import { useNow } from '../../app/clock';
import { useSettings, useVisitorCategories } from '../../app/data';
import { type Appointment, endOf } from '../../data/models';
import { useI18n } from '../../i18n';
import { fridayPrayer, sameDay } from '../../lib/time';
import { Empty, Pill } from '../../ui/kit';
import { AppointmentPill } from '../events';
import { HijriLine, useHijri } from '../../ui/tools';
import { ProtocolLine } from '../protocol';
import { freeBetween } from './Timeline';

/** The week as seven buttons, then the day as a list. */
export function PhoneDay({
  day,
  week,
  on,
  onDay,
  onOpen,
  filter,
}: {
  day: Date;
  week: Date[];
  on: (d: Date) => Appointment[];
  onDay: (d: Date) => void;
  onOpen: (a: Appointment) => void;
  filter: ReactNode;
}) {
  const { t, weekday, longDay, hm, duration, range } = useI18n();
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const hijri = useHijri()(day);
  const prayer = fridayPrayer(day, useSettings());
  const items = on(day);
  return (
    <>
      <div className="week-strip">
        {week.map((d) => {
          const n = on(d).length;
          return (
            <button
              key={d.getTime()}
              type="button"
              aria-pressed={sameDay(d, day)}
              aria-label={`${longDay(d)} · ${t('appointmentsCount', { count: n })}`}
              onClick={() => onDay(d)}
            >
              <span>{weekday(d)}</span>
              <b>{d.getDate()}</b>
              <i>{'•'.repeat(Math.min(n, 4))}</i>
            </button>
          );
        })}
      </div>
      {hijri && <HijriLine date={hijri} />}
      <div className="day-title">
        <h2 className="group-title">{longDay(day)}</h2>
        <span className="muted">{t('appointmentsCount', { count: items.length })}</span>
        {filter}
      </div>
      <ProtocolLine day={day} />
      {prayer && (
        <p className="note tone-muted" style={{ marginBlockEnd: 10 }}>
          <MosqueIcon size={18} weight="bold" aria-hidden />
          {t('fridayPrayer')} · {range(prayer.start, prayer.end)}
        </p>
      )}
      {items.length ? (
        <div className="phone-day">
          {items.map((a, i) => {
            const live = a.status === 'scheduled' && a.start <= now && now < endOf(a);
            const free = i > 0 ? freeBetween(items[i - 1], a) : 0;
            return (
              <Fragment key={a.id}>
                {free >= 30 && (
                  <p className="free">
                    <CoffeeIcon size={16} weight="bold" aria-hidden />
                    {t('agendaFree', { duration: duration(free) })}
                  </p>
                )}
                <button type="button" className={`phone-ev ${live ? 'live' : ''}`} onClick={() => onOpen(a)}>
                  <span>
                    <time>{hm(a.start)}</time>
                    <small>{duration(a.minutes)}</small>
                  </span>
                  <span style={{ minWidth: 0 }}>
                    <b dir="auto">{a.visitorName}</b>
                    <small dir="auto">{a.organisation || a.location}</small>
                    <span className="chips">
                      <AppointmentPill appointment={a} category={cats.get(a.categoryId)} />
                      {live && (
                        <Pill tone="accent" dot>
                          {t('statusNow')}
                        </Pill>
                      )}
                    </span>
                  </span>
                  <CaretRightIcon size={18} weight="bold" className="flip muted" aria-hidden />
                </button>
              </Fragment>
            );
          })}
        </div>
      ) : (
        <div className="box">
          <Empty icon={SunHorizonIcon}>{t('noAppointments')}</Empty>
        </div>
      )}
    </>
  );
}
