import { useSyncExternalStore } from 'react';
import { isPrincipal } from '../data/roles';
import { readPref, writePref } from '../lib/prefs';
import { type Page, usePages } from './pages';
import { useUser } from './session';

const key = 'fullNav';
const listeners = new Set<() => void>();
const watch = (fn: () => void) => {
  listeners.add(fn);
  return () => listeners.delete(fn);
};

/** « Mode simple » or « Tout afficher »: the Minister's and the SG's choice. */
export function useSimpleMode() {
  const may = isPrincipal(useUser().role);
  const full = useSyncExternalStore(watch, () => readPref(key) === '1');
  const toggle = () => {
    writePref(key, full ? '0' : '1');
    listeners.forEach((fn) => fn());
  };
  return { may, simple: may && !full, toggle };
}

const essentials: [string, string | undefined][] = [
  ['/', undefined],
  ['/decide', undefined],
  ['/calls', undefined],
  ['/me', undefined],
  ['/agenda', 'navGroupCabinet'],
  ['/speeches', 'navGroupCabinet'],
  ['/brief', 'navGroupCabinet'],
  ['/directory', 'navGroupResources'],
];

/** The menu: every page, or only the essentials, as in the Android app. */
export function useNavPages(): Page[] {
  const all = usePages();
  const { simple } = useSimpleMode();
  if (!simple) return all;
  return essentials.flatMap(([path, group]) => all.filter((p) => p.path === path).map((p) => ({ ...p, group })));
}
