import { addDays, startOfDay } from '../lib/time';
import { type Api, ApiError, type Unsubscribe, type Watch } from './api';
import { eventOf, sharedCalendar } from './events';
import {
  alertTypes,
  type Appointment,
  type AppUser,
  type AuditArea,
  defaultSounds,
  type Grant,
  type Meeting,
  type OfficeId,
  permissions,
  type Sounds,
  type Cleared,
  soundNames,
  type Speech,
} from './models';
import { deskOf, principalOf } from './roles';
import type { Doc, Query, Store, Write } from './store';

interface Tools {
  store: Store;
  clock: () => Date;
  user: () => AppUser;
  list: <T>(q: Query, shape?: (rows: T[]) => T[]) => Watch<T[]>;
  audit: (area: AuditArea, action: string, target: string, detail?: string | null) => void;
}

/**
 * The demo keeps files inside Firestore documents, which stop at 1 MB. The
 * ministry's server has real file storage, and a larger limit.
 */
export const maxFileBytes = 900 * 1024;

const known = new Set<string>(permissions.flatMap((p) => [`${p}:minister`, `${p}:sg`]));
const grantsOf = (d: Doc | null) => ((d?.items as string[] | undefined) ?? []).filter((g): g is Grant => known.has(g));

/** Stored choices over the defaults; what this version does not know is left out. */
const soundsOf = (d: Doc | null): Sounds => {
  const mine = (d?.sounds ?? {}) as Partial<Sounds>;
  return Object.fromEntries(alertTypes.map((a) => [a, soundNames.includes(mine[a]!) ? mine[a] : defaultSounds[a]])) as Sounds;
};

/** Writes a file first; the record that points to it comes after. */
export async function storeFile(
  { store, clock, user }: Pick<Tools, 'store' | 'clock' | 'user'>,
  kind: 'speech' | 'voice',
  hostId: OfficeId,
  mime: string,
  data: Uint8Array,
): Promise<string> {
  if (data.length > maxFileBytes) throw new ApiError('too-large');
  const id = store.newId('files');
  await store.commit([{ kind: 'set', collection: 'files', id, data: { kind, mime, hostId, by: user().uid, at: clock(), data } }]);
  return `files/${id}`;
}

/** Speeches, the calendar shared with staff, what they are entrusted with, and sounds. */
export function speechCommands({
  store,
  clock,
  user,
  list,
  audit,
}: Tools): Pick<
  Api,
  | 'maxFileBytes'
  | 'readFile'
  | 'speeches'
  | 'sendSpeech'
  | 'removeSpeech'
  | 'sharedCalendar'
  | 'myGrants'
  | 'allGrants'
  | 'saveGrants'
  | 'sounds'
  | 'saveSounds'
  | 'cleared'
  | 'clear'
