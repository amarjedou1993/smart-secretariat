/**
 * The records of the app, with exactly the field names of
 * lib/data/models.dart: the Flutter app, the Firestore demo and the
 * ministry's server all speak this shape.
 */

import type { ProtocolDay } from './protocol';

export type OfficeId = 'minister' | 'sg';

export type Role =
  | 'minister'
  | 'secretariat'
  | 'reception'
  | 'secretaryGeneral'
  | 'director'
  | 'deputyDirector'
  | 'adviser'
  | 'chargeDeMission'
  | 'superAdmin'
  | 'sgSecretariat'
  | 'wallScreen'
  /** « Directeur de Cabinet »: coordinates the Minister's office. */
  | 'cabinetDirector';

export interface AppUser {
  uid: string;
  personId: string;
  displayName: string;
  initials: string;
  role: Role;
  /** Sign-in address of a dashboard account. */
  email?: string | null;
  /** The super-admin chose this password: the person should change it. */
  secretProvisional?: boolean;
}

/** How someone signs in: a tablet with a PIN, or the web with an e-mail. */
export type AccountKind = 'device' | 'dashboard';

export interface Account extends AppUser {
  kind: AccountKind;
  /** Typed once on a tablet to give it to this person. */
  enrolmentCode?: string | null;
  /** A code was given and not used yet, even when it can no longer be shown. */
  codeWaits?: boolean;
}

/** An office tablet, as it last reported itself (its account's uid). */
export interface Device {
  id: string;
  name: string;
  role: Role;
  lastSeen: Date;
  personId?: string | null;
  version?: string | null;
  platform?: string | null;
  locale?: string | null;
}
/** A tablet reports every minute while the app is open. */
export const isOnline = (d: Device, now: Date) => now.getTime() - d.lastSeen.getTime() < 3 * 60_000;

export const auditAreas = [
  'agenda',
  'reception',
  'summons',
  'audiences',
  'instructions',
  'meetings',
  'folders',
  'directory',
  'accounts',
  'settings',
] as const;
export type AuditArea = (typeof auditAreas)[number];

/** One line of the activity log: written once, never changed. */
export interface AuditEntry {
  id: string;
  at: Date;
  area: AuditArea;
  action: string;
  actorUid: string;
  actorName: string;
  target: string;
  detail?: string | null;
}

/** Set by the ministry's server; an edit sends back the version it read. */
interface Stored {
  id: string;
  version?: number;
}

export interface StaffCategory extends Stored {
  nameFr: string;
  nameAr: string;
  order: number;
}

export interface Directorate extends Stored {
  nameFr: string;
  nameAr: string;
  /** Place in the official organigramme. */
  order?: number;
  services?: Service[];
  /** The posts the official text gives this part of the ministry. */
  posts?: Post[];
  /** The Arabic words are a translation the ministry has not checked. */
  arToCheck?: boolean;
}

/** A service of a directorate. */
export interface Service {
  nameFr: string;
  nameAr: string;
}

/**
 * A post of the official organigramme, whoever holds it. A person holds it
 * through `postId`; until then it is to be confirmed.
 */
export interface Post {
  id: string;
  titleFr: string;
  titleAr: string;
  categoryId: string;
  /** How many people the official text gives this post; one when absent. */
  seats?: number;
}

export interface OpenPost {
  post: Post;
  directorate: Directorate;
  seats: number;
}

/** The posts nobody active holds, in the order of the organigramme. */
export function openPosts(directorates: Directorate[], people: Person[]): OpenPost[] {
  const held = new Map<string, number>();
  for (const p of people) {
    if (p.active !== false && p.postId) held.set(p.postId, (held.get(p.postId) ?? 0) + 1);
  }
  return [...directorates]
    .sort((a, b) => (a.order ?? 0) - (b.order ?? 0))
    .flatMap((directorate) =>
      (directorate.posts ?? []).map((post) => ({
        post,
        directorate,
        seats: (post.seats ?? 1) - (held.get(post.id) ?? 0),
      })),
    )
    .filter((o) => o.seats > 0);
}

