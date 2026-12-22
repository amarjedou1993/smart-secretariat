import { addDays, mondayOf, startOfDay } from '../lib/time';
import {
  type Appointment,
  type AudienceRequest,
  type Directorate,
  type Instruction,
  isInstructionLate,
  type Meeting,
  type OfficeId,
  type Person,
  type SignFolder,
  type Summon,
  type Visit,
  type VisitorCategory,
} from './models';

/** Minutes, seconds left as decimals; null when there is nothing to average. */
export type Average = number | null;

/** The office's records, from which the figures are counted. */
export interface Records {
  now: Date;
  visits: Visit[];
  summons: Summon[];
  instructions: Instruction[];
  audiences: AudienceRequest[];
  folders: SignFolder[];
  meetings: Meeting[];
}

const between = (d: Date | null | undefined, from: Date, to: Date) => !!d && d >= from && d < to;
const minutesFrom = (a: Date, b: Date) => (b.getTime() - a.getTime()) / 60_000;
const average = (all: number[]): Average =>
  all.length ? all.reduce((s, n) => s + n, 0) / all.length : null;
const percent = (part: number, all: number) => (all ? Math.round((part * 100) / all) : null);

const isFinished = (i: Instruction) => i.status === 'done' || i.status === 'validated';
const finishedAt = (i: Instruction) => i.updatedAt ?? i.createdAt;
const isOnTime = (i: Instruction) => !i.dueAt || finishedAt(i) <= i.dueAt;

/**
 * Seen from the SG's office, a folder sent on to the Minister was handled by
 * the SG the moment he approved it.
 */
export const asHandledBy = (folders: SignFolder[], office: OfficeId): SignFolder[] =>
  folders.map((f) => (f.hostId === office ? f : { ...f, status: 'signed', decidedAt: f.visaAt }));

export interface DirectorateLine {
  directorate: Directorate;
  given: number;
  onTimeRate: number | null;
  lateNow: number;
  folders: number;
  averageDelay: Average;
}
export interface Figures {
  given: number;
  done: number;
  onTime: number | null;
  lateNow: number;
  visitors: number;
  wait: Average;
  longWaits: number;
  summons: number;
  summonAnswer: Average;
  requests: number;
  answered: number;
  requestsRate: number | null;
  requestAnswer: Average;
  foldersReceived: number;
  foldersDecided: number;
  signTime: Average;
  decisions: number;
  decisionsDone: number;
  decisionsRate: number | null;
  /** Monday to Friday, oldest first. */
  days: { day: Date; visitors: number; wait: Average }[];
  directorates: DirectorateLine[];
}

