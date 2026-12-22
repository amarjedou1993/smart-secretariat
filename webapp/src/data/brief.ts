import { sameDay } from '../lib/time';
import {
  type Appointment,
  type AudienceRequest,
  compareFolders,
  endOf,
  type Instruction,
  isInstructionLate,
  isInstructionOpen,
  type Meeting,
  type MeetingDecision,
  type SignFolder,
  type VisitorCategory,
} from './models';

export type ProgrammeItem =
  | { kind: 'appointment'; id: string; start: Date; end: Date; item: Appointment; vip: boolean }
  | { kind: 'meeting'; id: string; start: Date; end: Date; item: Meeting; vip: false };

/** What the head of the office should know at the start of the day. */
export interface Brief {
  programme: ProgrammeItem[];
  appointments: number;
  vip: number;
  meetings: number;
  /** Requests waiting for an answer, urgent first. */
  requests: AudienceRequest[];
  toValidate: Instruction[];
  /** Taken in a meeting for someone, and not sent to them yet. */
  decisions: { meeting: Meeting; decision: MeetingDecision }[];
  late: Instruction[];
  dueToday: Instruction[];
  folders: SignFolder[];
  toDecide: number;
  calm: boolean;
}

const time = (d?: Date | null) => d?.getTime() ?? 0;

export function buildBrief(d: {
  now: Date;
  agenda: Appointment[];
  categories: Map<string, VisitorCategory>;
  meetings: Meeting[];
  audiences: AudienceRequest[];
  instructions: Instruction[];
  folders: SignFolder[];
}): Brief {
  const { now } = d;
  const appointments = d.agenda.filter((a) => a.status !== 'cancelled' && sameDay(a.start, now));
  const meetings = d.meetings.filter((m) => !m.cancelled && sameDay(m.start, now));
  const programme: ProgrammeItem[] = [
    ...appointments.map((item) => ({
      kind: 'appointment' as const,
      id: item.id,
      start: item.start,
      end: endOf(item),
      item,
      vip: d.categories.get(item.categoryId)?.alert === 'special',
    })),
    ...meetings.map((item) => ({
      kind: 'meeting' as const,
      id: item.id,
      start: item.start,
      end: endOf(item),
      item,
      vip: false as const,
    })),
  ].sort((a, b) => time(a.start) - time(b.start));
  const requests = d.audiences
    .filter((r) => r.status === 'pending')
    .sort((a, b) => +b.urgent - +a.urgent || time(a.createdAt) - time(b.createdAt));
  const byDue = (a: Instruction, b: Instruction) => time(a.dueAt) - time(b.dueAt);
  const late = d.instructions.filter((i) => isInstructionLate(i, now)).sort(byDue);
  const dueToday = d.instructions
    .filter((i) => isInstructionOpen(i) && i.dueAt && i.dueAt >= now && sameDay(i.dueAt, now))
    .sort(byDue);
  const toValidate = d.instructions.filter((i) => i.status === 'done');
  const decisions = d.meetings
    .filter((m) => !m.cancelled)
    .flatMap((meeting) =>
      (meeting.decisions ?? [])
        .filter((x) => !x.instructionId && x.personId)
        .map((decision) => ({ meeting, decision })),
    );
  const folders = d.folders.filter((f) => f.status === 'waiting').sort(compareFolders);
  const toDecide = requests.length + toValidate.length + decisions.length;
  return {
    programme,
    appointments: appointments.length,
    vip: programme.filter((p) => p.vip).length,
    meetings: meetings.length,
    requests,
    toValidate,
    decisions,
    late,
    dueToday,
    folders,
    toDecide,
    calm: !toDecide && !late.length && !folders.length,
  };
}
