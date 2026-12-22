import { addDays, startOfDay } from '../../lib/time';
import type { Api } from '../api';
import {
  type Appointment,
  type CallSide,
  type Notice,
  type OfficeId,
  type Person,
  type Summon,
  type Visit,
  type VoiceCall,
} from '../models';
import { officeOf, onlyMySpace, principalOf } from '../roles';
import { isLate, type ServerLink, stored, unlessLate } from './link';

/** The agenda, the waiting room, the bell, summons and calls. */

/** GET /api/wall: all the hall's screen may know. */
export interface Board {
  visits: Pick<Visit, 'hostId' | 'id' | 'status' | 'rank' | 'ticket' | 'admittedAt'>[];
  programme: Pick<Appointment, 'hostId' | 'id' | 'visitorName' | 'organisation' | 'subject' | 'start' | 'minutes'>[];
  heads: (Pick<Person, 'fullName' | 'titleFr' | 'titleAr' | 'photoUrl'> & { hostId: OfficeId })[];
}

/** The offices whose lists this person reads. */
export function officesOf(link: ServerLink): OfficeId[] {
  const role = link.user?.role;
  if (role === 'superAdmin') return ['minister', 'sg'];
  const own = role && officeOf(role);
  return own ? [own] : [];
}

export const newest = (a: { createdAt: Date }, b: { createdAt: Date }) => b.createdAt.getTime() - a.createdAt.getTime();

/** Missions and ceremonies have no visitor category. */
const appointment = (a: Appointment): Appointment => ({ ...a, categoryId: a.categoryId ?? '' });
const summon = (s: Summon): Summon => ({ ...s, toPersonId: s.toPersonId ?? '' });