export interface Person extends Stored {
  fullName: string;
  titleFr: string;
  titleAr: string;
  categoryId: string;
  role: Role;
  directorateId?: string | null;
  /** The post of the official organigramme this person holds, if any. */
  postId?: string | null;
  photoUrl?: string | null;
  office?: string | null;
  extension?: string | null;
  canBeSummoned?: boolean;
  /** The office an adviser works for. */
  attachedTo?: OfficeId | null;
  active?: boolean;
}

export type AlertStyle = 'standard' | 'priority' | 'special';

export interface VisitorCategory extends Stored {
  nameFr: string;
  nameAr: string;
  /** 1 (lowest) to 5 (highest): the default place in the queue. */
  priority: number;
  alert: AlertStyle;
  notifySecretariatOnReschedule?: boolean;
  /** The secretary types who the visitor is (« Autre »). */
  needsDetail?: boolean;
}

/**
 * What is in the agenda. Everything but a visit is an event the head of the
 * office goes to.
 */
export const eventKinds = ['visit', 'mission', 'protocol', 'ceremony', 'outsideMeeting'] as const;
export type EventKind = (typeof eventKinds)[number];

export type AppointmentStatus = 'scheduled' | 'done' | 'cancelled';

export interface Appointment extends Stored {
  hostId: OfficeId;
  visitorName: string;
  organisation?: string | null;
  categoryId: string;
  subject?: string | null;
  location?: string | null;
  start: Date;
  minutes: number;
  status: AppointmentStatus;
  rescheduledFrom?: Date | null;
  createdBy?: string | null;
  audienceId?: string | null;
  onWall?: boolean;
  /** Absent: a visit. For an event, visitorName is its title and categoryId is empty. */
  kind?: EventKind | null;
  urgent?: boolean | null;
  /** The head speaks there: the writer is expected to send the speech. */
  speechWanted?: boolean | null;
  /** Practical notes for the office (convoy, dress, protocol). */
  notes?: string | null;
  /** Who the visitor is, when the category asks for it. */
  categoryDetail?: string | null;
  seriesId?: string | null;
}

export type VisitStatus = 'waiting' | 'withHost' | 'done' | 'left';

export interface Visit extends Stored {
  hostId: OfficeId;
  visitorName: string;
  organisation?: string | null;
  categoryId: string;
  purpose?: string | null;
  appointmentId?: string | null;
  arrivedAt: Date;
  admittedAt?: Date | null;
  status: VisitStatus;
  /** Lower comes first. */
  rank: number;
  registeredBy?: string | null;
  /** The number of the day, when the server gives it. */
  ticket?: number;
  categoryDetail?: string | null;
  /** Cannot wait: said loudly, whatever the category. The rank stays the same. */
  urgent?: boolean | null;
  /** Taken at the desk, for a VIP or a diplomat. */
  photo?: string | null;
  /** Who comes with them. */
  delegation?: Delegate[] | null;
}

export interface Delegate {
  name: string;
  title?: string | null;
}

export type NoticeKind =
  | 'rescheduled'
  | 'cancelled'
  | 'delegated'
  | 'added'
  /** The speech of the event named by visitorName came; note is the file's name. */
  | 'speechAdded'
  /** The event starts soon and its speech has not come. */
  | 'speechMissing';

export interface Notice extends Stored {
  kind: NoticeKind;
  audience: Role;
  createdAt: Date;
  visitorName: string;
  categoryId?: string | null;
  appointmentId?: string | null;
  from?: Date | null;
  to?: Date | null;
  read: boolean;
  note?: string | null;
  link?: string | null;
  /** Rings; the others wait quietly in the bell. */
  urgent?: boolean | null;
}

export type Presence = 'office' | 'meeting' | 'away';

