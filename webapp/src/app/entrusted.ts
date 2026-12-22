import { useMemo } from 'react';
import { eventOf, sharedAppointment, sharedMeeting } from '../data/events';
import {
  type AlertType,
  defaultSounds,
  endOf,
  type Grant,
  type OfficeId,
  type Permission,
  type Person,
  type SharedEvent,
  type Speech,
} from '../data/models';
import { canManageAgenda, isPrincipal, onlyMySpace } from '../data/roles';
import { addDays } from '../lib/time';
import { play } from '../lib/sounds';
import { useNow } from './clock';
import { useAppointments, useKey, useMeetings, useModules, usePeople, useToday } from './data';
import { type Live, useLive } from './live';
import { useSession } from './session';

/** Speeches, the calendars staff are entrusted with, « Faire venir » and sounds. */

/** How far ahead the speeches and the shared calendar look. */
const daysAhead = 21;
const offices: OfficeId[] = ['minister', 'sg'];
const noGrants: Grant[] = [];

/** What the super-admin entrusted to the signed-in member of staff. */
function useGiven(): Live<Grant[]> {
  const { api, user } = useSession();
  const staff = !!user?.personId && onlyMySpace(user.role);
  return useLive(useKey('grants/mine', staff), () => api.myGrants(user!.personId));
}
/** The same, with what the function itself gives. */
function useMyGrants(): readonly Grant[] {
  const given = useGiven().data ?? noGrants;
  const role = useSession().user?.role;
  return useMemo(
    () =>
      role === 'cabinetDirector'
        ? // Coordinates the Minister's office: sees all of it.
          [...new Set<Grant>([...given, 'protocol:minister', 'speeches:minister'])]
        : given,
    [role, given],
  );
}

export interface Rights {
  /** Offices whose calendar takes this person's events. */
  adds: OfficeId[];
  /** Offices whose speeches they read, then send. */
  reads: OfficeId[];
  sends: OfficeId[];
  /** Not known yet: a page they may have is not refused. */
  pending?: boolean;
}
/** What the signed-in person may do with the speeches and the events of each office. */
export function useRights(): Rights {
  const { user, office } = useSession();
  const on = useModules();
  const live = useGiven();
  const given = live.data ?? noGrants;
  const grants = useMyGrants();
  const speeches = on('speeches');
  if (user && canManageAgenda(user.role)) {
    const own = speeches ? [office] : [];
    return { adds: [office], reads: own, sends: own };
  }
  const has = (from: readonly Grant[], what: Permission) =>
    offices.filter((o) => (o === 'minister' || on('sgOffice')) && from.includes(`${what}:${o}`));
  return {
    pending: !!user?.personId && onlyMySpace(user.role) && !live.data && !live.error,
    adds: has(grants, 'protocol'),
    reads: speeches ? has(grants, 'speeches') : [],
    // Always by name, even for the Directeur de Cabinet.
    sends: speeches ? has(given, 'speeches') : [],
  };
}

/** Every version of an office's speeches, newest first; nothing for who may not read them. */
export function useSpeeches(office: OfficeId) {
  const { api } = useSession();
  const may = useRights().reads.includes(office);
  return useLive(useKey(`speeches/${office}`, may), () => api.speeches(office));
}
/** The versions for one event, the current one first. */
export function useVersions(event: Pick<SharedEvent, 'id' | 'hostId'>): Speech[] {
  const all = useSpeeches(event.hostId).data ?? [];
  return all.filter((s) => eventOf(s) === event.id).sort((a, b) => b.number - a.number);
}

/** What an office has ahead, as far as the signed-in person may see it. */
export function useUpcoming(office: OfficeId): Live<SharedEvent[]> {
  const { api, user } = useSession();
  const today = useToday();
  const grants = useMyGrants();
  const own = !!user && canManageAgenda(user.role);
  const mine = useOwnUpcoming(own);
  const entrusted = grants.some((g) => g.endsWith(`:${office}`));
  const shared = useLive(
    useKey(`calendar/${office}/${today.getTime()}/${grants.join()}`, !own && entrusted),
    () => api.sharedCalendar(office, today, daysAhead, grants),
  );
  return own ? mine : shared;
}
function useOwnUpcoming(on: boolean): Live<SharedEvent[]> {
  const today = useToday();
  const agenda = useAppointments(today, daysAhead, on);
  const meetings = useMeetings().data;
  return useMemo(() => {
    const to = addDays(today, daysAhead);
    return {
      ...agenda,
      data: agenda.data && [
        ...agenda.data
          .filter((a) => a.status !== 'cancelled')
          .map((a) => sharedAppointment(a, a.status === 'scheduled')),
        ...(meetings ?? []).filter((m) => !m.cancelled && m.start >= today && m.start < to).map(sharedMeeting),
      ].sort((a, b) => a.start.getTime() - b.start.getTime()),
    };
  }, [agenda, meetings, today]);
}

export interface SpeechEvent {
  event: SharedEvent;
  /** The current version; none: still expected. */
  speech?: Speech;
}
/** The events of an office that need a speech, or already have one. */
export function useSpeechEvents(office: OfficeId): Live<SpeechEvent[]> {
  const now = useNow();
  const live = useUpcoming(office);
  const speeches = useSpeeches(office).data;
  return useMemo(() => {
    const current = new Map<string, Speech>();
    for (const s of speeches ?? []) {
      if ((current.get(eventOf(s))?.number ?? 0) < s.number) current.set(eventOf(s), s);
    }
    return {
      ...live,
      data: live.data
        ?.filter((e) => e.title !== undefined && endOf(e) > now && (e.speechWanted || current.has(e.id)))
        .map((event) => ({ event, speech: current.get(event.id) })),
    };
  }, [live, speeches, now]);
}

/**
 * Whom the head of an office calls in with one tap: their own secretariat
 * (null), and the closest members of staff.
 */
export function useCallTargets(): (Person | null)[] {
  const { user, office } = useSession();
  const people = usePeople().data;
  if (!user || !isPrincipal(user.role)) return [];
  const close = (p: Person) =>
    office === 'minister'
      ? p.role === 'secretaryGeneral' || p.role === 'cabinetDirector'
      : p.role === 'adviser' && p.attachedTo === 'sg';
  return [null, ...(people ?? []).filter((p) => p.canBeSummoned !== false && close(p))];
}

export function useSounds() {
  const { api, user } = useSession();
  return useLive(useKey('sounds'), () => api.sounds(user!.uid)).data ?? defaultSounds;
}
/** Rings with the sound this person chose for that kind of alert. */
export function useRing() {
  const sounds = useSounds();
  return (type: AlertType) => play(sounds[type]);
}
