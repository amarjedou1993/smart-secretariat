import {
  CalendarBlankIcon,
  CalendarDotsIcon,
  CaretLeftIcon,
  CaretRightIcon,
  ColumnsIcon,
  FunnelSimpleIcon,
  PlusIcon,
  PrinterIcon,
  RowsIcon,
} from '@phosphor-icons/react';
import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { useAppointments, useToday, useVisitorCategories } from '../../app/data';
import { useHead } from '../../app/words';
import type { Appointment } from '../../data/models';
import { useI18n } from '../../i18n';
import { useMedia } from '../../lib/media';
import { addDays, dateValue, fromValues, mondayOf, monthGridStart, sameDay } from '../../lib/time';
import { Button, categoryTone, Loaded, Menu, RoundButton, Segmented } from '../../ui/kit';
import { HijriLine, PageHeader, useHijri } from '../../ui/tools';
import { AppointmentDetail } from './AppointmentDetail';
import { AppointmentEditor } from './AppointmentEditor';
import { ProtocolLine } from '../protocol';
import { DaySheet } from './DaySheet';
import { DaySummary, MiniMonth, MonthView } from './MonthView';
import { PhoneDay } from './PhoneDay';
import { Timeline, weekOf } from './Timeline';

type View = 'day' | 'week' | 'month';

