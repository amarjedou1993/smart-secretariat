import { useMemo, useSyncExternalStore } from 'react';
import type { Api, Watch } from '../data/api';
import {
  type AppModule,
  type AppUser,
  type Cleared,
  compareFolders,
  defaultSettings,
  isMeetingLive,
  type OfficeId,
  type Presence,
  type VisitorCategory,
} from '../data/models';
import { isSummonFor } from '../data/events';
import { isCallMine, isMissedBy } from '../data/lines';
import { canManageDirectory, deskOf, handlesAudiences, isPrincipal, isStaff, principalOf, seesVisitors } from '../data/roles';
import { addDays, startOfDay } from '../lib/time';
import { useNow } from './clock';
import { type Live, useLive } from './live';
import { useSession } from './session';

/** The live lists, shaped the way the screens use them. */

/** Prefixes a query with the user, so two people never share an answer. */
export function useKey(name: string, on = true): string | null {
  const { user } = useSession();
  return user && on ? `${user.uid}/${name}` : null;
}

export function useSettings() {
  const { api } = useSession();
  return useLive(useKey('settings'), () => api.settings()).data ?? defaultSettings;
}
export function useModules() {
  const off = useSettings().modulesOff;
  return (m: AppModule) => !off.includes(m);
}

export function usePeople() {
  const { api } = useSession();
  return useLive(useKey('people'), () => api.people());
}
export function useStaffCategories() {
  const { api } = useSession();
  return useLive(useKey('staffCategories'), () => api.staffCategories());
}
export function useDirectorates() {
  const { api } = useSession();
  return useLive(useKey('directorates'), () => api.directorates());
}
export function useOrgans() {
  const { api } = useSession();
  return useLive(useKey('organs'), () => api.organs());
}
export function useVisitorCategories() {
  const { api } = useSession();
  const { data } = useLive(useKey('visitorCategories'), () => api.visitorCategories());
  return useMemo(
    () => ({
      list: data ?? [],
      byId: new Map<string, VisitorCategory>((data ?? []).map((c) => [c.id, c])),
    }),
    [data],
  );
}
/** Super-admin's lists; nobody else may read them. */
function useAdminKey(name: string) {
  return useKey(name, useSession().user?.role === 'superAdmin');
}
export function useAccounts() {
  const { api } = useSession();
  return useLive(useAdminKey('accounts'), () => api.accounts());
}
export function useDevices() {
  const { api } = useSession();
  return useLive(useAdminKey('devices'), () => api.devices());
}
export function useAudit() {
  const { api } = useSession();
  return useLive(useAdminKey('audit'), () => api.audit());
}
export function useLastBackup() {
  const { api } = useSession();
  return useLive(useAdminKey('backup'), () => api.lastBackup()).data ?? null;
}

/**
 * Everyone's status. Whoever said yes to a meeting under way shows « in a
 * meeting » by itself, unless they set themselves absent.
 */
export function usePresence(): Record<string, Presence> {
  const { api } = useSession();
  const stored = useLive(useKey('presence'), () => api.presence()).data;
  const office = useMeetings().data;
  const mine = useMyMeetings().data;
  const now = useNow();
  return useMemo(() => {
    const all = { ...stored };
    for (const m of office ?? mine ?? []) {
      if (!isMeetingLive(m, now)) continue;
      for (const i of m.invitees) {
        if (i.response === 'present' && all[i.personId] !== 'away') all[i.personId] = 'meeting';
      }
    }
    return all;
  }, [stored, office, mine, now]);
}

/** The directory's keepers: hidden people and portraits to approve. */
export function useAllPeople() {
  const { api, user } = useSession();
  return useLive(useKey('allPeople', !!user && canManageDirectory(user.role)), () => api.allPeople());
}
export function usePhotoRequests() {
  const { api, user } = useSession();
  return useLive(useKey('photoRequests', !!user && canManageDirectory(user.role)), () => api.photoRequests());
}

// ---- What is addressed to one person ------------------------------------------

/** An account without a card in the directory has nothing of its own: an empty list, not an endless wait. */
function useMine<T>(name: string, watch: (api: Api, user: AppUser) => Watch<T[]>, module?: AppModule): Live<T[]> {
  const { api, user } = useSession();
  const live = useLive(useMyKey(name, module), () => watch(api, user!));
  return user && !user.personId ? nothing : live;
}
const nothing: Live<never[]> = { data: [], error: null };

function useMyKey(name: string, module?: AppModule) {
  const { user } = useSession();
  const on = useModules();
  return useKey(`my/${name}`, !!user?.personId && isStaff(user.role) && (!module || on(module)));
}
/** The signed-in person's own card, if they have one. */
export function useMe() {
  const { user } = useSession();
  return usePeople().data?.find((p) => p.id === user?.personId);
}
export const useMyAudiences = () => useMine('audiences', (api, user) => api.myAudiences(user.uid), 'audiences');
export const useMyInstructions = () => useMine('instructions', (api, user) => api.myInstructions(user.personId), 'instructions');
export const useMyMeetings = () => useMine('meetings', (api, user) => api.myMeetings(user.personId), 'meetings');
export function useMyFolders() {
  const { api } = useSession();
  const directorate = useMe()?.directorateId;
  const key = useMyKey(`folders/${directorate}`, 'folders');
  return useLive(directorate ? key : null, () => api.myFolders(directorate!));
}
export function useMyPhoto() {
  const { api, user } = useSession();
  return useLive(useMyKey('photo'), () => api.myPhoto(user!.personId)).data ?? null;
}

