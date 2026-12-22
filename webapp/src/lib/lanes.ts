/** Side by side when they overlap: the column of each item, and how many. */
export function lanes<T extends { start: Date; end: Date }>(
  items: T[],
): { item: T; lane: number; of: number }[] {
  const sorted = [...items].sort(
    (a, b) => a.start.getTime() - b.start.getTime() || b.end.getTime() - a.end.getTime(),
  );
  const out: { item: T; lane: number; of: number }[] = [];
  let cluster: typeof out = [];
  let ends: Date[] = [];
  let clusterEnd = 0;
  const close = () => {
    for (const x of cluster) x.of = ends.length;
    out.push(...cluster);
    cluster = [];
    ends = [];
  };
  for (const item of sorted) {
    if (cluster.length && item.start.getTime() >= clusterEnd) close();
    let lane = ends.findIndex((e) => e <= item.start);
    if (lane < 0) lane = ends.push(item.end) - 1;
    else ends[lane] = item.end;
    clusterEnd = Math.max(cluster.length ? clusterEnd : 0, item.end.getTime());
    cluster.push({ item, lane, of: 1 });
  }
  close();
  return out;
}