/** The view, the day and the opened appointment live in the address. */
export function AgendaPage() {
  const { t, pick, fullDay, shortDay, month } = useI18n();
  const head = useHead();
  const today = useToday();
  const hijri = useHijri();
  const phone = useMedia('(max-width: 767px)');
  const [params, setParams] = useSearchParams();
  const [adding, setAdding] = useState<Date | true | null>(null);
  const [hidden, setHidden] = useState<ReadonlySet<string>>(new Set());
  const { list } = useVisitorCategories();

  const asked = params.get('v') as View | null;
  const wanted: View = asked && ['day', 'week', 'month'].includes(asked) ? asked : 'day';
  const view = phone && wanted === 'week' ? 'day' : wanted;
  const day = fromValues(params.get('d') ?? '', '00:00') ?? today;
  const opened = params.get('id');
  const set = (next: { v?: View; d?: Date; id?: string | null }) =>
    setParams(
      (p) => {
        if (next.v) p.set('v', next.v);
        if (next.d) p.set('d', dateValue(next.d));
        if (next.id) p.set('id', next.id);
        else p.delete('id');
        return p;
      },
      { replace: true },
    );

  // Six weeks around the month: every view and the small month read them.
  const live = useAppointments(monthGridStart(day), 42);
  const all = (live.data ?? []).filter((a) => a.status !== 'cancelled');
  const items = all.filter((a) => !hidden.has(a.categoryId));
  const on = (d: Date) => items.filter((a) => sameDay(a.start, d));
  // Opened from another page: it may be outside the weeks on screen.
  const nearToday = useAppointments(today, 1).data ?? [];
  const current = [...(live.data ?? []), ...nearToday].find((a) => a.id === opened);

  const monday = mondayOf(day);
  const step = (n: number) =>
    set({
      d:
        view === 'month'
          ? new Date(day.getFullYear(), day.getMonth() + n, 1)
          : addDays(day, view === 'week' || phone ? 7 * n : n),
    });
  const title =
    view === 'month'
      ? month(day)
      : phone && monday.getMonth() === addDays(monday, 6).getMonth()
        ? `${monday.getDate()} – ${shortDay(addDays(monday, 6)).replace(/^\S+\s/, '')}`
        : view === 'week' || phone
        ? `${shortDay(monday).replace(/^\S+\s/, '')} – ${shortDay(addDays(monday, 6)).replace(/^\S+\s/, '')}`
        : fullDay(day);
  const names: Record<View, [string, string]> = {
    day: ['previousDay', 'nextDay'],
    week: ['previousWeek', 'nextWeek'],
    month: ['previousMonth', 'nextMonth'],
  };
  const [before, after] = names[phone && view === 'day' ? 'week' : view];
  const open = (a: Appointment) => set({ id: a.id });

  const filter = (
    <Menu
      label={t('agendaFilter')}
      items={list.map((c) => ({
        label: pick(c.nameFr, c.nameAr),
        dot: categoryTone(c),
        checked: !hidden.has(c.id),
        keepOpen: true,
        onPick: () => {
          const next = new Set(hidden);
          if (!next.delete(c.id)) next.add(c.id);
          setHidden(next);
        },
      }))}
      button={(p) => <RoundButton icon={FunnelSimpleIcon} label={t('agendaFilter')} badge={hidden.size} {...p} />}
    />
  );

  return (
    <>
      <PageHeader title={t('agendaTitle', { head })} subtitle={t('agendaSubtitle')} />
      <div className="toolbar">
        <RoundButton icon={CaretLeftIcon} flip label={t(before)} onClick={() => step(-1)} />
        <RoundButton icon={CaretRightIcon} flip label={t(after)} onClick={() => step(1)} />
        <h2 className="agenda-title grow">
          {title}
        </h2>
        {phone ? (
          <>
            <RoundButton
              icon={view === 'month' ? CalendarBlankIcon : CalendarDotsIcon}
              label={t(view === 'month' ? 'agendaViewDay' : 'agendaViewMonth')}
              onClick={() => set({ v: view === 'month' ? 'day' : 'month' })}
            />
            <RoundButton icon={PlusIcon} label={t('newAppointment')} onClick={() => addSuggested(day)} />
          </>
        ) : (
          <>
            {!sameDay(day, today) && (
              <Button kind="ghost" onClick={() => set({ d: today })}>
                {t('today')}
              </Button>
            )}
            <RoundButton icon={PrinterIcon} label={t('daySheetPrint')} onClick={() => window.print()} />
            {filter}
            <Segmented
              label={t('navAgenda')}
              value={view}
              onChange={(v) => set({ v })}
              options={[
                { value: 'day', label: t('agendaViewDay'), icon: RowsIcon },
                { value: 'week', label: t('agendaViewWeek'), icon: ColumnsIcon },
                { value: 'month', label: t('agendaViewMonth'), icon: CalendarDotsIcon },
              ]}
            />
            <Button icon={PlusIcon} onClick={() => addSuggested(day)}>
              {t('newAppointment')}
            </Button>
          </>
        )}
      </div>
      {!phone && view !== 'month' && hijri(day) && <HijriLine date={hijri(day)!} />}
      {view === 'day' && !phone && <ProtocolLine day={day} />}
      <Loaded live={live}>
        {() =>
          view === 'month' ? (
            <MonthView month={day} items={items} onDay={(d) => set({ v: 'day', d })} onOpen={open} />
          ) : phone ? (
            <PhoneDay day={day} week={weekOf(monday)} on={on} onDay={(d) => set({ d })} onOpen={open} filter={filter} />
          ) : view === 'week' ? (
            <Timeline
              days={weekOf(monday)}
              items={items.filter((a) => a.start >= monday && a.start < addDays(monday, 7))}
              onOpen={open}
              onAdd={setAdding}
              onDay={(d) => set({ v: 'day', d })}
            />
          ) : (
            <div className="agenda">
              <Timeline days={[day]} items={on(day)} onOpen={open} onAdd={setAdding} onDay={() => {}} />
              <aside>
                <MiniMonth day={day} items={items} onPick={(d) => set({ d })} />
                <DaySummary day={day} items={on(day)} onOpen={open} />
              </aside>
            </div>
          )
        }
      </Loaded>
      <DaySheet day={day} items={all.filter((a) => sameDay(a.start, day))} />
      {current && <AppointmentDetail key={current.id} appointment={current} onClose={() => set({ id: null })} />}
      {adding && <AppointmentEditor start={adding === true ? undefined : adding} onClose={() => setAdding(null)} />}
    </>
  );

  /** Today: the next free half hour. Another day: nine o'clock. */
  function addSuggested(d: Date) {
    if (sameDay(d, today) || d < today) setAdding(true);
    else setAdding(new Date(d.getFullYear(), d.getMonth(), d.getDate(), 9));
  }
}
