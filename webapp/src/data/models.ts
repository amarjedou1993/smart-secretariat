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
  | 'wallScreen';

export interface AppUser {
  uid: string;
  personId: string;
  displayName: string;
  initials: string;
  role: Role;
  /** Sign-in address of a dashboard account. */
  email?: string | null;
}

/** How someone signs in: a tablet with a PIN, or the web with an e-mail. */
export type AccountKind = 'device' | 'dashboard';

export interface Account extends AppUser {
  kind: AccountKind;
  /** Typed once on a tablet to give it to this person. */
  enrolmentCode?: string | null;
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
}

export interface Person extends Stored {
  fullName: string;
  titleFr: string;
  titleAr: string;
  categoryId: string;
  role: Role;
  directorateId?: string | null;
  photoUrl?: string | null;
  office?: string | null;
  extension?: string | null;
  canBeSummoned?: boolean;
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
}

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
}

export type NoticeKind = 'rescheduled' | 'cancelled' | 'delegated' | 'added';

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
}

export type Presence = 'office' | 'meeting' | 'away';

export type AudienceStatus =
  | 'pending'
  | 'accepted'
  | 'proposed'
  | 'declined'
  | 'cancelled';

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
  toPersonId: string;
  toName: string;
  fromName: string;
  urgency: SummonUrgency;
  note?: string | null;
  createdAt: Date;
  status: SummonStatus;
  respondedAt?: Date | null;
  etaMinutes?: number | null;
}
export const isSummonOpen = (s: Summon) =>
  s.status === 'sent' || s.status === 'coming' || s.status === 'delayed';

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

export type InstructionStatus =
  | 'sent'
  | 'acknowledged'
  | 'inProgress'
  | 'blocked'
  | 'done'
  | 'validated'
  | 'cancelled';

export interface Instruction extends Stored {
  hostId: OfficeId;
  groupId: string;
  title: string;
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

export const endOf = (a: Pick<Appointment, 'start' | 'minutes'>) =>
  new Date(a.start.getTime() + a.minutes * 60_000);

export const isMeetingLive = (m: Meeting, now: Date) => !m.cancelled && m.start <= now && now < endOf(m);

/** Still in the hands of the person who received it. */
export const isInstructionOpen = (i: Instruction) =>
  i.status !== 'validated' && i.status !== 'cancelled' && i.status !== 'done';
export const isInstructionLate = (i: Instruction, now: Date) =>
  isInstructionOpen(i) && !!i.dueAt && i.dueAt < now;

export const isFolderLate = (f: SignFolder, now: Date) =>
  f.status === 'waiting' && !!f.dueAt && f.dueAt < now;

/** The principal asked for it and is still waiting for it to be brought. */
export const isFolderWanted = (f: SignFolder) =>
  f.status === 'waiting' &&
  !!f.wantedAt &&
  (!f.broughtAt || f.broughtAt < f.wantedAt);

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
