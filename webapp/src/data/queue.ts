import type { Visit, VisitorCategory } from './models';

/** Gap between two neighbours in the queue when there is no neighbour. */
const step = 1000;

/** Rank that puts a visit between two others (either may be missing). */
export function rankBetween(before?: number, after?: number): number {
  if (before === undefined && after === undefined) return step;
  if (before === undefined) return after! - step;
  if (after === undefined) return before + step;
  return (before + after) / 2;
}

/**
 * A new visitor goes after everyone of the same or higher priority and
 * before lower ones, so a diplomat passes ahead of citizens.
 */
export function rankForNewVisit(
  waiting: Visit[],
  priority: number,
  categories: Map<string, VisitorCategory>,
): number {
  const sorted = [...waiting].sort((a, b) => a.rank - b.rank);
  let index = 0;
  sorted.forEach((v, i) => {
    if ((categories.get(v.categoryId)?.priority ?? 0) >= priority) index = i + 1;
  });
  return rankBetween(sorted[index - 1]?.rank, sorted[index]?.rank);
}

/** The visitor's number for the day, by order of arrival in the office. */
export function ticketOf(v: Visit, day: Visit[]): number {
  if (v.ticket) return v.ticket;
  return (
    1 +
    day.filter(
      (o) =>
        o.arrivedAt < v.arrivedAt ||
        (o.arrivedAt.getTime() === v.arrivedAt.getTime() && o.id < v.id),
    ).length
  );
}
