import { useCallback, useSyncExternalStore } from 'react';
import { isPrincipal } from '../data/roles';
import { boardStart, decodeBoard, encodeBoard, isBigScreen, type Spot } from '../lib/board';
import { readPref, writePref } from '../lib/prefs';
import { useSession } from './session';

/*
 * What this browser remembers for each person who signs in on it: a wall
 * screen and a tablet each keep their own arrangement.
 */
const memory = new Map<string, string>();
const listeners = new Set<() => void>();
const read = (key: string) => memory.get(key) ?? readPref(key);
function write(key: string, value: string) {
  memory.set(key, value);
  writePref(key, value);
  listeners.forEach((fn) => fn());
}
const subscribe = (fn: () => void) => {
  listeners.add(fn);
  return () => void listeners.delete(fn);
};
const useKept = (key: string) => useSyncExternalStore(subscribe, () => read(key));

/** The size of the window, watched. */
export function useWindowSize() {
  const seen = useSyncExternalStore(
    (fn) => {
      addEventListener('resize', fn);
      return () => removeEventListener('resize', fn);
    },
    () => `${innerWidth} ${innerHeight}`,
  );
  const [width, height] = seen.split(' ').map(Number);
  return { width, height };
}

/** The big screen of the office: whether it may be chosen here, and whether it is. */
export function useBigScreen() {
  const { user } = useSession();
  const { width, height } = useWindowSize();
  const key = `board.on.${user?.uid}`;
  const kept = useKept(key) === '1';
  const offered = !!user && isPrincipal(user.role) && isBigScreen(width, height);
  return { offered, on: offered && kept, set: (on: boolean) => write(key, on ? '1' : '0') };
}

/** The arrangement for a number of columns. */
export function useBoard(columns: number): [Spot[], (l: Spot[]) => void] {
  const { user } = useSession();
  const key = `board.${columns}.${user?.uid}`;
  const kept = useKept(key);
  return [decodeBoard(kept, columns) ?? boardStart[columns], useCallback((l) => write(key, encodeBoard(l)), [key])];
}