function useTodaySummons() {
  const { api } = useSession();
  const today = useToday();
  return useLive(useKey(`summons/${today.getTime()}`), () => api.summons(today));
}
/** Sent from the office on screen, today. */
export function useSummons() {
  const { office } = useSession();
  const live = useTodaySummons();
  return useMemo(() => ({ ...live, data: live.data?.filter((s) => s.hostId === office) }), [live, office]);
}
/** Those that call me, or the desk I sit at. */
export function useMySummons() {
  const { user } = useSession();
  const { data } = useTodaySummons();
  return useMemo(() => (user ? (data ?? []).filter((s) => isSummonFor(s, user)) : []), [data, user]);
}
export function useAvailable() {
  const { office } = useSession();
  return usePresence()[office] !== 'away';
}

export function useAppointments(from: Date, days: number, on = true) {
  const { api, office } = useSession();
  const start = startOfDay(from);
  return useLive(useKey(`appointments/${office}/${start.getTime()}/${days}`, on), () =>
    api.appointments(office, start, addDays(start, days)),
  );
}
export function useToday() {
  return startOfDay(useNow());
}
export const useTodayAppointments = () => useAppointments(useToday(), 1);

export function useVisits() {
  const { api, office, user } = useSession();
  const today = useToday();
  return useLive(useKey(`visits/${office}/${today.getTime()}`, !!user && seesVisitors(user.role)), () =>
    api.visits(office, today),
  );
}

/** The last [days] days before today, and today. */
export function useVisitsSince(days: number) {
  const { api, office } = useSession();
  const from = addDays(useToday(), -days);
  return useLive(useKey(`visits/${office}/${from.getTime()}/${days}`), () => api.visits(office, from, days + 1));
}
export function useSummonsSince(days: number) {
  const { api, office } = useSession();
  const from = addDays(useToday(), -days);
  const live = useLive(useKey(`summons/${from.getTime()}/${days}`), () => api.summons(from, days + 1));
  return useMemo(() => ({ ...live, data: live.data?.filter((s) => s.hostId === office) }), [live, office]);
}

/** Today in one office, whichever is on screen: the hall shows both. */
export function useOfficeDay(host: OfficeId, on = true) {
  const { api } = useSession();
  const today = useToday();
  const visits = useLive(useKey(`visits/${host}/${today.getTime()}`, on), () => api.visits(host, today)).data;
  const agenda = useLive(useKey(`appointments/${host}/${today.getTime()}/1`, on), () =>
    api.appointments(host, today, addDays(today, 1)),
  ).data;
  return { visits: visits ?? [], agenda: agenda ?? [] };
}

/** This account's calls of the last 7 days. */
export function useCalls() {
  const { api, user } = useSession();
  const on = useModules()('calls') && user?.role !== 'wallScreen';
  const from = addDays(useToday(), -7);
  const live = useLive(useKey(`calls/${from.getTime()}`, on), () => api.calls(from));
  return useMemo(() => ({ ...live, data: live.data?.filter((c) => isCallMine(c, user!)) }), [live, user]);
}
const noneCleared: Cleared = {};
/** What this account swiped out of its lists: see ui/Swipe. */
export function useCleared() {
  const { api, user } = useSession();
  return useLive(useKey('cleared', user?.role !== 'wallScreen'), () => api.cleared(user!.uid)).data ?? noneCleared;
}
/** Missed since the page « Appels » was last opened. */
export function useMissedCalls() {
  const { user } = useSession();
  const seen = useSyncExternalStore(onSeen, () => callsSeen.get(user?.uid ?? '') ?? 0);
  return (useCalls().data ?? []).filter((c) => isMissedBy(c, user!) && c.createdAt.getTime() > seen);
}
/** By account: two people may share this browser. */
const callsSeen = new Map<string, number>();
const seenListeners = new Set<() => void>();
function onSeen(fn: () => void) {
  seenListeners.add(fn);
  return () => seenListeners.delete(fn);
}
export function markCallsSeen(uid: string, last: number) {
  if (last <= (callsSeen.get(uid) ?? 0)) return;
  callsSeen.set(uid, last);
  seenListeners.forEach((fn) => fn());
}

export function useNotices() {
  const { api, office, user } = useSession();
  const audience = user && (isPrincipal(user.role) ? principalOf(office) : deskOf(office));
  return useLive(useKey(`notices/${audience}`, !!user && handlesAudiences(user.role)), () => api.notices(audience!));
}

function useOfficeKey(name: AppModule) {
  const { user, office } = useSession();
  const on = useModules();
  return useKey(`${name}/${office}`, !!user && handlesAudiences(user.role) && on(name));
}
export function useAudiences() {
  const { api, office } = useSession();
  const meetings = useModules()('meetings');
  const live = useLive(useOfficeKey('audiences'), () => api.audiences(office));
  return useMemo(() => ({ ...live, data: live.data?.filter((r) => meetings || r.kind !== 'meeting') }), [live, meetings]);
}
export function useFolders() {
  const { api, office } = useSession();
  return useLive(useOfficeKey('folders'), () => api.folders(office));
}
export function useInstructions() {
  const { api, office } = useSession();
  return useLive(useOfficeKey('instructions'), () => api.instructions(office));
}
export function useMeetings() {
  const { api, office } = useSession();
  return useLive(useOfficeKey('meetings'), () => api.meetings(office));
}

/** On this office's desk, the most pressing first. */
export function useWaitingFolders() {
  const { office } = useSession();
  const { data } = useFolders();
  return useMemo(
    () => (data ?? []).filter((f) => f.status === 'waiting' && f.hostId === office).sort(compareFolders),
    [data, office],
  );
}
