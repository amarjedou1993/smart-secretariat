import type { ReactNode } from 'react';
import { useNow } from '../../app/clock';
import {
  useAppointments,
  useInstructions,
  useMeetings,
  usePeople,
  useToday,
  useVisitorCategories,
  useVisits,
  useWaitingFolders,
} from '../../app/data';
import { useSession } from '../../app/session';
import { instructionName } from '../../app/words';
import { endOf, isInstructionLate, isInstructionOpen } from '../../data/models';
import { useI18n } from '../../i18n';
import { facts } from '../../lib/facts';
import type { List } from '../../lib/spoken/orders';
import { dateValue, sameDay } from '../../lib/time';
import { SignatureIcon, UsersFourIcon } from '../../ui/icons';
import { categoryIcon, categoryTone, Portrait, Tile } from '../../ui/kit';
import { lookOf } from '../events';
import { priorityTone } from '../folders/folder';

interface Row {
  id: string;
  picture: ReactNode;
  title: string;
  detail: string;
  mark?: string;
  late?: boolean;
}
export interface Answer {
  title: string;
  sub?: string;
  rows: Row[];
  /** Where the whole of it is. */
  to: string;
}

/** Shown without scrolling; the rest is one tap away. */
export const rowsShown = 4;

/** The answer to a question, read in the panel itself. */
export function useAnswer(list: List, day: Date | undefined): Answer {
  const i18n = useI18n();
  const { t, hm, waited, duration, longDay, pick, dayTime, shortDue } = i18n;
  const { office } = useSession();
  const now = useNow();
  const today = useToday();
  const { byId } = useVisitorCategories();
  const visits = useVisits().data ?? [];
  const folders = useWaitingFolders();
  const instructions = useInstructions().data ?? [];
  const people = usePeople().data ?? [];
  const agenda = useAppointments(list === 'day' && day ? day : today, list === 'day' ? 1 : 31).data ?? [];
  const meetings = useMeetings().data ?? [];

  if (list === 'waiting') {
    const waiting = visits.filter((v) => v.status === 'waiting').sort((a, b) => a.rank - b.rank);
    return {
      title: t('spokenWaiting', { count: waiting.length }),
      to: '/visitors',
      rows: waiting.map((v) => {
        const c = byId.get(v.categoryId);
        return {
          id: v.id,
          picture: <Tile icon={categoryIcon(c)} tone={categoryTone(c)} />,
          title: v.visitorName,
          detail: facts([v.organisation]) || v.purpose || '',
          mark: waited(v.arrivedAt, now),
          late: !!v.urgent,
        };
      }),
    };
  }
  if (list === 'sign') {
    return {
      title: t('spokenSign', { count: folders.length }),
      to: '/folders',
      rows: folders.map((f) => ({
        id: f.id,
        picture: <Tile icon={SignatureIcon} tone={f.priority === 'normal' ? 'folders' : priorityTone[f.priority]} />,
        title: f.subject,
        detail: pick(f.fromNameFr, f.fromNameAr),
        mark: f.dueAt ? shortDue(f.dueAt) : undefined,
        late: !!f.dueAt && f.dueAt < now,
      })),
    };
  }
  if (list === 'instructions') {
    const open = instructions
      .filter((i) => i.hostId === office && isInstructionOpen(i))
      .sort((a, b) => (a.dueAt?.getTime() ?? Infinity) - (b.dueAt?.getTime() ?? Infinity));
    return {
      title: t('spokenTasks', { count: open.length }),
      to: '/instructions',
      rows: open.map((i) => ({
        id: i.id,
        picture: <Portrait person={people.find((p) => p.id === i.toPersonId)} name={i.toName} />,
        title: instructionName(i, i18n),
        detail: i.toName,
        mark: isInstructionLate(i, now) ? t('late') : i.dueAt ? shortDue(i.dueAt) : undefined,
        late: isInstructionLate(i, now),
      })),
    };
  }
  const events = [
    ...agenda
      .filter((a) => a.status !== 'cancelled')
      .map((a) => {
        const look = lookOf(a, byId.get(a.categoryId), i18n);
        return {
          id: a.id,
          start: a.start,
          end: endOf(a),
          picture: <Tile icon={look.icon} tone={look.tone} />,
          title: a.visitorName,
          detail: facts([a.organisation || a.subject || a.location]),
        };
      }),
    ...meetings
      .filter((m) => !m.cancelled && (list === 'next' ? m.start >= today : sameDay(m.start, day ?? today)))
      .map((m) => ({
        id: m.id,
        start: m.start,
        end: endOf(m),
        picture: <Tile icon={UsersFourIcon} tone="info" />,
        title: m.title,
        detail: m.location || t('homeMeeting'),
      })),
  ].sort((a, b) => a.start.getTime() - b.start.getTime());
  if (list === 'next') {
    const [first] = events.filter((e) => e.start > now);
    return {
      title: t(first ? 'spokenNext' : 'spokenNextNone'),
      sub:
        first &&
        (sameDay(first.start, now)
          ? t('spokenLeft', { time: duration((first.start.getTime() - now.getTime()) / 60_000) })
          : undefined),
      to: '/agenda',
      rows: first ? [{ ...first, mark: sameDay(first.start, now) ? hm(first.start) : dayTime(first.start) }] : [],
    };
  }
  const d = day ?? today;
  // What is over today is no longer news.
  const left = events.filter((e) => e.end > now);
  return {
    title: longDay(d),
    sub: left.length ? undefined : t('spokenDayNone'),
    to: `/agenda?v=day&d=${dateValue(d)}`,
    rows: left.map((e) => ({ ...e, mark: hm(e.start) })),
  };
}
