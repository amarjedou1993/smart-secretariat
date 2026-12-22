import {
  type AppUser,
  type Appointment,
  type Grant,
  type Meeting,
  type OfficeId,
  type SharedEvent,
  type Speech,
  type Summon,
} from './models';
import { isDesk, officeOf } from './roles';

export const isVisit = (a: Pick<Appointment, 'kind'>) => !a.kind || a.kind === 'visit';

/** The event a speech belongs to. */
export const eventOf = (s: Pick<Speech, 'appointmentId' | 'meetingId'>) => s.appointmentId ?? s.meetingId ?? '';

/** Is this person called: by name, or because they sit at the desk? */
export const isSummonFor = (s: Summon, u: AppUser) =>
  s.toDesk ? isDesk(u.role) && officeOf(u.role) === s.hostId : !!s.toPersonId && s.toPersonId === u.personId;

export const sharedAppointment = (a: Appointment, editable = false): SharedEvent => ({
  id: a.id,
  hostId: a.hostId,
  start: a.start,
  minutes: a.minutes,
  kind: a.kind ?? 'visit',
  title: a.visitorName,
  location: a.location,
  urgent: !!a.urgent,
  notes: a.notes,
  speechWanted: !!a.speechWanted,
  editable,
  version: a.version,
});
export const sharedMeeting = (m: Meeting): SharedEvent => ({
  id: m.id,
  hostId: m.hostId,
  start: m.start,
  minutes: m.minutes,
  meeting: true,
  title: m.title,
  location: m.location,
  urgent: !!m.urgent,
  speechWanted: !!m.speechWanted,
});

/**
 * What the ministry's server answers at /api/calendar, for the demo store:
 * whom the head receives is not the business of the people entrusted with
 * protocol or speeches, who only see that time as taken.
 */
export function sharedCalendar(
  host: OfficeId,
  appointments: Appointment[],
  meetings: Meeting[],
  speeches: Speech[],
  { grants, from, to, uid }: { grants: readonly Grant[]; from: Date; to: Date; uid?: string },
): SharedEvent[] {
  const writer = grants.includes(`speeches:${host}`);
  const protocol = grants.includes(`protocol:${host}`);
  const withSpeech = new Set(speeches.map(eventOf));
  const ofWriter = (e: SharedEvent) => writer && (!!e.speechWanted || withSpeech.has(e.id));
  /** Only the time. */
  const busy = ({ id, hostId, start, minutes }: SharedEvent): SharedEvent => ({ id, hostId, start, minutes });
  return [
    ...appointments
      .filter((a) => a.hostId === host && a.status !== 'cancelled')
      .map((a) => {
        const e = sharedAppointment(
          a,
          protocol && a.status === 'scheduled' && !isVisit(a) && !!a.createdBy && a.createdBy === uid,
        );
        return !isVisit(a) || ofWriter(e) ? e : busy(e);
      }),
    ...meetings
      .filter((m) => m.hostId === host && !m.cancelled && m.start >= from && m.start < to)
      .map((m) => {
        const e = sharedMeeting(m);
        return ofWriter(e) ? e : busy(e);
      }),
  ].sort((a, b) => a.start.getTime() - b.start.getTime());
}