export type AudienceStatus = 'pending' | 'accepted' | 'proposed' | 'declined' | 'cancelled';

export interface AudienceRequest extends Stored {
  hostId: OfficeId;
  fromUid: string;
  fromPersonId: string;
  fromName: string;
  fromTitleFr: string;
  fromTitleAr: string;
  subject: string;
  urgent: boolean;
  minutes: number;
  preferred: Date[];
  requesterNote?: string | null;
  createdAt: Date;
  status: AudienceStatus;
  scheduledStart?: Date | null;
  note?: string | null;
  decidedBy?: string | null;
  decidedAt?: Date | null;
  appointmentId?: string | null;
  kind: 'audience' | 'meeting';
  organIds: string[];
  attendeeIds: string[];
  meetingId?: string | null;
}

export type SummonUrgency = 'normal' | 'urgent' | 'immediate';
export type SummonStatus = 'sent' | 'coming' | 'delayed' | 'unavailable' | 'arrived' | 'cancelled';

/** Someone of the ministry called to the office, and what they answered. */
export interface Summon extends Stored {
  hostId: OfficeId;
  /** Empty when the office's own desk is called. */
  toPersonId: string;
  /** « Faire venir » the office's own secretariat: rings on the desk, whoever sits there. */
  toDesk?: boolean | null;
  toName: string;
  fromName: string;
  urgency: SummonUrgency;
  note?: string | null;
  createdAt: Date;
  status: SummonStatus;
  respondedAt?: Date | null;
  etaMinutes?: number | null;
}
export const isSummonOpen = (s: Summon) => s.status === 'sent' || s.status === 'coming' || s.status === 'delayed';

/** A new portrait, waiting for the secretariat. Its id is the person's. */
export interface PhotoRequest extends Stored {
  personId: string;
  personName: string;
  photo: string;
  requestedAt: Date;
}

export type FolderPriority = 'normal' | 'urgent' | 'veryUrgent';
export type FolderStatus = 'waiting' | 'signed' | 'returned' | 'handedBack';

export interface SignFolder extends Stored {
  hostId: OfficeId;
  subject: string;
  fromDirectorateId: string;
  fromNameFr: string;
  fromNameAr: string;
  priority: FolderPriority;
  dueAt?: Date | null;
  photo?: string | null;
  note?: string | null;
  receivedAt: Date;
  receivedBy: string;
  status: FolderStatus;
  remark?: string | null;
  decidedAt?: Date | null;
  wantedAt?: Date | null;
  broughtAt?: Date | null;
  handedBackAt?: Date | null;
  visaAt?: Date | null;
  visaBy?: string | null;
}

export type MeetingResponse = 'pending' | 'present' | 'absent' | 'represented';

export interface MeetingInvitee {
  personId: string;
  name: string;
  titleFr: string;
  titleAr: string;
  response: MeetingResponse;
  delegate?: string | null;
  respondedAt?: Date | null;
}

export interface MeetingGuest {
  name: string;
  title?: string | null;
  organId?: string | null;
  phone?: string | null;
}

export interface MeetingDecision {
  id: string;
  text: string;
  personId?: string | null;
  personName?: string | null;
  dueAt?: Date | null;
  /** The instruction it was sent as. */
  instructionId?: string | null;
}

export interface Meeting extends Stored {
  hostId: OfficeId;
  title: string;
  agenda?: string | null;
  location?: string | null;
  start: Date;
  minutes: number;
  createdAt: Date;
  createdBy: string;
  invitees: MeetingInvitee[];
  inviteeIds: string[];
  decisions?: MeetingDecision[];
  /** Set once the minutes are closed. */
  closedAt?: Date | null;
  cancelled: boolean;
  organIds: string[];
  guests: MeetingGuest[];
  requestId?: string | null;
  urgent?: boolean | null;
  speechWanted?: boolean | null;
}

