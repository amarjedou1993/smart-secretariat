import type { Doc, Query, Store } from './store';

const scalar = (v: unknown) => (v instanceof Date ? v.getTime() : v) as number;

function run(rows: Iterable<Doc>, q: Query): Doc[] {
  let out = [...rows].filter((r) =>
    (q.where ?? []).every(([field, op, value]) => {
      if (op === 'array-contains') return (r[field] as unknown[] | undefined)?.includes(value) ?? false;
      const a = scalar(r[field]);
      const b = scalar(value);
      return op === '==' ? a === b : op === '>=' ? a >= b : a < b;
    }),
  );
  if (q.orderBy) {
    const [field, dir] = q.orderBy;
    const sign = dir === 'asc' ? 1 : -1;
    out.sort((a, b) => sign * (scalar(a[field]) - scalar(b[field])));
  }
  if (q.limit) out = out.slice(0, q.limit);
  return out;
}

const isMap = (x: unknown): x is Record<string, unknown> =>
  !!x && typeof x === 'object' && Object.getPrototypeOf(x) === Object.prototype;
/** As Firestore merges: maps inside maps too. */
const merged = (a: Record<string, unknown>, b: Record<string, unknown>): Record<string, unknown> => ({
  ...a,
  ...Object.fromEntries(
    Object.entries(b).map(([k, v]) => {
      const old = a[k];
      return [k, isMap(v) && isMap(old) ? merged(old, v) : v];
    }),
  ),
});

/** Fictional data kept in the page: demos without a network, and tests. */
export class MemoryStore implements Store {
  private readonly data = new Map<string, Map<string, Doc>>();
  private readonly listeners = new Map<string, Set<() => void>>();
  private next = 1;

  constructor(seed: Record<string, Doc[]> = {}) {
    for (const [name, docs] of Object.entries(seed)) {
      this.data.set(name, new Map(docs.map((d) => [d.id, d])));
    }
  }

  private docs(collection: string) {
    let m = this.data.get(collection);
    if (!m) this.data.set(collection, (m = new Map()));
    return m;
  }

  private listen(collection: string, fn: () => void) {
    let set = this.listeners.get(collection);
    if (!set) this.listeners.set(collection, (set = new Set()));
    set.add(fn);
    // Like a server: never answer inside the call itself.
    let live = true;
    queueMicrotask(() => live && fn());
    return () => {
      live = false;
      set.delete(fn);
    };
  }

  newId(collection: string) {
    return `${collection}-${Date.now().toString(36)}-${this.next++}`;
  }

  watch(q: Query, next: (rows: Doc[]) => void) {
    return this.listen(q.collection, () => next(run(this.docs(q.collection).values(), q)));
  }

  async read(q: Query) {
    return run(this.docs(q.collection).values(), q);
  }

  watchDoc(collection: string, id: string, next: (row: Doc | null) => void) {
    return this.listen(collection, () => next(this.docs(collection).get(id) ?? null));
  }

  async change(collection: string, id: string, change: (row: Doc) => Record<string, unknown> | null) {
    const row = this.docs(collection).get(id);
    if (!row) throw new Error('not-found');
    const data = change(row);
    if (data) await this.commit([{ kind: 'patch', collection, id, data }]);
  }

  async commit(writes: Parameters<Store['commit']>[0]) {
    const touched = new Set<string>();
    for (const w of writes) {
      const docs = this.docs(w.collection);
      touched.add(w.collection);
      if (w.kind === 'delete') {
        docs.delete(w.id);
        continue;
      }
      const base = w.kind === 'set' ? undefined : docs.get(w.id);
      if (w.kind === 'patch' && !base) throw new Error('not-found');
      docs.set(w.id, { ...(w.kind === 'merge' ? merged(base ?? {}, w.data) : { ...base, ...w.data }), id: w.id });
    }
    for (const c of touched) for (const fn of this.listeners.get(c) ?? []) fn();
  }

  /** Tests: every record of a collection. */
  all(collection: string): Doc[] {
    return [...this.docs(collection).values()];
  }
}
