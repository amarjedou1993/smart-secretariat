import type { Unsubscribe } from './api';

/** One condition: always on a single field, so no composite index is needed. */
export type Where = [field: string, op: '==' | '>=' | '<', value: unknown];

export interface Query {
  collection: string;
  where?: Where[];
  orderBy?: [field: string, dir: 'asc' | 'desc'];
  limit?: number;
}

export type Doc = { id: string } & Record<string, unknown>;

export type Write =
  | { kind: 'set'; collection: string; id: string; data: Record<string, unknown> }
  /** Like set, but fields left out keep their value. */
  | { kind: 'merge'; collection: string; id: string; data: Record<string, unknown> }
  | { kind: 'delete'; collection: string; id: string }
  | { kind: 'patch'; collection: string; id: string; data: Record<string, unknown> };

/** A small document store: Firestore for the shared demo, memory offline. */
export interface Store {
  newId(collection: string): string;
  watch(q: Query, next: (rows: Doc[]) => void, fail: (e: unknown) => void): Unsubscribe;
  /** Once, from the server (never a half-filled local cache). */
  read(q: Query): Promise<Doc[]>;
  watchDoc(
    collection: string,
    id: string,
    next: (row: Doc | null) => void,
    fail: (e: unknown) => void,
  ): Unsubscribe;
  /** All or nothing. */
  commit(writes: Write[]): Promise<void>;
}