export interface Organ extends Stored {
  nameFr: string;
  nameAr: string;
  shortName?: string | null;
  headName?: string | null;
  headTitle?: string | null;
  phone?: string | null;
  contacts?: MeetingGuest[];
  active?: boolean;
}

export type InstructionStatus = 'sent' | 'acknowledged' | 'inProgress' | 'blocked' | 'done' | 'validated' | 'cancelled';

/** One recording of a spoken instruction. */
export interface VoiceRecording {
  /** Its address, for `api.readFile`. */
  file: string;
  seconds: number;
}

export interface Instruction extends Stored {
  hostId: OfficeId;
  groupId: string;
  /** Empty when it was only spoken. */
  title: string;
  /** What was spoken, in order; read it with [recordingsOf]. */
  recordings?: VoiceRecording[];
  /** The only recording, when it was sent before one could hold several. */
  voice?: string | null;
  voiceSeconds?: number | null;
  details?: string | null;
  toPersonId: string;
  toName: string;
  fromName: string;
  priority: 'normal' | 'high' | 'urgent';
  dueAt?: Date | null;
  createdAt: Date;
  status: InstructionStatus;
  progressNote?: string | null;
  reviewNote?: string | null;
  updatedAt?: Date | null;
}

export const recordingsOf = (i: Instruction): VoiceRecording[] =>
  i.recordings?.length ? i.recordings : i.voice ? [{ file: i.voice, seconds: i.voiceSeconds ?? 0 }] : [];

export const appModules = [
  'folders',
  'audiences',
  'instructions',
  'meetings',
  'brief',
  'organs',
  'sgOffice',
  'performance',
  'protocol',
  'wall',
  'calls',
  'speeches',
  /** Orders given by voice to the app itself. */
  'spoken',
] as const;
export type AppModule = (typeof appModules)[number];

export interface AppSettings {
  ministryFr: string;
  ministryAr: string;
  /** Meeting places offered as one-tap choices; empty: the usual two. */
  rooms: string[];
  /** How long before a meeting the reminder rings. */
  reminderMinutes: number;
  /** Spoken announcements on the tablets. */
  voice: boolean;
  modulesOff: AppModule[];
  /** Friday prayer, in minutes after midnight. */
  prayerStart: number;
  prayerEnd: number;
  /** Days added to the computed Hijri date (-2 to +2). */
  hijriAdjust: number;
  /** null: the built-in protocol calendar. */
  protocolDays?: ProtocolDay[] | null;
}

export const defaultSettings: AppSettings = {
  ministryFr: 'Ministère de la Culture',
  ministryAr: 'وزارة الثقافة',
  rooms: [],
  reminderMinutes: 10,
  voice: true,
  modulesOff: [],
  prayerStart: 13 * 60 + 30,
  prayerEnd: 15 * 60,
  hijriAdjust: 0,
};

export const endOf = (a: Pick<Appointment, 'start' | 'minutes'>) => new Date(a.start.getTime() + a.minutes * 60_000);

export const isMeetingLive = (m: Meeting, now: Date) => !m.cancelled && m.start <= now && now < endOf(m);

/** Still in the hands of the person who received it. */
export const isInstructionOpen = (i: Instruction) => i.status !== 'validated' && i.status !== 'cancelled' && i.status !== 'done';
export const isInstructionLate = (i: Instruction, now: Date) => isInstructionOpen(i) && !!i.dueAt && i.dueAt < now;

export const isFolderLate = (f: SignFolder, now: Date) => f.status === 'waiting' && !!f.dueAt && f.dueAt < now;

/** The principal asked for it and is still waiting for it to be brought. */
export const isFolderWanted = (f: SignFolder) =>
  f.status === 'waiting' && !!f.wantedAt && (!f.broughtAt || f.broughtAt < f.wantedAt);

const priorityOrder: Record<FolderPriority, number> = {
  veryUrgent: 0,
  urgent: 1,
  normal: 2,
};