> {
  const speechesOf = (host: OfficeId): Query => ({ collection: 'speeches', where: [['hostId', '==', host]] });
  return {
    maxFileBytes,
    readFile(address) {
      const [folder, id, ...rest] = address.split('/');
      if (folder !== 'files' || !id || rest.length) return Promise.reject(new ApiError('not-found'));
      return new Promise((done, fail) => {
        let stop: Unsubscribe | null = null;
        let over = false;
        const end = (then: () => void) => {
          if (over) return;
          over = true;
          then();
          stop?.();
        };
        stop = store.watchDoc(
          'files',
          id,
          (d) =>
            end(() =>
              d?.data instanceof Uint8Array
                ? // The type is ours, never what the record says it is.
                  done(new Blob([d.data as BlobPart], { type: d.kind === 'speech' ? 'application/pdf' : soundType(d.data) }))
                : fail(new ApiError('not-found')),
            ),
          (e) => end(() => fail(e)),
        );
        if (over) stop();
      });
    },

    speeches: (host) => list<Speech>(speechesOf(host), (r) => r.sort((a, b) => b.uploadedAt.getTime() - a.uploadedAt.getTime())),
    async sendSpeech(event, { data, name, urgent }) {
      if (!isPdf(data)) throw new ApiError('not-pdf');
      const file = await storeFile({ store, clock, user }, 'speech', event.hostId, 'application/pdf', data);
      const before = (await store.read(speechesOf(event.hostId))) as unknown as Speech[];
      const number = 1 + Math.max(0, ...before.filter((s) => eventOf(s) === event.id).map((s) => s.number));
      const me = user();
      const speech: Omit<Speech, 'id'> = {
        hostId: event.hostId,
        appointmentId: event.meeting ? null : event.id,
        meetingId: event.meeting ? event.id : null,
        file,
        name,
        urgent,
        number,
        uploadedBy: me.uid,
        uploadedByName: me.displayName,
        uploadedAt: clock(),
      };
      const title = event.title ?? '';
      await store.commit([
        { kind: 'set', collection: 'speeches', id: store.newId('speeches'), data: { ...speech } },
        // The office is told, both of its people.
        ...[principalOf(event.hostId), deskOf(event.hostId)]
          .filter((role) => role !== me.role)
          .map(
            (audience): Write => ({
              kind: 'set',
              collection: 'notices',
              id: store.newId('notices'),
              data: {
                kind: 'speechAdded',
                audience,
                createdAt: clock(),
                visitorName: title,
                appointmentId: event.id,
                from: event.start,
                note: name,
                link: '/speeches',
                read: false,
                urgent,
              },
            }),
          ),
      ]);
      audit('agenda', 'speechAdded', title, `${name} (v${number})`);
    },
    async removeSpeech(s) {
      const [, id] = s.file.split('/');
      await store.commit([
        { kind: 'delete', collection: 'speeches', id: s.id },
        { kind: 'delete', collection: 'files', id },
      ]);
      audit('agenda', 'speechRemoved', s.name, `v${s.number}`);
    },

    sharedCalendar: (host, from, days, grants) => (next, fail) => {
      const start = startOfDay(from);
      const to = addDays(start, days);
      const got: { a?: Appointment[]; m?: Meeting[]; s?: Speech[] } = {};
      const uid = user().uid;
      const emit = (part: typeof got) => {
        Object.assign(got, part);
        const { a, m, s } = got;
        if (a && m && s) next(sharedCalendar(host, a, m, s, { grants, from: start, to, uid }));
      };
      if (!grants.includes(`speeches:${host}`)) got.s = [];
      const stops = [
        list<Appointment>({
          collection: 'appointments',
          where: [
            ['start', '>=', start],
            ['start', '<', to],
          ],
          orderBy: ['start', 'asc'],
        })((a) => emit({ a }), fail),
        list<Meeting>({ collection: 'meetings', where: [['hostId', '==', host]] })((m) => emit({ m }), fail),
        ...(got.s ? [] : [list<Speech>(speechesOf(host))((s) => emit({ s }), fail)]),
      ];
      return () => stops.forEach((stop) => stop());
    },

    myGrants: (personId) => (next, fail) => store.watchDoc('grants', personId, (d) => next(grantsOf(d)), fail),
    allGrants: () => (next, fail) =>
      store.watch({ collection: 'grants' }, (rows) => next(Object.fromEntries(rows.map((d) => [d.id, grantsOf(d)]))), fail),
    async saveGrants(p, grants) {
      const items = [...grants].sort();
      await store.commit([{ kind: 'set', collection: 'grants', id: p.id, data: { items } }]);
      audit('accounts', 'permissionsChanged', p.fullName, items.join(', '));
    },

    sounds: (uid) => (next, fail) => store.watchDoc('preferences', uid, (d) => next(soundsOf(d)), fail),
    saveSounds: (uid, sounds) =>
      store.commit([
        {
          // All of them: a merge would keep an older choice left out here.
          kind: 'merge',
          collection: 'preferences',
          id: uid,
          data: { sounds },
        },
      ]),
    cleared: (uid) => (next, fail) =>
      store.watchDoc('preferences', uid, (d) => next((d?.cleared as Cleared | undefined) ?? {}), fail),
    clear: (uid, cleared) => store.commit([{ kind: 'merge', collection: 'preferences', id: uid, data: { cleared } }]),
  };
}

const starts = (b: Uint8Array, at: number, mark: string) =>
  b.length >= at + mark.length && [...mark].every((c, i) => b[at + i] === c.charCodeAt(0));

/** « %PDF- » opens every PDF, whatever the file's name says. */
export const isPdf = (b: Uint8Array) => starts(b, 0, '%PDF-');

/** What a recording is, from its first bytes. */
export const soundType = (b: Uint8Array) =>
  starts(b, 4, 'ftyp') ? 'audio/mp4' : starts(b, 0, 'OggS') ? 'audio/ogg' : starts(b, 0, 'RIFF') ? 'audio/wav' : 'audio/webm';
