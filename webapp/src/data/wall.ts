import { type Appointment, endOf, type OfficeId, type Visit } from './models';
import { ticketOf } from './queue';

/** How long an admitted visitor's number stays « en cours » in the hall. */
export const wallCallFor = 4 * 60_000;

export interface WallCall {
  id: string;
  ticket: number;
  office: OfficeId;
  at: Date;
}
export interface OfficeDay {
  office: OfficeId;
  visits: Visit[];
  agenda: Appointment[];
}

/**
 * What the hall's screen shows. Waiting visitors are numbers, never names:
 * anyone may be reading. Only events the office chose to announce have a
 * title.
 */
export function wallBoard(now: Date, days: OfficeDay[]) {
  const calls = days
    .flatMap(({ office, visits }) =>
      visits
        .filter((v) => v.status === 'withHost' && v.admittedAt && now.getTime() - v.admittedAt.getTime() < wallCallFor)
        .map((v): WallCall => ({ id: v.id, ticket: ticketOf(v, visits), office, at: v.admittedAt! })),
    )
    .sort((a, b) => b.at.getTime() - a.at.getTime());
  return {
    call: calls.at(0) ?? null,
    next: days.map(({ office, visits }) => ({
      office,
      tickets: visits
        .filter((v) => v.status === 'waiting')
        .sort((a, b) => a.rank - b.rank)
        .slice(0, 4)
        .map((v) => ticketOf(v, visits)),
    })),
    programme: days
      .flatMap((d) => d.agenda)
      .filter((a) => a.onWall && a.status === 'scheduled' && endOf(a) > now)
      .sort((a, b) => a.start.getTime() - b.start.getTime())
      .slice(0, 4),
  };
}
