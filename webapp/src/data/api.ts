import type {
  Account,
  AccountKind,
  Appointment,
  AppSettings,
  AppUser,
  AudienceRequest,
  AuditEntry,
  CallSide,
  CallStatus,
  Device,
  Directorate,
  Grant,
  Instruction,
  Meeting,
  MeetingGuest,
  MeetingResponse,
  Notice,
  OfficeId,
  Organ,
  Person,
  Delegate,
  PhotoRequest,
  Presence,
  Role,
  SharedEvent,
  SignFolder,
  Sounds,
  Cleared,
  Speech,
  StaffCategory,
  Summon,
  SummonUrgency,
  Visit,
  VisitorCategory,
  VoiceCall,
  FolderPriority,
} from './models';

export type Unsubscribe = () => void;
export type Watch<T> = (next: (value: T) => void, fail: (error: unknown) => void) => Unsubscribe;

/** Why a sign-in or a command was refused; [code] picks the message. */
export class ApiError extends Error {
  readonly code: string;
  constructor(code: string) {
    super(code);
    this.code = code;
  }
}

export interface Auth {
  /** Emits the signed-in user, or null. First call: the restored session. */
  watchUser: Watch<AppUser | null>;
  signIn(email: string, password: string): Promise<void>;
  signOut(): Promise<void>;
  /** Sends a link to choose a new password. Never says whether the account exists. */
  resetPassword(email: string, lang: 'fr' | 'ar'): Promise<void>;
  /** The ministry's server only: one's own password. */
  changeSecret?(current: string, next: string): Promise<void>;
}
/** A new sign-in, without leaving one's own session. Returns its uid. */
export type CreateIdentity = (email: string, password: string) => Promise<string>;

export interface VisitDraft {
  visitorName: string;
  categoryId: string;
  organisation?: string;
  purpose?: string;
  appointmentId?: string;
  categoryDetail?: string;
  urgent?: boolean;
  photo?: string | null;
  delegation?: Delegate[];
}

export type AppointmentDraft = Pick<
  Appointment,
  | 'hostId'
  | 'visitorName'
  | 'organisation'
  | 'categoryId'
  | 'subject'
  | 'location'
  | 'start'
  | 'minutes'
  | 'onWall'
  | 'kind'
  | 'urgent'
  | 'speechWanted'
  | 'notes'
  | 'categoryDetail'
>;

export interface FolderDraft {
  subject: string;
  from: Directorate;
  priority: FolderPriority;
  dueAt: Date | null;
  note: string;
  /** The first page, photographed. */
  photo: string | null;
}

export interface AccountDraft {
  kind: AccountKind;
  role: Role;
  /** Required for a tablet, except the hall's screen. */
  person: Person | null;
  name: string;
  /** Web accounts. */
  email: string;
  password: string;
  /** Tablets. */
  pin: string;
}
/** What the microphone took. */
export interface VoiceNote {
  data: Uint8Array;
  mime: string;
  seconds: number;
}

export interface InstructionDraft {
  /** One record each, so everyone moves their own forward. */
  to: Person[];
  /** May be empty with [voices]. */
  title: string;
  /** In order, ten at most. */
  voices?: VoiceNote[];
  details?: string;
  priority: Instruction['priority'];
  dueAt: Date | null;
}

export interface MeetingDraft {
  title: string;
  agenda: string;
  location: string;
  start: Date;
  minutes: number;
  invitees: Person[];
  organIds: string[];
  guests: MeetingGuest[];
  urgent?: boolean;
  speechWanted?: boolean;
}

export interface SpeechDraft {
  data: Uint8Array;
  /** The file's name. */
  name: string;
  urgent: boolean;
}

export interface DecisionDraft {
  text: string;
  person: Person | null;
  dueAt: Date | null;
  /** Also sent to [person], to be followed like any other. */
  asInstruction: boolean;
}

export interface RequestDraft {
  kind: AudienceRequest['kind'];
  host: OfficeId;
  subject: string;
  urgent: boolean;
  minutes: number;
  preferred: Date[];
  organIds: string[];
  attendeeIds: string[];
}

export type PersonDraft = Pick<
  Person,
  | 'fullName'
  | 'titleFr'
  | 'titleAr'
  | 'categoryId'
  | 'directorateId'
  | 'postId'
  | 'photoUrl'
  | 'office'
  | 'extension'
  | 'active'
  | 'attachedTo'
>;
export type OrganDraft = Required<Pick<Organ, 'nameFr' | 'nameAr' | 'contacts' | 'active'>> &
  Pick<Organ, 'shortName' | 'headName' | 'headTitle' | 'phone'>;

export type CallDraft = Pick<VoiceCall, 'fromLine' | 'fromName' | 'toLine' | 'toName' | 'offer'>;

