import { useCallback, useSyncExternalStore } from 'react';
import type { Unsubscribe, Watch } from '../data/api';

/** A live value: loading until the first answer, then always the latest. */
export interface Live<T> {
  data: T | undefined;
  error: unknown;
}

interface Entry {
  state: Live<unknown>;
  listeners: Set<() => void>;
  close?: Unsubscribe;
  linger?: ReturnType<typeof setTimeout>;
}

const none: Live<never> = { data: undefined, error: null };
/** Two screens asking for the same list share one connection. */
const entries = new Map<string, Entry>();
/** Kept a moment after the last screen leaves, so going back is instant. */
const lingerMs = 20_000;

function open(key: string, watch: Watch<unknown>): Entry {
  let e = entries.get(key);
  if (!e) {
    e = { state: none, listeners: new Set() };
    entries.set(key, e);
  }
  if (!e.close) {
    const entry = e;
    const set = (state: Live<unknown>) => {
      entry.state = state;
      entry.listeners.forEach((fn) => fn());
    };
    entry.close = watch(
      (data) => set({ data, error: null }),
      // Keep showing what we had; the screen adds a warning.
      (error) => set({ data: entry.state.data, error }),
    );
  }
  return e;
}

/** Subscribes to [watch] under [key]; a null key subscribes to nothing. */
export function useLive<T>(key: string | null, watch: () => Watch<T>): Live<T> {
  const subscribe = useCallback(
    (fn: () => void) => {
      if (key === null) return () => {};
      const e = open(key, watch() as Watch<unknown>);
      clearTimeout(e.linger);
      e.listeners.add(fn);
      return () => {
        e.listeners.delete(fn);
        if (!e.listeners.size) {
          e.linger = setTimeout(() => closeEntry(key, e), lingerMs);
        }
      };
    },
    // The key names the query: a new closure with the same key is the same.
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [key],
  );
  return useSyncExternalStore(
    subscribe,
    () => ((key !== null && entries.get(key)?.state) || none) as Live<T>,
  );
}

function closeEntry(key: string, e: Entry) {
  clearTimeout(e.linger);
  e.close?.();
  e.close = undefined;
  if (entries.get(key) === e) entries.delete(key);
}

/** Sign-out: nothing of the last person's data stays in the page. */
export function closeAll() {
  for (const [key, e] of [...entries]) closeEntry(key, e);
}