export function receptionCommands(link: ServerLink) {
  /** The other office is not theirs to read: the hall's board shows what is public of it. */
  const onWall = (host: OfficeId) => {
    const role = link.user?.role;
    const own = role && officeOf(role);
    return role === 'wallScreen' || (!!own && own !== host);
  };
  const board = () => link.get<Board>('/api/wall');
  /** The version last seen: a drag, then its « undo », are two edits in a row. */
  const versions = new Map<string, number>();
  const keep = (a: Appointment) => {
    if (a.version !== undefined) versions.set(a.id, a.version);
    return appointment(a);
  };
  const form = (d: Parameters<Api['createAppointments']>[0], version = 0) => ({
    hostId: d.hostId,
    visitorName: d.visitorName,
    organisation: d.organisation,
    categoryId: d.kind && d.kind !== 'visit' ? null : d.categoryId,
    categoryDetail: d.categoryDetail,
    kind: d.kind ?? 'visit',
    urgent: !!d.urgent,
    subject: d.subject,
    location: d.location,
    start: d.start,
    minutes: d.minutes,
    notes: d.notes,
    speechWanted: !!d.speechWanted,
    onWall: !!d.onWall,
    version,
  });

  return {
    appointments: (hostId, from, to) =>
      onWall(hostId)
        ? link.watch(
            ['wall'],
            async () =>
              (await board()).programme
                .filter((a) => a.hostId === hostId)
                .map((a): Appointment => ({ ...a, categoryId: '', status: 'scheduled', onWall: true })),
            { empty: [] },
          )
        : link.watch(
            ['appointments'],
            async () => (await link.get<Appointment[]>('/api/appointments', { hostId, from, to })).map(keep),
            { empty: [] },
          ),
    async createAppointments(d, starts) {
      if (starts.length > 1) await link.post('/api/appointments/series', { appointment: form(d), starts });
      else await link.post('/api/appointments', form({ ...d, start: starts[0] ?? d.start }));
    },
    // The version the window was opened on: someone else's change is not lost.
    async editAppointment(a, d, wholeSeries) {
      const scope = wholeSeries && a.seriesId ? 'later' : 'one';
      keep(await link.put<Appointment>(`/api/appointments/${a.id}`, form(d, a.version), { scope }));
    },
    async reschedule(a, start, minutes) {
      const version = versions.get(a.id) ?? a.version ?? 0;
      keep(
        minutes && minutes !== a.minutes
          ? await link.put<Appointment>(`/api/appointments/${a.id}`, form({ ...a, start, minutes }, version))
          : await link.post<Appointment>(`/api/appointments/${a.id}/reschedule`, { start, version }),
      );
    },
    // Ending the visit already did it.
    completeAppointment: (a) => link.post(`/api/appointments/${a.id}/done`).catch(unlessLate),
    cancelAppointment: (a, wholeSeries) =>
      link.post(`/api/appointments/${a.id}/cancel`, {}, { scope: wholeSeries && a.seriesId ? 'later' : 'one' }),

    visits: (hostId, day, days = 1) =>
      onWall(hostId)
        ? link.watch(
            ['wall'],
            async () =>
              (await board()).visits
                .filter((v) => v.hostId === hostId)
                // Numbers, never names.
                .map((v): Visit => ({ ...v, visitorName: '', categoryId: '', arrivedAt: v.admittedAt ?? day })),
            { empty: [] },
          )
        : link.watch(
            ['visits'],
            async () => {
              const from = startOfDay(day);
              const all = await link.get<Visit[]>('/api/visits', { hostId, from, to: addDays(from, days) });
              return all.sort((a, b) => a.rank - b.rank);
            },
            { empty: [] },
          ),
    /** The server gives the number, the time and the place in the queue. */
    registerVisit: async (hostId, d) =>
      link.post('/api/visits', { hostId, ...d, urgent: !!d.urgent, photo: await stored(link, d.photo, hostId) }),
    admit: (v) => link.post(`/api/visits/${v.id}/admit`),
    finish: (v) => link.post(`/api/visits/${v.id}/finish`),
    leave: (v) => link.post(`/api/visits/${v.id}/leave`),
    /** The server is told in front of whom; null: last. */
    async moveVisit(waiting, v, index) {
      if (waiting.findIndex((x) => x.id === v.id) === index) return;
      const rest = waiting.filter((x) => x.id !== v.id);
      await link.post(`/api/visits/${v.id}/place`, { beforeId: rest[index]?.id ?? null });
    },

    notices: (audience) =>
      link.watch(
        ['notices'],
        async () => {
          // The people entrusted with speeches have notices of their own.
          const all = onlyMySpace(audience)
            ? await link.get<Notice[]>('/api/notices/personal')
            : await link.get<Notice[]>('/api/notices', { hostId: officeOf(audience) ?? 'minister' });
          return all.map((n) => ({ ...n, audience: n.audience ?? audience }));
        },
        { empty: [] },
      ),
    // Someone else's bell (the super-admin's view of a desk) stays unread.
    markNoticeRead: (n) => link.post(`/api/notices/${n.id}/read`).catch(unlessLate),
    delegate: (_, title, page, note) => link.post('/api/notices/delegate', { title, link: page, note }),

    /** Those the office sent, and those this person received today. */
    summons: (day, days = 1) =>
      link.watch(
        ['summons'],
        async () => {
          const from = startOfDay(day);
          const to = addDays(from, days);
          const lists = await Promise.all([
            ...officesOf(link).map((hostId) => link.get<Summon[]>('/api/summons', { hostId, from, to })),
            link.get<Summon[]>('/api/summons/mine'),
          ]);
          const all = new Map(lists.flat().map((s) => [s.id, summon(s)]));
          return [...all.values()].filter((s) => s.createdAt >= from && s.createdAt < to).sort(newest);
        },
        { empty: [] },
      ),
    summon: (hostId, p, urgency, note) => link.post('/api/summons', { hostId, toPersonId: p.id, urgency, note }),
    callIn: (_, p) => link.post('/api/summons/call', { personId: p?.id ?? null }),
    answerSummon: (s, status, etaMinutes) => link.post(`/api/summons/${s.id}/reply`, { status, etaMinutes }),
    summonArrived: (s) => link.post(`/api/summons/${s.id}/arrived`),
    withdrawSummon: (s) => link.post(`/api/summons/${s.id}/withdraw`),

    // Only what the head of that office decides.
    setAvailable: (host, available) => link.put(`/api/presence/offices/${host}`, { available }),

    // ---- Calls: the voice goes straight between the two devices ------------------
    calls: (from) =>
      link.watch(['calls'], async () => (await link.get<VoiceCall[]>('/api/calls')).filter((c) => c.createdAt >= from), {
        empty: [],
      }),
    startCall: (d) => link.post<VoiceCall>('/api/calls', { toLine: d.toLine, offer: sdp(d.offer) }),
    async answerCall(id, answer) {
      try {
        await link.post(`/api/calls/${id}/answer`, sdp(answer));
        return true;
      } catch (e) {
        if (isLate(e)) return false;
        throw e;
      }
    },
    closeCall: (id, status) => link.post(`/api/calls/${id}/status`, { status }).catch(unlessLate),
    // The server knows which side is asking, and gives the other one's.
    callCandidates: (id) => {
      const all: Awaited<Candidates> = [];
      let after = 0;
      return link.watch<Awaited<Candidates>>(
        ['calls'],
        async () => {
          const more = await link.get<{ seq: number; candidate: RTCIceCandidateInit }[]>(`/api/calls/${id}/candidates`, {
            after,
          });
          for (const { seq, candidate } of more) {
            after = seq;
            all.push({ ...candidate, id: String(seq) });
          }
          return [...all];
        },
        { empty: [], when: (e) => e.id === id },
      );
    },
    sendCandidate: (id, _: CallSide, c) =>
      link
        .post(`/api/calls/${id}/candidates`, {
          candidate: c.candidate,
          sdpMid: c.sdpMid,
          sdpMLineIndex: c.sdpMLineIndex,
        })
        .catch(unlessLate),
  } satisfies Partial<Api>;
}
type Candidates = Promise<(RTCIceCandidateInit & { id: string })[]>;

const sdp = (d?: RTCSessionDescriptionInit | null) => ({ type: d?.type, sdp: d?.sdp });

/** The heads of the two offices, for the hall's screen. */
export const headsOf = (b: Board): Person[] =>
  b.heads.map((h) => ({ ...h, id: h.hostId, categoryId: '', role: principalOf(h.hostId) }));