/** Most pressing first: priority, then deadline, then the oldest. */
export function compareFolders(a: SignFolder, b: SignFolder): number {
  const p = priorityOrder[a.priority] - priorityOrder[b.priority];
  if (p) return p;
  if (a.dueAt && b.dueAt) {
    const d = a.dueAt.getTime() - b.dueAt.getTime();
    if (d) return d;
  } else if (a.dueAt || b.dueAt) {
    return a.dueAt ? -1 : 1;
  }
  return a.receivedAt.getTime() - b.receivedAt.getTime();
}

export type CallStatus = 'ringing' | 'accepted' | 'declined' | 'missed' | 'busy' | 'cancelled' | 'ended';

/** An audio call between two lines: a person's id, or a desk's. */
export interface VoiceCall extends Stored {
  fromUid: string;
  fromLine: string;
  fromName: string;
  toLine: string;
  toName: string;
  createdAt: Date;
  status: CallStatus;
  answeredAt?: Date | null;
  endedAt?: Date | null;
  /** The connection each side describes ({ type, sdp }). */
  offer?: RTCSessionDescriptionInit | null;
  answer?: RTCSessionDescriptionInit | null;
}
export type CallSide = 'caller' | 'callee';

// ---- Speeches, permissions, sounds ---------------------------------------------

/**
 * What the super-admin entrusts to a named member of staff for one office:
 * « protocol » adds missions and ceremonies, « speeches » sends the speeches.
 */
export const permissions = ['protocol', 'speeches'] as const;
export type Permission = (typeof permissions)[number];
export type Grant = `${Permission}:${OfficeId}`;

/** One version of the speech for an appointment or a meeting. */
export interface Speech extends Stored {
  hostId: OfficeId;
  appointmentId?: string | null;
  meetingId?: string | null;
  /** Address of the PDF. */
  file: string;
  name: string;
  urgent?: boolean | null;
  /** 1, 2, 3… for one event: the highest is the current version. */
  number: number;
  uploadedBy: string;
  uploadedByName: string;
  uploadedAt: Date;
}

/**
 * A line of an office's calendar as the people entrusted with it see it.
 * Without a title, the head is busy, and that is all.
 */
export interface SharedEvent {
  id: string;
  hostId: OfficeId;
  start: Date;
  minutes: number;
  meeting?: boolean;
  kind?: EventKind;
  title?: string;
  location?: string | null;
  urgent?: boolean;
  notes?: string | null;
  speechWanted?: boolean;
  /** This person added it, and may change it. */
  editable?: boolean;
  /** Set by the ministry's server; an edit sends it back. */
  version?: number;
}

/** The kinds of alert, and the sound each has until the person chooses. */
export const defaultSounds = {
  vip: 'urgent',
  urgent: 'urgent',
  meeting: 'call',
  protocol: 'carillon',
  summons: 'urgent',
  call: 'call',
  folder: 'call',
  update: 'soft',
} as const satisfies Record<string, SoundName>;
export type AlertType = keyof typeof defaultSounds;
export const alertTypes = Object.keys(defaultSounds) as AlertType[];

/** The sounds offered (assets/sounds), from calm to pressing; then none at all. */
export const soundNames = ['soft', 'crystal', 'marimba', 'carillon', 'strings', 'call', 'urgent', 'silent'] as const;
export type SoundName = (typeof soundNames)[number];
export type Sounds = Record<AlertType, SoundName>;

/**
 * What a person swiped out of their own lists: `call_x7f` to the time the
 * thing had then. The record itself stays; it comes back when it changes
 * later. 0 puts it back.
 */
export type Cleared = Record<string, number>;
export type ClearKind = 'notice' | 'request' | 'answer' | 'task' | 'photo' | 'call' | 'summon' | 'visit' | 'folder' | 'meeting';
export const clearKey = (kind: ClearKind, id: string) => `${kind}_${id}`;