export type CategoryDraft = Omit<VisitorCategory, 'id' | 'version'>;

/**
 * Everything the screens need. Reads are live lists; writes are commands
 * (« admit », « sign »), as on the ministry's server, which alone decides who
 * may run them. Two implementations, and the screens do not know which:
 * clientApi.ts over Firestore (or over memory for demos), and server/ over
 * the ministry's own server.
 */
export interface Api {
  settings(): Watch<AppSettings>;
  people(): Watch<Person[]>;
  staffCategories(): Watch<StaffCategory[]>;
  directorates(): Watch<Directorate[]>;
  visitorCategories(): Watch<VisitorCategory[]>;
  presence(): Watch<Record<string, Presence>>;
  appointments(host: OfficeId, from: Date, to: Date): Watch<Appointment[]>;
  /** [days] calendar days from [from]. */
  visits(host: OfficeId, from: Date, days?: number): Watch<Visit[]>;
  notices(audience: Role): Watch<Notice[]>;
  audiences(host: OfficeId): Watch<AudienceRequest[]>;
  folders(host: OfficeId): Watch<SignFolder[]>;
  instructions(host: OfficeId): Watch<Instruction[]>;
  meetings(host: OfficeId): Watch<Meeting[]>;
  organs(): Watch<Organ[]>;
  /** Everyone's summons from that day on; an office shows its own. */
  summons(from: Date, days?: number): Watch<Summon[]>;

  /** The largest PDF or recording accepted. */
  readonly maxFileBytes: number;
  /** A stored PDF or recording, by the address its record gives. */
  readFile(address: string): Promise<Blob>;
  /** Every version, newest first. */
  speeches(host: OfficeId): Watch<Speech[]>;
  sendSpeech(event: SharedEvent, draft: SpeechDraft): Promise<void>;
  removeSpeech(s: Speech): Promise<void>;
  /** An office's calendar for staff outside it: what [grants] does not open is only « busy ». */
  sharedCalendar(host: OfficeId, from: Date, days: number, grants: readonly Grant[]): Watch<SharedEvent[]>;
  /** What the super-admin entrusted to one person, then to everyone. */
  myGrants(personId: string): Watch<Grant[]>;
  allGrants(): Watch<Record<string, Grant[]>>;
  saveGrants(p: Person, grants: readonly Grant[]): Promise<void>;
  /** The sound of each kind of alert: it follows the account on every device. */
  sounds(uid: string): Watch<Sounds>;
  saveSounds(uid: string, sounds: Sounds): Promise<void>;
  /** What this account swiped out of its own lists. */
  cleared(uid: string): Watch<Cleared>;
  /** Added to what is already cleared. */
  clear(uid: string, items: Cleared): Promise<void>;

  /** What is addressed to one person of the ministry, or comes from them. */
  myAudiences(uid: string): Watch<AudienceRequest[]>;
  myInstructions(personId: string): Watch<Instruction[]>;
  myMeetings(personId: string): Watch<Meeting[]>;
  myFolders(directorateId: string): Watch<SignFolder[]>;
  myPhoto(personId: string): Watch<PhotoRequest | null>;

  /** Whoever keeps the directory: hidden people too, and new portraits. */
  allPeople(): Watch<Person[]>;
  photoRequests(): Watch<PhotoRequest[]>;

  /** Super-admin only, the four lists below. */
  accounts(): Watch<Account[]>;
  devices(): Watch<Device[]>;
  /** The last 500 actions, newest first. */
  audit(): Watch<AuditEntry[]>;
  /** null: this installation reports no backup. */
  lastBackup(): Watch<Date | null>;

  /** The shortest password accepted. */
  readonly minPassword: number;
  createAccount(draft: AccountDraft): Promise<Account>;
  setRole(a: Account, role: Role): Promise<void>;
  revokeAccount(a: Account): Promise<void>;
  /** The ministry's server only: another code for the person's next tablet. */
  newEnrolmentCode?(a: Account): Promise<Account>;
  /** The ministry's server only: a new password, or a new PIN for a tablet. */
  resetSecret?(a: Account, secret: string): Promise<void>;
  /** Only the given settings change. */
  saveSettings(s: Partial<AppSettings>): Promise<void>;
  saveVisitorCategory(draft: CategoryDraft, id?: string): Promise<void>;
  deleteVisitorCategory(id: string): Promise<void>;

  setAvailable(host: OfficeId, available: boolean): Promise<void>;

  registerVisit(host: OfficeId, draft: VisitDraft): Promise<void>;
  admit(v: Visit): Promise<void>;
  finish(v: Visit): Promise<void>;
  leave(v: Visit): Promise<void>;
  /** Puts [v] at [index] of the waiting list [waiting]. */
  moveVisit(waiting: Visit[], v: Visit, index: number): Promise<void>;

