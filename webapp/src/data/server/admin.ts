import type { Api } from '../api';
import {
  type Account,
  type AppSettings,
  type AuditEntry,
  alertTypes,
  defaultSettings,
  defaultSounds,
  type Device,
  type Directorate,
  type Grant,
  type OfficeId,
  type Organ,
  type Person,
  type SharedEvent,
  type Sounds,
  type Cleared,
  soundNames,
  type Speech,
  type StaffCategory,
  type VisitorCategory,
} from '../models';
import { roleForCategory } from '../roles';
import { grantsOf, type Me } from './auth';
import { type ServerLink, stored } from './link';
import { type Board, headsOf } from './reception';

type StoredAccount = Account & { enrolmentCodeExpiresAt?: Date | null };
type Choices = { sounds: Partial<Sounds> };

/** Letters and digits only, as the server's addresses ask. */
const newId = () => crypto.randomUUID();

/** Speeches, permissions and sounds; the directory, accounts, devices, log and settings. */
export function adminCommands(link: ServerLink) {
  const list = <T>(topic: string, path: string, by?: (a: T, b: T) => number) =>
    link.watch<T[]>(
      [topic],
      async () => {
        const all = await link.get<T[]>(path);
        return by ? all.sort(by) : all;
      },
      { empty: [] },
    );
  /** An edit sends back the version it was made on. */
  const organVersions = new Map<string, number>();
  const byName = (a: Person, b: Person) => a.fullName.localeCompare(b.fullName);

  /**
   * The server says a tablet's code once, when it makes it. It stays on this
   * screen, for this session, until it is used or replaced.
   */
  const codes = new Map<string, { code: string; expires?: number }>();
  link.onEnded(() => codes.clear());
  const account = ({ enrolmentCodeExpiresAt: expires, ...a }: StoredAccount): Account => {
    if (a.enrolmentCode) codes.set(a.uid, { code: a.enrolmentCode, expires: expires?.getTime() });
    const known = codes.get(a.uid);
    const waiting = !!expires && known?.expires === expires.getTime();
    return { ...a, personId: a.personId ?? '', enrolmentCode: waiting ? known.code : null, codeWaits: !!expires };
  };

  return {
    /** What the server accepts for a speech. */
    maxFileBytes: 20 * 1024 * 1024,
    readFile: (address) => link.file(address),
    speeches: (host) =>
      list<Speech>('speeches', `/api/speeches?hostId=${host}`, (a, b) => b.uploadedAt.getTime() - a.uploadedAt.getTime()),
    async sendSpeech(event, { data, name, urgent }) {
      const file = await link.upload('speech', new Blob([data as BlobPart], { type: 'application/pdf' }), event.hostId);
      await link.post('/api/speeches', {
        appointmentId: event.meeting ? null : event.id,
        meetingId: event.meeting ? event.id : null,
        file,
        name,
        urgent,
      });
    },
    removeSpeech: (s) => link.delete(`/api/speeches/${s.id}`),
    sharedCalendar: (hostId, from, days) =>
      link.watch(
        ['appointments', 'meetings', 'speeches', 'grants'],
        async () => {
          const to = new Date(from);
          to.setDate(to.getDate() + days);
          const all = await link.get<(Omit<SharedEvent, 'title'> & { title: string | null })[]>('/api/calendar', {
            hostId,
            from,
            to,
          });
          // Without a title, the head is busy, and that is all.
          return all.map(({ title, ...e }): SharedEvent => ({ ...e, hostId, title: title ?? undefined }));
        },
        { empty: [] },
      ),

    myGrants: () => link.watch(['grants'], async () => grantsOf((await link.get<Me>('/api/auth/me')).grants), { empty: [] }),
    allGrants: () =>
      link.watch<Record<string, Grant[]>>(
        ['grants'],
        async () => {
          const out: Record<string, Grant[]> = {};
          for (const g of await link.get<(Me['grants'][number] & { personId: string })[]>('/api/grants')) {
            (out[g.personId] ??= []).push(...grantsOf([g]));
          }
          return out;
        },
        { empty: {} },
      ),
    saveGrants: (p, grants) =>
      link.put(`/api/grants/${p.id}`, {
        grants: grants.map((g) => {
          const [permission, hostId] = g.split(':') as [string, OfficeId];
          return { permission, hostId };
        }),
      }),
    /** Their own choice, else the ministry's, else ours. */
    sounds: () =>
      link.watch<Sounds>(
        ['preferences', 'settings'],
        async () => {
          const [mine, all] = await Promise.all([
            // The hall's screen is nobody's.
            link.user?.role === 'wallScreen' ? ({ sounds: {} } as Choices) : link.get<Choices>('/api/preferences'),
            link.get<Partial<Choices>>('/api/settings'),
          ]);
          return Object.fromEntries(
            alertTypes.map((a) => [
              a,
              [mine.sounds[a], all.sounds?.[a]].find((s) => s && soundNames.includes(s)) ?? defaultSounds[a],
            ]),
          ) as Sounds;
        },
        { empty: defaultSounds },
      ),
    async saveSounds(_, sounds) {
      const all = (await link.get<Partial<Choices>>('/api/settings')).sounds;
      await link.put('/api/preferences', {
        sounds: Object.fromEntries(
          Object.entries(sounds).filter(([k, s]) => s !== (all?.[k as 'vip'] ?? defaultSounds[k as 'vip'])),
        ),
      });
    },

    cleared: () =>
      link.watch<Cleared>(['preferences'], async () => (await link.get<{ items: Cleared }>('/api/preferences/cleared')).items, {
        empty: {},
      }),
    clear: (_, items) => link.put('/api/preferences/cleared', { items }),

    // ---- Directory -----------------------------------------------------------------
    people: () =>
      link.user?.role === 'wallScreen'
        ? link.watch(['people', 'wall'], async () => headsOf(await link.get<Board>('/api/wall')), { empty: [] })
        : list<Person>('people', '/api/people', byName),
    allPeople: () => list<Person>('people', '/api/people?includeInactive=true', byName),
    async savePerson({ active = true, ...d }, existing) {
      const form = {
        ...d,
        postId: d.postId ?? null,
        attachedTo: d.attachedTo ?? null,
        photoUrl: await stored(link, d.photoUrl),
        role: existing?.role ?? roleForCategory(d.categoryId),
        canBeSummoned: existing?.canBeSummoned ?? true,
        version: existing?.version ?? 0,
      };
      const p = existing
        ? await link.put<Person>(`/api/people/${existing.id}`, form)
        : await link.post<Person>('/api/people', form);
      if (p.active !== active) await link.put(`/api/people/${p.id}/active`, { active });
    },
    staffCategories: () => list<StaffCategory>('staffCategories', '/api/staff-categories', (a, b) => a.order - b.order),
    async saveStaffCategories(all) {
      for (const { nameFr, nameAr, order, id } of all) {
        await link.put(`/api/staff-categories/${id || newId()}`, { nameFr, nameAr, order });
      }
    },
    deleteStaffCategory: (id) => link.delete(`/api/staff-categories/${id}`),
    directorates: () => list<Directorate>('directorates', '/api/directorates'),
    organs: () =>
      link.watch(
        ['organs'],
        async () => {
          const all = await link.get<Organ[]>('/api/organs');
          all.forEach((o) => organVersions.set(o.id, o.version ?? 0));
          return all.filter((o) => o.active !== false).sort((a, b) => a.nameFr.localeCompare(b.nameFr));
        },
        { empty: [] },
      ),
    async saveOrgan(d, id) {
      const form = { ...d, contacts: d.contacts.filter((c) => c.name.trim()), version: (id && organVersions.get(id)) || 0 };
      if (id) await link.put(`/api/organs/${id}`, form);
      else await link.post('/api/organs', form);
    },
    visitorCategories: () =>
      list<VisitorCategory>('visitorCategories', '/api/visitor-categories', (a, b) => b.priority - a.priority),
    deleteVisitorCategory: (id) => link.delete(`/api/visitor-categories/${id}`),
    async saveVisitorCategory(d, id) {
      // What this screen does not show is sent back as it is.
      const before = id && (await link.get<VisitorCategory[]>('/api/visitor-categories')).find((c) => c.id === id);
      await link.put(`/api/visitor-categories/${id ?? newId()}`, {
        sound: d.alert,
        bypassDoNotDisturb: d.alert === 'special',
        ...before,
        ...d,
        id: undefined,
        notifySecretariatOnReschedule: !!d.notifySecretariatOnReschedule,
        needsDetail: !!d.needsDetail,
      });
    },

    // ---- The super-admin's ------------------------------------------------------------
    accounts: () =>
      link.watch(
        ['accounts'],
        async () =>
          (await link.get<StoredAccount[]>('/api/accounts'))
            .map(account)
            .sort((a, b) => a.displayName.localeCompare(b.displayName)),
        { empty: [] },
      ),
    minPassword: 10,
    async createAccount(d) {
      const made =
        d.kind === 'device'
          ? link.post<StoredAccount>('/api/accounts/device', {
              personId: d.person?.id ?? null,
              displayName: d.person ? null : d.name,
              role: d.role,
              pin: d.pin,
            })
          : link.post<StoredAccount>('/api/accounts/dashboard', {
              displayName: d.name,
              role: d.role,
              email: d.email.trim(),
              password: d.password,
              personId: d.person?.id ?? null,
            });
      return account(await made);
    },
    setRole: (a, role) => link.put(`/api/accounts/${a.uid}/role`, { role }),
    revokeAccount: (a) => link.delete(`/api/accounts/${a.uid}`),
    newEnrolmentCode: async (a) => account(await link.post<StoredAccount>(`/api/accounts/${a.uid}/enrolment-code`)),
    resetSecret: (a, secret) => link.put(`/api/accounts/${a.uid}/secret`, { secret }),
    // One account may have several tablets.
    devices: () => list<Device>('devices', '/api/devices'),
    // The log has no topic of its own.
    audit: () =>
      link.watch(
        [],
        async () => (await link.get<AuditEntry[]>('/api/audit', { limit: 500 })).map((e) => ({ ...e, id: String(e.id) })),
        { empty: [], every: 30_000 },
      ),
    // Backups are made and checked beside the server, not told to it.
    lastBackup: () => (next) => {
      queueMicrotask(() => next(null));
      return () => {};
    },

    settings: () =>
      link.watch<AppSettings>(
        ['settings'],
        async () => ({ ...defaultSettings, ...(await link.get<AppSettings>('/api/settings')) }),
        { empty: defaultSettings },
      ),
    // Read just before: only the given ones change.
    saveSettings: async (s) => link.put('/api/settings', { ...(await link.get<AppSettings>('/api/settings')), ...s }),
  } satisfies Partial<Api>;
}
