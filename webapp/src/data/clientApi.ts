import { addDays, startOfDay } from '../lib/time';
import { type Api, ApiError, type AppointmentDraft, type CreateIdentity, type Unsubscribe, type Watch } from './api';
import {
  type Appointment,
  type AppSettings,
  type AppUser,
  type AudienceRequest,
  type AuditArea,
  defaultSettings,
  type Instruction,
  type Meeting,
  type Notice,
  type OfficeId,
  type Organ,
  type Person,
  type Presence,
  type SignFolder,
  type Visit,
  type VisitorCategory,
} from './models';
import { adminCommands } from './clientAdmin';
import { callCommands } from './clientCalls';
import { speechCommands } from './clientSpeeches';
import { staffCommands } from './clientStaff';
import { rankBetween, rankForNewVisit } from './queue';
import { deskOf, isPrincipal, principalOf } from './roles';
import type { Doc, Query, Store, Write } from './store';

const blank = (s?: string | null) => s?.trim() || null;

/**
 * The [Api] over a plain document store: the browser itself computes the
 * queue rank, writes the notices and the audit log, as the Flutter app does
 * on Firestore. The ministry's server will do all of that on its side.
 */
export function clientApi(
  store: Store,
  me: () => AppUser | null,
  createIdentity: CreateIdentity,
  clock: () => Date = () => new Date(),
): Api {
  const list =
    <T>(q: Query, shape: (rows: T[]) => T[] = (r) => r): Watch<T[]> =>
    (next, fail): Unsubscribe =>
      store.watch(q, (rows) => next(shape(rows as unknown as T[])), fail);

  const user = () => {
    const u = me();
    if (!u) throw new ApiError('signed-out');
    return u;
  };

  const audit = (area: AuditArea, action: string, target: string, detail?: string | null) => {
    const u = user();
    void store
      .commit([
        {
          kind: 'set',
          collection: 'audit',
          id: store.newId('audit'),
          data: {
            at: clock(),
            action,
            area,
            actorUid: u.uid,
            actorName: u.displayName,
            target,
            detail: detail ?? null,
          },
        },
      ])
      // The trace never blocks nor fails the action it traces.
      .catch((e: unknown) => console.warn('audit', e));
  };

  const set = (collection: string, id: string, data: object): Write => ({
    kind: 'set',
    collection,
    id,
    data: data as Record<string, unknown>,
  });
  const patch = (collection: string, id: string, data: object): Write => ({
    kind: 'patch',
    collection,
    id,
    data: data as Record<string, unknown>,
  });

  const notice = (n: Omit<Notice, 'id' | 'createdAt' | 'read'>) =>
    store.commit([
      set('notices', store.newId('notices'), { ...n, createdAt: clock(), read: false }),
    ]);

  /**
   * Whoever did not make the change is told: the desk when the principal
   * moves a VIP or a diplomat, the principal when anyone else touches the
   * agenda. The change is saved already, so a missing notice only warns.
   */
  /** [a] and what is still to come of its series. */
  async function laterOf(a: Appointment): Promise<Appointment[]> {
    if (!a.seriesId) return [a];
    const series = await store.read({ collection: 'appointments', where: [['seriesId', '==', a.seriesId]] });
    return (series as unknown as Appointment[]).filter((s) => s.status === 'scheduled' && s.start >= a.start);
  }

  async function tell(a: Appointment, kind: Notice['kind'], to?: Date) {
    try {
      const base = {
        kind,
        visitorName: a.visitorName,
        categoryId: a.categoryId,
        appointmentId: a.id,
        from: a.start,
        to: to ?? null,
        urgent: !!a.urgent,
      };
      if (isPrincipal(user().role)) {
        if (kind === 'added') return;
        const cats = (await store.read({
          collection: 'visitorCategories',
        })) as unknown as VisitorCategory[];
        if (cats.find((c) => c.id === a.categoryId)?.notifySecretariatOnReschedule) {
          await notice({ ...base, audience: deskOf(a.hostId) });
        }
      } else {
        await notice({ ...base, audience: principalOf(a.hostId) });
      }
    } catch (e) {
      console.warn('notice', e);
    }
  }

  const eventFields = (d: AppointmentDraft) => ({
    kind: d.kind ?? 'visit',
    urgent: !!d.urgent,
    speechWanted: !!d.speechWanted,
    notes: blank(d.notes),
    categoryDetail: blank(d.categoryDetail),
  });

  const range = (field: string, from: Date, to: Date): Query['where'] => [
    [field, '>=', from],
    [field, '<', to],
  ];

  async function convene(r: AudienceRequest, start: Date, decided: object) {
    const [people, organs] = await Promise.all([
      store.read({ collection: 'people' }) as Promise<unknown> as Promise<Person[]>,
      store.read({ collection: 'organs' }) as Promise<unknown> as Promise<Organ[]>,
    ]);
    const invitees = [...new Set([r.fromPersonId, ...r.attendeeIds])]
      .map((id) => people.find((p) => p.id === id))
      .filter((p) => p !== undefined);
    const id = store.newId('meetings');
    const meeting: Omit<Meeting, 'id'> & Record<string, unknown> = {
      hostId: r.hostId,
      title: r.subject,
      agenda: null,
      location: null,
      start,
      minutes: r.minutes,
      createdAt: clock(),
      createdBy: user().displayName,
      invitees: invitees.map((p) => ({
        personId: p.id,
        name: p.fullName,
        titleFr: p.titleFr,
        titleAr: p.titleAr,
        response: 'pending' as const,
        delegate: null,
        respondedAt: null,
      })),
      inviteeIds: invitees.map((p) => p.id),
      decisions: [],
      cancelled: false,
      closedAt: null,
      organIds: r.organIds,
      guests: r.organIds.flatMap((organId) => {
        const o = organs.find((x) => x.id === organId);
        return o?.headName
          ? [{ name: o.headName, title: o.headTitle ?? null, organId, phone: o.phone ?? null }]
          : [];
      }),
      requestId: r.id,
    };
    await store.commit([
      set('meetings', id, meeting),
      patch('audiences', r.id, { ...decided, meetingId: id }),
    ]);
  }

  const decision = (note: string) => ({
    note: blank(note),
    decidedBy: user().displayName,
    decidedAt: clock(),
  });

  return {
    ...adminCommands({ store, clock, list, audit, createIdentity }),
    ...staffCommands({ store, clock, user, list, audit }),
    ...callCommands({ store, clock, user, list }),
    ...speechCommands({ store, clock, user, list, audit }),
    settings: () => (next, fail) =>
      store.watchDoc(
        'meta',
        'settings',
        (d) => next({ ...defaultSettings, ...(d as Partial<AppSettings> | null) }),
        fail,
      ),
    people: () =>
      list<Person>(
        { collection: 'people', where: [['active', '==', true]] },
        (r) => r.sort((a, b) => a.fullName.localeCompare(b.fullName)),
      ),
    staffCategories: () =>
      list({ collection: 'staffCategories', orderBy: ['order', 'asc'] }),
    directorates: () => list({ collection: 'directorates' }),
    visitorCategories: () =>
      list({ collection: 'visitorCategories', orderBy: ['priority', 'desc'] }),
    presence: () => (next, fail) =>
      store.watch(
        { collection: 'presence' },
        (rows) =>
          next(Object.fromEntries(rows.map((d: Doc) => [d.id, d.status as Presence]))),
        fail,
      ),
    appointments: (host, from, to) =>
      list<Appointment>(
        {
          collection: 'appointments',
          where: range('start', from, to),
          orderBy: ['start', 'asc'],
        },
        (r) => r.filter((a) => a.hostId === host),
      ),
    visits: (host, from, days = 1) =>
      list<Visit>(
        {
          collection: 'visits',
          where: range('arrivedAt', startOfDay(from), addDays(startOfDay(from), days)),
        },
        (r) => r.filter((v) => v.hostId === host).sort((a, b) => a.rank - b.rank),
      ),
    notices: (audience) =>
      list<Notice>(
        { collection: 'notices', where: [['audience', '==', audience]] },
        (r) => r.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime()),
      ),
    audiences: (host) =>
      list<AudienceRequest>(
        { collection: 'audiences', orderBy: ['createdAt', 'desc'], limit: 200 },
        (r) => r.filter((x) => (x.hostId ?? 'minister') === host),
      ),
    folders: (host) =>
      list<SignFolder>(
        { collection: 'folders', orderBy: ['receivedAt', 'desc'], limit: 300 },
        (r) =>
          // The SG keeps seeing what he approved and sent on to the Minister.
          r.filter(
            (f) => (f.hostId ?? 'minister') === host || (host === 'sg' && !!f.visaAt),
          ),
      ),
    instructions: (host) =>
      list<Instruction>(
        { collection: 'instructions', orderBy: ['createdAt', 'desc'], limit: 300 },
        (r) => r.filter((i) => (i.hostId ?? 'minister') === host),
      ),
    meetings: (host) =>
      list<Meeting>(
        { collection: 'meetings', orderBy: ['start', 'desc'], limit: 200 },
        (r) =>
          r
            .filter((m) => (m.hostId ?? 'minister') === host)
            .sort((a, b) => a.start.getTime() - b.start.getTime()),
      ),
    organs: () =>
      list<Organ>({ collection: 'organs' }, (r) =>
        r.filter((o) => o.active !== false).sort((a, b) => a.nameFr.localeCompare(b.nameFr)),
      ),

    setAvailable: (host, available) =>
      store.commit([
        set('presence', host, {
          status: available ? 'office' : 'away',
          updatedAt: clock(),
        }),
      ]),

    async registerVisit(host, d) {
      const [cats, today] = await Promise.all([
        store.read({ collection: 'visitorCategories' }),
        store.read({
          collection: 'visits',
          where: range('arrivedAt', startOfDay(clock()), addDays(startOfDay(clock()), 1)),
        }),
      ]);
      const byId = new Map(
        (cats as unknown as VisitorCategory[]).map((c) => [c.id, c]),
      );
      const waiting = (today as unknown as Visit[]).filter(
        (v) => v.hostId === host && v.status === 'waiting',
      );
      await store.commit([
        set('visits', store.newId('visits'), {
          hostId: host,
          visitorName: d.visitorName.trim(),
          organisation: blank(d.organisation),
          categoryId: d.categoryId,
          purpose: blank(d.purpose),
          categoryDetail: blank(d.categoryDetail),
          urgent: !!d.urgent,
          appointmentId: d.appointmentId ?? null,
          arrivedAt: clock(),
          admittedAt: null,
          status: 'waiting',
          rank: rankForNewVisit(waiting, byId.get(d.categoryId)?.priority ?? 0, byId),
          registeredBy: user().uid,
          ...(d.photo ? { photo: d.photo } : {}),
          ...(d.delegation?.length ? { delegation: d.delegation } : {}),
        }),
      ]);
      audit('reception', 'visitorRegistered', d.visitorName.trim(), byId.get(d.categoryId)?.nameFr);
    },
    async admit(v) {
      await store.commit([patch('visits', v.id, { status: 'withHost', admittedAt: clock() })]);
      audit('reception', 'visitorAdmitted', v.visitorName);
    },
    finish: (v) =>
      store.commit([
        patch('visits', v.id, { status: 'done' }),
        ...(v.appointmentId
          ? [patch('appointments', v.appointmentId, { status: 'done' })]
          : []),
      ]),
    leave: (v) => store.commit([patch('visits', v.id, { status: 'left' })]),
    async moveVisit(waiting, v, index) {
      const rest = waiting.filter((x) => x.id !== v.id);
      if (waiting.findIndex((x) => x.id === v.id) === index) return;
      await store.commit([
        patch('visits', v.id, {
          rank: rankBetween(rest[index - 1]?.rank, rest[index]?.rank),
        }),
      ]);
      audit('reception', 'queueReordered', v.visitorName);
    },

    async createAppointments(d, starts) {
      const seriesId = starts.length > 1 ? store.newId('appointments') : null;
      const made = starts.map((start) => ({
        ...d,
        id: store.newId('appointments'),
        visitorName: d.visitorName.trim(),
        organisation: blank(d.organisation),
        subject: blank(d.subject),
        location: blank(d.location),
        ...eventFields(d),
        start,
        status: 'scheduled' as const,
        rescheduledFrom: null,
        createdBy: user().uid,
        seriesId,
      }));
      await store.commit(made.map((a) => set('appointments', a.id, a)));
      audit('agenda', 'appointmentSaved', d.visitorName.trim());
      await tell(made[0], 'added');
    },
    async editAppointment(a, d, wholeSeries) {
      const moved = a.start.getTime() !== d.start.getTime();
      const details = {
        visitorName: d.visitorName.trim(),
        organisation: blank(d.organisation),
        categoryId: d.categoryId,
        subject: blank(d.subject),
        location: blank(d.location),
        minutes: d.minutes,
        onWall: d.onWall ?? false,
        ...eventFields(d),
      };
      const others = wholeSeries ? (await laterOf(a)).filter((s) => s.id !== a.id) : [];
      await store.commit([
        patch('appointments', a.id, {
          ...details,
          ...(moved ? { start: d.start, rescheduledFrom: a.start } : {}),
        }),
        ...others.map((s) => patch('appointments', s.id, details)),
      ]);
      audit('agenda', moved ? 'appointmentMoved' : 'appointmentSaved', d.visitorName.trim());
      if (moved) await tell(a, 'rescheduled', d.start);
    },
    async reschedule(a, start, minutes) {
      const moved = a.start.getTime() !== start.getTime();
      await store.commit([
        patch('appointments', a.id, {
          ...(moved ? { start, rescheduledFrom: a.start } : {}),
          ...(minutes ? { minutes } : {}),
        }),
      ]);
      audit('agenda', moved ? 'appointmentMoved' : 'appointmentSaved', a.visitorName);
      if (moved) await tell(a, 'rescheduled', start);
    },
    completeAppointment: (a) =>
      store.commit([patch('appointments', a.id, { status: 'done' })]),
    async cancelAppointment(a, wholeSeries) {
      const all = wholeSeries ? await laterOf(a) : [a];
      await store.commit(
        all.map((s) => patch('appointments', s.id, { status: 'cancelled' })),
      );
      audit(
        'agenda',
        'appointmentCancelled',
        all.length > 1 ? `${a.visitorName} ×${all.length}` : a.visitorName,
      );
      await tell(a, 'cancelled');
    },

    async acceptAudience(r, start, note) {
      const decided = { status: 'accepted', scheduledStart: start, ...decision(note) };
      if (r.kind === 'meeting') {
        await convene(r, start, decided);
      } else {
        const id = store.newId('appointments');
        await store.commit([
          set('appointments', id, {
            hostId: r.hostId,
            visitorName: r.fromName,
            organisation: r.fromTitleFr,
            categoryId: 'staff',
            subject: r.subject,
            location: null,
            start,
            minutes: r.minutes,
            status: 'scheduled',
            rescheduledFrom: null,
            createdBy: user().displayName,
            audienceId: r.id,
          }),
          patch('audiences', r.id, { ...decided, appointmentId: id }),
        ]);
      }
      audit('audiences', 'audienceAccepted', r.fromName, r.subject);
    },
    async proposeAudience(r, start, note) {
      await store.commit([
        patch('audiences', r.id, {
          status: 'proposed',
          scheduledStart: start,
          ...decision(note),
        }),
      ]);
      audit('audiences', 'audienceProposed', r.fromName, r.subject);
    },
    async declineAudience(r, note) {
      await store.commit([
        patch('audiences', r.id, { status: 'declined', ...decision(note) }),
      ]);
      audit('audiences', 'audienceDeclined', r.fromName, r.subject);
    },

    async logFolder(host, d, existing) {
      const fields = {
        subject: d.subject.trim(),
        fromDirectorateId: d.from.id,
        fromNameFr: d.from.nameFr,
        fromNameAr: d.from.nameAr,
        priority: d.priority,
        dueAt: d.dueAt,
        note: blank(d.note),
      };
      if (existing) {
        await store.commit([patch('folders', existing.id, fields)]);
        return;
      }
      await store.commit([
        set('folders', store.newId('folders'), {
          ...fields,
          hostId: host,
          photo: null,
          receivedAt: clock(),
          receivedBy: user().displayName,
          status: 'waiting',
          remark: null,
          decidedAt: null,
          wantedAt: null,
          broughtAt: null,
          handedBackAt: null,
          visaAt: null,
          visaBy: null,
        }),
      ]);
      audit('folders', 'folderLogged', fields.subject);
    },
    async signFolder(f) {
      await store.commit([patch('folders', f.id, { status: 'signed', decidedAt: clock() })]);
      audit('folders', 'folderSigned', f.subject);
    },
    async visaFolder(f) {
      await store.commit([
        patch('folders', f.id, {
          hostId: 'minister' satisfies OfficeId,
          visaAt: clock(),
          visaBy: user().displayName,
        }),
      ]);
      audit('folders', 'folderVisaed', f.subject);
    },
    async returnFolder(f, remark) {
      await store.commit([
        patch('folders', f.id, {
          status: 'returned',
          remark: blank(remark),
          decidedAt: clock(),
        }),
      ]);
      audit('folders', 'folderReturned', f.subject, blank(remark));
    },
    async wantFolder(f) {
      await store.commit([patch('folders', f.id, { wantedAt: clock() })]);
      audit('folders', 'folderWanted', f.subject);
    },
    folderBrought: (f) =>
      store.commit([patch('folders', f.id, { broughtAt: clock() })]),
    reopenFolder: (f) =>
      store.commit([
        patch('folders', f.id, {
          status: 'waiting',
          remark: null,
          decidedAt: null,
          wantedAt: null,
          broughtAt: null,
          handedBackAt: null,
        }),
      ]),
    async handBackFolder(f) {
      await store.commit([
        patch('folders', f.id, { status: 'handedBack', handedBackAt: clock() }),
      ]);
      audit('folders', 'folderHandedBack', f.subject);
    },

    async validateInstruction(i) {
      await store.commit([
        patch('instructions', i.id, { status: 'validated', updatedAt: clock() }),
      ]);
      audit('instructions', 'instructionValidated', i.toName, i.title);
    },
    delegate: (host, title, link, note) =>
      notice({
        kind: 'delegated',
        audience: deskOf(host),
        visitorName: title,
        note: blank(note),
        link,
      }),
    markNoticeRead: (n) => store.commit([patch('notices', n.id, { read: true })]),
  };
}
