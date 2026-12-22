import { useMemo } from 'react';
import {
  type AppModule,
  compareFolders,
  defaultSettings,
  isFolderLate,
  type VisitorCategory,
} from '../data/models';
import { deskOf, handlesAudiences, isPrincipal, principalOf } from '../data/roles';
import { addDays, startOfDay } from '../lib/time';
import { useNow } from './clock';
import { useLive } from './live';
import { useSession } from './session';

/** The live lists, shaped the way the screens use them. */

/** Prefixes a query with the user, so two people never share an answer. */
function useKey(name: string, on = true): string | null {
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

export function usePresence() {
  const { api } = useSession();
  return useLive(useKey('presence'), () => api.presence()).data ?? {};
}
export function useAvailable() {
  const { office } = useSession();
  return usePresence()[office] !== 'away';
}

export function useAppointments(from: Date, days: number) {
  const { api, office } = useSession();
  const start = startOfDay(from);
  return useLive(useKey(`appointments/${office}/${start.getTime()}/${days}`), () =>
    api.appointments(office, start, addDays(start, days)),
  );
}
export function useToday() {
  return startOfDay(useNow());
}
export const useTodayAppointments = () => useAppointments(useToday(), 1);

export function useVisits() {
  const { api, office } = useSession();
  const today = useToday();
  return useLive(useKey(`visits/${office}/${today.getTime()}`), () => api.visits(office, today));
}

export function useNotices() {
  const { api, office, user } = useSession();
  const audience =
    user && (isPrincipal(user.role) ? principalOf(office) : deskOf(office));
  return useLive(useKey(`notices/${audience}`, !!user && handlesAudiences(user.role)), () =>
    api.notices(audience!),
  );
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
  return useMemo(
    () => ({ ...live, data: live.data?.filter((r) => meetings || r.kind !== 'meeting') }),
    [live, meetings],
  );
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
    () =>
      (data ?? [])
        .filter((f) => f.status === 'waiting' && f.hostId === office)
        .sort(compareFolders),
    [data, office],
  );
}

export interface NavCount {
  count: number;
  urgent: boolean;
}
/** What waits behind each page, for the menu and the phone tabs. */
export function useNavCounts(): Record<string, NavCount> {
  const now = useNow();
  const folders = useWaitingFolders();
  const audiences = (useAudiences().data ?? []).filter((r) => r.status === 'pending');
  const done = (useInstructions().data ?? []).filter((i) => i.status === 'done').length;
  const waiting = (useVisits().data ?? []).filter((v) => v.status === 'waiting').length;
  return {
    '/decide': {
      count: folders.length + audiences.length + done,
      urgent:
        folders.some((f) => f.priority === 'veryUrgent') || audiences.some((r) => r.urgent),
    },
    '/folders': {
      count: folders.length,
      urgent: folders.some((f) => f.priority === 'veryUrgent' || isFolderLate(f, now)),
    },
    '/audiences': { count: audiences.length, urgent: audiences.some((r) => r.urgent) },
    '/visitors': { count: waiting, urgent: false },
  };
}
