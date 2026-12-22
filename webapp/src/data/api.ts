import type {
  Account,
  AccountKind,
  Appointment,
  AppSettings,
  AppUser,
  AudienceRequest,
  AuditEntry,
  Device,
  Directorate,
  Instruction,
  Meeting,
  Notice,
  OfficeId,
  Organ,
  Person,
  Presence,
  Role,
  SignFolder,
  StaffCategory,
  Visit,
  VisitorCategory,
  FolderPriority,
} from './models';

export type Unsubscribe = () => void;
export type Watch<T> = (
  next: (value: T) => void,
  fail: (error: unknown) => void,
) => Unsubscribe;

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
  /** A new sign-in, without leaving one's own session. Returns its uid. */
  createIdentity(email: string, password: string): Promise<string>;
}

export interface VisitDraft {
  visitorName: string;
  categoryId: string;
  organisation?: string;
  purpose?: string;
  appointmentId?: string;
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
>;

export interface FolderDraft {
  subject: string;
  from: Directorate;
  priority: FolderPriority;
  dueAt: Date | null;
  note: string;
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
export type CategoryDraft = Omit<VisitorCategory, 'id' | 'version'>;

/**
 * Everything the screens need. Reads are live lists; writes are commands
 * (« admit », « sign »), as on the ministry's server, which alone decides who
 * may run them. Today's implementation is clientApi.ts over Firestore (or
 * over memory for demos); the server's will be a second one, and no screen
 * changes.
 */
export interface Api {
  settings(): Watch<AppSettings>;
  people(): Watch<Person[]>;
  staffCategories(): Watch<StaffCategory[]>;
  directorates(): Watch<Directorate[]>;
  visitorCategories(): Watch<VisitorCategory[]>;
  presence(): Watch<Record<string, Presence>>;
  appointments(host: OfficeId, from: Date, to: Date): Watch<Appointment[]>;
  visits(host: OfficeId, day: Date): Watch<Visit[]>;
  notices(audience: Role): Watch<Notice[]>;
  audiences(host: OfficeId): Watch<AudienceRequest[]>;
  folders(host: OfficeId): Watch<SignFolder[]>;
  instructions(host: OfficeId): Watch<Instruction[]>;
  meetings(host: OfficeId): Watch<Meeting[]>;
  organs(): Watch<Organ[]>;

  /** Super-admin only, the four lists below. */
  accounts(): Watch<Account[]>;
  devices(): Watch<Device[]>;
  /** The last 500 actions, newest first. */
  audit(): Watch<AuditEntry[]>;
  /** null: this installation reports no backup. */
  lastBackup(): Watch<Date | null>;

  createAccount(draft: AccountDraft): Promise<Account>;
  setRole(a: Account, role: Role): Promise<void>;
  revokeAccount(a: Account): Promise<void>;
  /** Only the given settings change. */
  saveSettings(s: Partial<AppSettings>): Promise<void>;
  saveVisitorCategory(draft: CategoryDraft, id?: string): Promise<void>;

  setAvailable(host: OfficeId, available: boolean): Promise<void>;

  registerVisit(host: OfficeId, draft: VisitDraft): Promise<void>;
  admit(v: Visit): Promise<void>;
  finish(v: Visit): Promise<void>;
  leave(v: Visit): Promise<void>;
  /** Puts [v] at [index] of the waiting list [waiting]. */
  moveVisit(waiting: Visit[], v: Visit, index: number): Promise<void>;

  createAppointments(draft: AppointmentDraft, starts: Date[]): Promise<void>;
  editAppointment(a: Appointment, draft: AppointmentDraft): Promise<void>;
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

  validateInstruction(i: Instruction): Promise<void>;
  delegate(host: OfficeId, title: string, link: string, note: string): Promise<void>;
  markNoticeRead(n: Notice): Promise<void>;
}