/** The figures of [from, to). */
export function figuresOf(
  r: Records,
  from: Date,
  to: Date,
  people: Person[] = [],
  directorates: Directorate[] = [],
): Figures {
  const inside = (d?: Date | null) => between(d, from, to);
  const received = r.visits.filter((v) => inside(v.arrivedAt) && v.admittedAt);
  const waitOf = (v: Visit) => minutesFrom(v.arrivedAt, v.admittedAt!);
  const waits = received.map(waitOf);
  const summons = r.summons.filter((s) => inside(s.createdAt));
  const given = r.instructions.filter((i) => inside(i.createdAt));
  const finished = r.instructions.filter((i) => isFinished(i) && inside(finishedAt(i)));
  const late = r.instructions.filter((i) => isInstructionLate(i, r.now));
  const requests = r.audiences.filter((a) => inside(a.createdAt) && a.status !== 'cancelled');
  const answered = requests.filter((a) => a.status !== 'pending');
  const receivedFolders = r.folders.filter((f) => inside(f.receivedAt));
  const decided = r.folders.filter((f) => inside(f.decidedAt));
  const decisions = r.meetings
    .filter((m) => !m.cancelled && inside(m.start))
    .flatMap((m) => m.decisions ?? []);
  const doneIds = new Set(r.instructions.filter(isFinished).map((i) => i.id));
  const decisionsDone = decisions.filter((d) => d.instructionId && doneIds.has(d.instructionId)).length;

  const days: Figures['days'] = [];
  for (let day = startOfDay(from); day < to; day = addDays(day, 1)) {
    if (day.getDay() === 0 || day.getDay() === 6) continue;
    const next = addDays(day, 1);
    const those = received.filter((v) => between(v.arrivedAt, day, next));
    days.push({ day, visitors: those.length, wait: average(those.map(waitOf)) });
  }

  const directorateOf = new Map(people.map((p) => [p.id, p.directorateId]));
  const lines = directorates
    .map((d): DirectorateLine & { done: number } => {
      const mine = (i: Instruction) => directorateOf.get(i.toPersonId) === d.id;
      const done = finished.filter(mine);
      return {
        directorate: d,
        given: given.filter(mine).length,
        done: done.length,
        onTimeRate: percent(done.filter(isOnTime).length, done.length),
        lateNow: late.filter(mine).length,
        folders: receivedFolders.filter((f) => f.fromDirectorateId === d.id).length,
        averageDelay: average(done.filter((i) => !isOnTime(i)).map((i) => minutesFrom(i.dueAt!, finishedAt(i)))),
      };
    })
    .filter((l) => l.given + l.done + l.lateNow + l.folders > 0)
    .sort((a, b) => b.given + b.folders - (a.given + a.folders));

  return {
    given: given.length,
    done: finished.length,
    onTime: percent(finished.filter(isOnTime).length, finished.length),
    lateNow: late.length,
    visitors: received.length,
    wait: average(waits),
    longWaits: waits.filter((w) => w >= 30).length,
    summons: summons.length,
    summonAnswer: average(
      summons.filter((s) => s.respondedAt).map((s) => minutesFrom(s.createdAt, s.respondedAt!)),
    ),
    requests: requests.length,
    answered: answered.length,
    requestsRate: percent(answered.length, requests.length),
    requestAnswer: average(
      answered.filter((a) => a.decidedAt).map((a) => minutesFrom(a.createdAt, a.decidedAt!)),
    ),
    foldersReceived: receivedFolders.length,
    foldersDecided: decided.length,
    signTime: average(decided.map((f) => minutesFrom(f.receivedAt, f.decidedAt!))),
    decisions: decisions.length,
    decisionsDone,
    decisionsRate: percent(decisionsDone, decisions.length),
    days,
    directorates: lines,
  };
}

export interface Week extends Figures {
  from: Date;
  to: Date;
  held: number;
  vip: number;
  foldersSigned: number;
  meetings: Meeting[];
  late: Instruction[];
  /** Waiting for more than three days. */
  oldFolders: SignFolder[];
  upcoming: Appointment[];
}

/** The cabinet's week, from Monday to now, and the seven days ahead. */
export function weekOf(r: Records, agenda: Appointment[], categories: Map<string, VisitorCategory>): Week {
  const from = mondayOf(r.now);
  const to = new Date(r.now.getTime() + 1);
  const active = agenda
    .filter((a) => a.status !== 'cancelled')
    .sort((a, b) => a.start.getTime() - b.start.getTime());
  const held = active.filter((a) => between(a.start, from, to));
  const tomorrow = addDays(startOfDay(r.now), 1);
  return {
    ...figuresOf(r, from, to),
    from,
    to: r.now,
    held: held.length,
    vip: held.filter((a) => categories.get(a.categoryId)?.alert === 'special').length,
    foldersSigned: r.folders.filter((f) => between(f.decidedAt, from, to) && f.status !== 'returned').length,
    meetings: r.meetings
      .filter((m) => !m.cancelled && between(m.start, from, to))
      .sort((a, b) => a.start.getTime() - b.start.getTime()),
    late: r.instructions
      .filter((i) => isInstructionLate(i, r.now))
      .sort((a, b) => a.dueAt!.getTime() - b.dueAt!.getTime()),
    oldFolders: r.folders
      .filter((f) => f.status === 'waiting' && minutesFrom(f.receivedAt, r.now) >= 3 * 1440)
      .sort((a, b) => a.receivedAt.getTime() - b.receivedAt.getTime()),
    upcoming: active.filter((a) => between(a.start, tomorrow, addDays(tomorrow, 7))),
  };
}