  createAppointments(draft: AppointmentDraft, starts: Date[]): Promise<void>;
  /** With [wholeSeries], the later ones take the same details; each keeps its time. */
  editAppointment(a: Appointment, draft: AppointmentDraft, wholeSeries?: boolean): Promise<void>;
  reschedule(a: Appointment, start: Date, minutes?: number): Promise<void>;
  completeAppointment(a: Appointment): Promise<void>;
  cancelAppointment(a: Appointment, wholeSeries?: boolean): Promise<void>;

  /** An audience becomes an appointment, a meeting request a meeting. */
  acceptAudience(r: AudienceRequest, start: Date, note: string): Promise<void>;
  proposeAudience(r: AudienceRequest, start: Date, note: string): Promise<void>;
  declineAudience(r: AudienceRequest, note: string): Promise<void>;

  logFolder(host: OfficeId, draft: FolderDraft, existing?: SignFolder): Promise<void>;
  signFolder(f: SignFolder): Promise<void>;
  visaFolder(f: SignFolder): Promise<void>;
  returnFolder(f: SignFolder, remark: string): Promise<void>;
  wantFolder(f: SignFolder): Promise<void>;
  folderBrought(f: SignFolder): Promise<void>;
  reopenFolder(f: SignFolder): Promise<void>;
  handBackFolder(f: SignFolder): Promise<void>;

  summon(host: OfficeId, p: Person, urgency: SummonUrgency, note: string): Promise<void>;
  /** « Faire venir »: at once, no form. null: the office's own desk, named [deskName]. */
  callIn(host: OfficeId, p: Person | null, deskName: string): Promise<void>;
  answerSummon(s: Summon, status: 'coming' | 'delayed' | 'unavailable', etaMinutes?: number): Promise<void>;
  summonArrived(s: Summon): Promise<void>;
  withdrawSummon(s: Summon): Promise<void>;

  /** Returns the ids, in the order of [InstructionDraft.to]. */
  sendInstruction(host: OfficeId, draft: InstructionDraft): Promise<string[]>;
  reportInstruction(i: Instruction, status: 'acknowledged' | 'inProgress' | 'blocked' | 'done', note: string): Promise<void>;
  validateInstruction(i: Instruction): Promise<void>;
  sendBackInstruction(i: Instruction, note: string): Promise<void>;
  withdrawInstruction(i: Instruction): Promise<void>;

  saveMeeting(host: OfficeId, draft: MeetingDraft, existing?: Meeting): Promise<void>;
  cancelMeeting(m: Meeting): Promise<void>;
  answerMeeting(m: Meeting, response: MeetingResponse, delegate?: string): Promise<void>;
  addDecision(m: Meeting, draft: DecisionDraft): Promise<void>;
  removeDecision(m: Meeting, id: string): Promise<void>;
  closeMeeting(m: Meeting): Promise<void>;

  setPresence(p: Presence): Promise<void>;
  submitPhoto(me: Person, photo: string): Promise<void>;
  withdrawPhoto(personId: string): Promise<void>;
  approvePhoto(r: PhotoRequest): Promise<void>;
  rejectPhoto(r: PhotoRequest): Promise<void>;
  requestAudience(me: Person, draft: RequestDraft): Promise<void>;
  /** The time the office proposed suits: it becomes an appointment. */
  confirmAudience(r: AudienceRequest): Promise<void>;
  askAnotherTime(r: AudienceRequest, start: Date, note: string): Promise<void>;
  cancelAudience(r: AudienceRequest): Promise<void>;

  savePerson(draft: PersonDraft, existing?: Person): Promise<void>;
  /** Saves the given ones; a new one has an empty id. */
  saveStaffCategories(all: StaffCategory[]): Promise<void>;
  deleteStaffCategory(id: string): Promise<void>;
  saveOrgan(draft: OrganDraft, id?: string): Promise<void>;
  delegate(host: OfficeId, title: string, link: string, note: string): Promise<void>;
  markNoticeRead(n: Notice): Promise<void>;

  /** Every call since [from], newest first. */
  calls(from: Date): Watch<VoiceCall[]>;
  startCall(draft: CallDraft): Promise<VoiceCall>;
  /** False: another device took it, or the caller hung up. */
  answerCall(id: string, answer: RTCSessionDescriptionInit): Promise<boolean>;
  /** Does nothing if the call is over already. */
  closeCall(id: string, status: CallStatus): Promise<void>;
  callCandidates(id: string, side: CallSide): Watch<(RTCIceCandidateInit & { id: string })[]>;
  sendCandidate(id: string, side: CallSide, c: RTCIceCandidateInit): Promise<void>;
}

/** Opens the data for whoever is signed in, asked at each command. */
export type OpenApi = (me: () => AppUser | null) => Api;
