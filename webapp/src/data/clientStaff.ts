import { addDays, startOfDay } from '../lib/time';
import type { Api, Watch } from './api';
import type {
  AppUser,
  AudienceRequest,
  AuditArea,
  Instruction,
  Meeting,
  MeetingDecision,
  OfficeId,
  Organ,
  Person,
  PhotoRequest,
  Role,
  SignFolder,
  Summon,
  SummonUrgency,
} from './models';
import { storeFile } from './clientSpeeches';
import type { Query, Store, Write } from './store';

interface Tools {
  store: Store;
  clock: () => Date;
  user: () => AppUser;
  list: <T>(q: Query, shape?: (rows: T[]) => T[]) => Watch<T[]>;
  audit: (area: AuditArea, action: string, target: string, detail?: string | null) => void;
}

const blank = (s?: string | null) => s?.trim() || null;

/** A new person's role follows the category (roleForCategory in Flutter). */
const roleForCategory = (id: string): Role =>
  ({ sg: 'secretaryGeneral', director: 'director', deputy: 'deputyDirector', mission: 'chargeDeMission' } as const)[
    id as 'sg'
  ] ?? 'adviser';

/**
 * What passes between an office and the people of the ministry: summons,
 * instructions, meetings, requests, and the directory itself. Someone who is
 * not in an office only reads what is addressed to them: each list below asks
 * for exactly that, as the rules demand.
 */
export function staffCommands({ store, clock, user, list, audit }: Tools): Pick<
  Api,
  | 'allPeople'
  | 'summons'
  | 'myAudiences'
  | 'myInstructions'
  | 'myMeetings'
  | 'myFolders'
  | 'photoRequests'
  | 'myPhoto'
  | 'summon'
  | 'callIn'
  | 'answerSummon'
  | 'summonArrived'
  | 'withdrawSummon'
  | 'sendInstruction'
  | 'reportInstruction'
  | 'sendBackInstruction'
  | 'withdrawInstruction'
  | 'saveMeeting'
  | 'cancelMeeting'
  | 'answerMeeting'
  | 'addDecision'
  | 'removeDecision'
  | 'closeMeeting'
  | 'setPresence'
  | 'submitPhoto'
  | 'withdrawPhoto'
  | 'approvePhoto'
  | 'rejectPhoto'
  | 'requestAudience'
  | 'confirmAudience'
  | 'askAnotherTime'
  | 'cancelAudience'
  | 'savePerson'
  | 'saveStaffCategories'
  | 'deleteStaffCategory'
  | 'saveOrgan'
