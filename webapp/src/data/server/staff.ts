import type { Api } from '../api';
import type {
  AudienceRequest,
  Instruction,
  Meeting,
  PhotoRequest,
  Presence,
  SignFolder,
} from '../models';
import type { ServerLink } from './link';
import { newest } from './reception';

/** A stored picture stays; a new one is sent first, and the record points to it. */
export async function stored(link: ServerLink, photo?: string | null): Promise<string | null> {
  if (!photo) return null;
  if (!photo.startsWith('data:')) return photo;
  const [head, body] = photo.split(',');
  const bytes = Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
  return link.upload('portrait', new Blob([bytes], { type: head.slice(5).split(';')[0] }));
}

/** « Mon espace », audience requests, instructions, parapheurs and meetings. */
export function staffCommands(link: ServerLink) {
  const list = <T>(topic: string, path: string, query: Record<string, string> | undefined, by: (a: T, b: T) => number) =>
    link.watch<T[]>([topic], async () => (await link.get<T[]>(path, query)).sort(by), { empty: [] });
  const received = (a: SignFolder, b: SignFolder) => b.receivedAt.getTime() - a.receivedAt.getTime();
  const byStart = (a: Meeting, b: Meeting) => a.start.getTime() - b.start.getTime();
  /** A recorded instruction has no title. */
  const instructions = (path: string, query?: Record<string, string>) =>
    link.watch(
      ['instructions'],
      async () =>
        (await link.get<Instruction[]>(path, query)).map((i) => ({ ...i, title: i.title ?? '' })).sort(newest),
      { empty: [] },
    );
  const meeting = (m: Meeting): Meeting => ({ ...m, inviteeIds: m.invitees.map((i) => i.personId) });
  const meetings = (path: string, query?: Record<string, string>) =>
    link.watch(['meetings'], async () => (await link.get<Meeting[]>(path, query)).map(meeting).sort(byStart), {
      empty: [],
    });
  const folder = (f: SignFolder, step: string, body?: object) => link.post(`/api/folders/${f.id}/${step}`, body);
  const audience = (r: AudienceRequest, step: string, body?: object) =>
    link.post(`/api/audiences/${r.id}/${step}`, body);
  const instruction = (i: Instruction, step: string, body?: object) =>
    link.post(`/api/instructions/${i.id}/${step}`, body);

  return {
    // ---- One's own space -----------------------------------------------------
    presence: () =>
      link.watch<Record<string, Presence>>(
        ['presence'],
        async () => {
          const p = await link.get<{ people: Record<string, Presence>; offices: Record<string, boolean> }>('/api/presence');
          return {
            ...p.people,
            // The switch of the head of an office.
            ...Object.fromEntries(Object.entries(p.offices).map(([o, on]) => [o, on ? 'office' : 'away'])),
          };
        },
        { empty: {} },
      ),
    setPresence: (status) => link.put('/api/presence/mine', { status }),
    photoRequests: () =>
      list<PhotoRequest>('photoRequests', '/api/photo-requests', undefined, (a, b) => a.requestedAt.getTime() - b.requestedAt.getTime()),
    myPhoto: () =>
      link.watch(
        ['photoRequests'],
        async () => (await link.get<PhotoRequest[]>('/api/photo-requests/mine')).at(0) ?? null,
        { empty: null },
      ),
    submitPhoto: async (_, photo) => link.put('/api/photo-requests/mine', { photo: await stored(link, photo) }),
    withdrawPhoto: (personId) => link.delete(`/api/photo-requests/${personId}`),
    approvePhoto: (r) => link.post(`/api/photo-requests/${r.personId}/approve`),
    rejectPhoto: (r) => link.delete(`/api/photo-requests/${r.personId}`),

    // ---- Audiences -------------------------------------------------------------
    audiences: (hostId) => list<AudienceRequest>('audiences', '/api/audiences', { hostId }, newest),
    myAudiences: () => list<AudienceRequest>('audiences', '/api/audiences/mine', undefined, newest),
    requestAudience: (_, { host: hostId, ...d }) => link.post('/api/audiences', { hostId, ...d }),
    acceptAudience: (r, start, note) => audience(r, 'accept', { start, note }),
    proposeAudience: (r, start, note) => audience(r, 'propose', { start, note }),
    declineAudience: (r, note) => audience(r, 'decline', { note }),
    confirmAudience: (r) => audience(r, 'confirm'),
    askAnotherTime: (r, start, note) => audience(r, 'ask-another', { start, note }),
    cancelAudience: (r) => audience(r, 'cancel'),

    // ---- Parapheurs --------------------------------------------------------------
    // The SG's list keeps what went on to the Minister.
    folders: (hostId) => list<SignFolder>('folders', '/api/folders', { hostId }, received),
    myFolders: () => list<SignFolder>('folders', '/api/folders/mine', undefined, received),
    async logFolder(hostId, { from, ...d }, existing) {
      const form = {
        hostId,
        ...d,
        fromDirectorateId: from.id,
        photo: existing?.photo ?? null,
        version: existing?.version ?? 0,
      };
      if (existing) await link.put(`/api/folders/${existing.id}`, form);
      else await link.post('/api/folders', form);
    },
    signFolder: (f) => folder(f, 'sign'),
    visaFolder: (f) => folder(f, 'visa'),
    returnFolder: (f, remark) => folder(f, 'return', { remark }),
    wantFolder: (f) => folder(f, 'want'),
    folderBrought: (f) => folder(f, 'brought'),
    reopenFolder: (f) => folder(f, f.status === 'handedBack' ? 'take-back' : 'reopen'),
    handBackFolder: (f) => folder(f, 'hand-back'),

    // ---- Instructions --------------------------------------------------------------
    instructions: (hostId) => instructions('/api/instructions', { hostId }),
    myInstructions: () => instructions('/api/instructions/mine'),
    async sendInstruction(hostId, d) {
      // Stored once for all, before anyone is told of it.
      const recordings = await Promise.all(
        (d.voices ?? []).map(async (v) => ({
          file: await link.upload('voice', new Blob([v.data as BlobPart], { type: v.mime }), hostId),
          seconds: v.seconds,
        })),
      );
      const sent = await link.post<Instruction[]>('/api/instructions', {
        hostId,
        toPersonIds: d.to.map((p) => p.id),
        title: d.title.trim() || null,
        details: d.details,
        priority: d.priority,
        dueAt: d.dueAt,
        recordings,
      });
      return d.to.map((p) => sent.find((i) => i.toPersonId === p.id)!.id);
    },
    reportInstruction: (i, status, note) => instruction(i, 'report', { status, note }),
    validateInstruction: (i) => instruction(i, 'validate'),
    sendBackInstruction: (i, note) => instruction(i, 'send-back', { note }),
    withdrawInstruction: (i) => instruction(i, 'withdraw'),

    // ---- Meetings ------------------------------------------------------------------
    meetings: (hostId) => meetings('/api/meetings', { hostId }),
    myMeetings: () => meetings('/api/meetings/mine'),
    async saveMeeting(hostId, { invitees, ...d }, existing) {
      const form = {
        hostId,
        ...d,
        inviteeIds: invitees.map((p) => p.id),
        urgent: !!d.urgent,
        speechWanted: !!d.speechWanted,
        version: existing?.version ?? 0,
      };
      if (existing) await link.put(`/api/meetings/${existing.id}`, form);
      else await link.post('/api/meetings', form);
    },
    cancelMeeting: (m) => link.post(`/api/meetings/${m.id}/cancel`),
    closeMeeting: (m) => link.post(`/api/meetings/${m.id}/close`),
    answerMeeting: (m, response, delegate) => link.post(`/api/meetings/${m.id}/respond`, { response, delegate }),
    addDecision: (m, { person, ...d }) =>
      link.post(`/api/meetings/${m.id}/decisions`, {
        ...d,
        personId: person?.id ?? null,
        asInstruction: !!person && d.asInstruction,
      }),
    removeDecision: (m, id) => link.delete(`/api/meetings/${m.id}/decisions/${id}`),
  } satisfies Partial<Api>;
}