> {
  const set = (collection: string, id: string, data: object): Write => ({
    kind: 'set',
    collection,
    id,
    data: data as Record<string, unknown>,
  });
  const patch = (collection: string, id: string, data: object) =>
    store.commit([{ kind: 'patch', collection, id, data: data as Record<string, unknown> }]);
  const answer = (s: Summon, data: Partial<Summon>) =>
    patch('summons', s.id, { ...data, respondedAt: clock() });
  const newest = <T extends { createdAt: Date }>(r: T[]) =>
    r.sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime());

  const sendInstruction: Api['sendInstruction'] = async (host, d) => {
    const groupId = store.newId('instructions');
    // One recording for all, stored before anyone is told of it.
    const voice = d.voice && (await storeFile({ store, clock, user }, 'voice', host, d.voice.mime, d.voice.data));
    const made = d.to.map((p) => ({
      id: store.newId('instructions'),
      hostId: host,
      groupId,
      title: d.title.trim(),
      details: blank(d.details),
      voice: voice ?? null,
      voiceSeconds: d.voice?.seconds ?? null,
      toPersonId: p.id,
      toName: p.fullName,
      fromName: user().displayName,
      priority: d.priority,
      dueAt: d.dueAt,
      createdAt: clock(),
      status: 'sent',
      progressNote: null,
      reviewNote: null,
      updatedAt: null,
    }));
    await store.commit(made.map((i) => set('instructions', i.id, i)));
    audit('instructions', 'instructionSent', d.to.map((p) => p.fullName).join(', '), d.title.trim());
    return made.map((i) => i.id);
  };

  /** null: the desk of the office, whoever sits there. */
  const call = async (host: OfficeId, p: Person | null, toName: string, urgency: SummonUrgency, note: string) => {
    await store.commit([
      set('summons', store.newId('summons'), {
        hostId: host,
        toPersonId: p?.id ?? '',
        ...(p ? {} : { toDesk: true }),
        toName,
        fromName: user().displayName,
        urgency,
        note: blank(note),
        createdAt: clock(),
        status: 'sent',
        respondedAt: null,
        etaMinutes: null,
      }),
    ]);
    audit('summons', 'summonSent', toName);
  };

  return {
    allPeople: () =>
      list<Person>({ collection: 'people' }, (r) =>
        r.sort((a, b) => a.fullName.localeCompare(b.fullName)),
      ),
    summons: (from, days = 1) =>
      list<Summon>(
        {
          collection: 'summons',
          where: [
            ['createdAt', '>=', startOfDay(from)],
            ['createdAt', '<', addDays(startOfDay(from), days)],
          ],
        },
        newest,
      ),
    myAudiences: (uid) =>
      list<AudienceRequest>({ collection: 'audiences', where: [['fromUid', '==', uid]] }, newest),
    myInstructions: (personId) =>
      list<Instruction>({ collection: 'instructions', where: [['toPersonId', '==', personId]] }, newest),
    myMeetings: (personId) =>
      list<Meeting>({ collection: 'meetings', where: [['inviteeIds', 'array-contains', personId]] }, (r) =>
        r.sort((a, b) => a.start.getTime() - b.start.getTime()),
      ),
    myFolders: (directorateId) =>
      list<SignFolder>(
        { collection: 'folders', where: [['fromDirectorateId', '==', directorateId]] },
        (r) => r.sort((a, b) => b.receivedAt.getTime() - a.receivedAt.getTime()),
      ),
    photoRequests: () =>
      list<PhotoRequest>({ collection: 'photoRequests' }, (r) =>
        r.sort((a, b) => a.requestedAt.getTime() - b.requestedAt.getTime()),
      ),
    myPhoto: (personId) => (next, fail) =>
      store.watchDoc('photoRequests', personId, (d) => next(d as unknown as PhotoRequest | null), fail),

    // ---- Summons ---------------------------------------------------------
    summon: (host, p, urgency, note) => call(host, p, p.fullName, urgency, note),
    callIn: (host, p, deskName) => call(host, p, p?.fullName ?? deskName, 'immediate', ''),
    answerSummon: (s, status, etaMinutes) =>
      answer(s, { status, ...(etaMinutes ? { etaMinutes } : {}) }),
    summonArrived: (s) => answer(s, { status: 'arrived' }),
    async withdrawSummon(s) {
      await answer(s, { status: 'cancelled' });
      audit('summons', 'summonWithdrawn', s.toName);
    },

    // ---- Instructions ----------------------------------------------------
    sendInstruction,
    reportInstruction: (i, status, note) =>
      patch('instructions', i.id, {
        status,
        ...(blank(note) ? { progressNote: blank(note) } : {}),
        updatedAt: clock(),
      }),
    async sendBackInstruction(i, note) {
      await patch('instructions', i.id, { status: 'inProgress', reviewNote: blank(note), updatedAt: clock() });
      audit('instructions', 'instructionSentBack', i.toName, i.title);
    },
    async withdrawInstruction(i) {
      await patch('instructions', i.id, { status: 'cancelled', updatedAt: clock() });
      audit('instructions', 'instructionWithdrawn', i.toName, i.title);
    },

    // ---- Meetings --------------------------------------------------------
    async saveMeeting(host, d, existing) {
      const fields = {
        title: d.title.trim(),
        agenda: blank(d.agenda),
        location: blank(d.location),
        start: d.start,
        minutes: d.minutes,
        inviteeIds: d.invitees.map((p) => p.id),
        organIds: d.organIds,
        urgent: !!d.urgent,
        speechWanted: !!d.speechWanted,
        guests: d.guests.map((g) => ({
          name: g.name.trim(),
          title: blank(g.title),
          organId: g.organId ?? null,
          phone: blank(g.phone),
        })),
      };
      /** Answers already given stay, for the people still invited. */
      const invitees = (before: Meeting['invitees']) =>
        d.invitees.map(
          (p) =>
            before.find((i) => i.personId === p.id) ?? {
              personId: p.id,
              name: p.fullName,
              titleFr: p.titleFr,
              titleAr: p.titleAr,
              response: 'pending' as const,
              delegate: null,
              respondedAt: null,
            },
        );
      if (existing) {
        await store.change('meetings', existing.id, (m) => ({
          ...fields,
          invitees: invitees((m as unknown as Meeting).invitees),
        }));
      } else {
        await store.commit([
          set('meetings', store.newId('meetings'), {
            ...fields,
            hostId: host,
            invitees: invitees([]),
            createdAt: clock(),
            createdBy: user().displayName,
            decisions: [],
            cancelled: false,
            closedAt: null,
            requestId: null,
          }),
        ]);
      }
      audit('meetings', existing ? 'meetingEdited' : 'meetingConvened', fields.title);
    },
    async cancelMeeting(m) {
      await patch('meetings', m.id, { cancelled: true });
      audit('meetings', 'meetingCancelled', m.title);
    },
    answerMeeting: (m, response, delegate) => {
      const me = user().personId;
      return store.change('meetings', m.id, (row) => ({
        invitees: (row as unknown as Meeting).invitees.map((i) =>
          i.personId === me
            ? {
                ...i,
                response,
                delegate: response === 'represented' ? blank(delegate) : null,
                respondedAt: clock(),
              }
            : i,
        ),
      }));
    },
    async addDecision(m, d) {
      const decision: MeetingDecision = {
        id: store.newId('decisions'),
        text: d.text.trim(),
        personId: d.person?.id ?? null,
        personName: d.person?.fullName ?? null,
        dueAt: d.dueAt,
        instructionId: null,
      };
      if (d.person && d.asInstruction) {
        [decision.instructionId] = await sendInstruction(m.hostId, {
          to: [d.person],
          title: d.text,
          details: m.title,
          priority: 'normal',
          dueAt: d.dueAt,
        });
      }
      await store.change('meetings', m.id, (row) => ({
        decisions: [...((row as unknown as Meeting).decisions ?? []), decision],
      }));
      audit('meetings', 'decisionRecorded', m.title, decision.text);
    },
    removeDecision: (m, id) =>
      store.change('meetings', m.id, (row) => ({
        decisions: ((row as unknown as Meeting).decisions ?? []).filter((x) => x.id !== id),
      })),
    async closeMeeting(m) {
      await patch('meetings', m.id, { closedAt: clock() });
      audit('meetings', 'meetingClosed', m.title);
    },

    // ---- One's own space -------------------------------------------------
    setPresence: (status) =>
      store.commit([set('presence', user().personId, { status, updatedAt: clock() })]),
    submitPhoto: (p, photo) =>
      store.commit([
        set('photoRequests', p.id, {
          personId: p.id,
          personName: p.fullName,
          photo,
          requestedAt: clock(),
        }),
      ]),
    withdrawPhoto: (personId) =>
      store.commit([{ kind: 'delete', collection: 'photoRequests', id: personId }]),
    async approvePhoto(r) {
      await store.commit([
        { kind: 'patch', collection: 'people', id: r.personId, data: { photoUrl: r.photo } },
        { kind: 'delete', collection: 'photoRequests', id: r.personId },
      ]);
      audit('directory', 'photoApproved', r.personName);
    },
    async rejectPhoto(r) {
      await store.commit([{ kind: 'delete', collection: 'photoRequests', id: r.personId }]);
      audit('directory', 'photoRejected', r.personName);
    },
    async requestAudience(me, d) {
      await store.commit([
        set('audiences', store.newId('audiences'), {
          hostId: d.host,
          kind: d.kind,
          fromUid: user().uid,
          fromPersonId: me.id,
          fromName: me.fullName,
          fromTitleFr: me.titleFr,
          fromTitleAr: me.titleAr,
          subject: d.subject.trim(),
          urgent: d.urgent,
          minutes: d.minutes,
          preferred: d.preferred,
          requesterNote: null,
          createdAt: clock(),
          status: 'pending',
          scheduledStart: null,
          note: null,
          decidedBy: null,
          decidedAt: null,
          appointmentId: null,
          meetingId: null,
          organIds: d.organIds,
          attendeeIds: d.attendeeIds,
        }),
      ]);
      audit(
        d.kind === 'meeting' ? 'meetings' : 'audiences',
        d.kind === 'meeting' ? 'meetingRequested' : 'audienceRequested',
        me.fullName,
        d.subject.trim(),
      );
    },
    async confirmAudience(r) {
      const id = store.newId('appointments');
      await store.commit([
        set('appointments', id, {
          hostId: r.hostId,
          visitorName: r.fromName,
          organisation: r.fromTitleFr,
          categoryId: 'staff',
          subject: r.subject,
          location: null,
          start: r.scheduledStart,
          minutes: r.minutes,
          status: 'scheduled',
          rescheduledFrom: null,
          createdBy: user().displayName,
          audienceId: r.id,
        }),
        {
          kind: 'patch',
          collection: 'audiences',
          id: r.id,
          data: { status: 'accepted', appointmentId: id },
        },
      ]);
    },
    askAnotherTime: (r, start, note) =>
      patch('audiences', r.id, {
        status: 'pending',
        preferred: [start],
        requesterNote: blank(note),
        scheduledStart: null,
      }),
    cancelAudience: (r) => patch('audiences', r.id, { status: 'cancelled' }),

    // ---- Directory -------------------------------------------------------
    async savePerson(d, existing) {
      const data = {
        ...d,
        fullName: d.fullName.trim(),
        titleFr: d.titleFr.trim(),
        titleAr: d.titleAr.trim(),
        office: blank(d.office),
        extension: blank(d.extension),
      };
      await store.commit([
        existing
          ? { kind: 'patch', collection: 'people', id: existing.id, data }
          : set('people', store.newId('people'), {
              ...data,
              role: roleForCategory(d.categoryId),
              canBeSummoned: true,
            }),
      ]);
      audit('directory', 'personSaved', data.fullName);
    },
    saveStaffCategories: (all) =>
      store.commit(
        all.map((c) =>
          set('staffCategories', c.id || store.newId('staffCategories'), {
            nameFr: c.nameFr.trim(),
            nameAr: c.nameAr.trim(),
            order: c.order,
          }),
        ),
      ),
    deleteStaffCategory: (id) =>
      store.commit([{ kind: 'delete', collection: 'staffCategories', id }]),
    async saveOrgan(d, id) {
      const data: Omit<Organ, 'id'> = {
        nameFr: d.nameFr.trim(),
        nameAr: d.nameAr.trim(),
        shortName: blank(d.shortName),
        headName: blank(d.headName),
        headTitle: blank(d.headTitle),
        phone: blank(d.phone),
        contacts: d.contacts
          .filter((c) => c.name.trim())
          .map((c) => ({ name: c.name.trim(), title: blank(c.title), organId: null, phone: blank(c.phone) })),
        active: d.active,
      };
      await store.commit([
        id
          ? { kind: 'patch', collection: 'organs', id, data: { ...data } }
          : set('organs', store.newId('organs'), data),
      ]);
    },
  };
}
