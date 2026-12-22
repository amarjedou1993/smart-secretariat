import { createContext, type ReactNode, useContext, useLayoutEffect, useMemo, useState, useSyncExternalStore } from 'react';
import { readPref, writePref } from '../lib/prefs';
import { useNow } from './clock';

/** Ivory by day, ink by night: by the clock, by the device, or by hand. */
export type LookMode = 'auto' | 'device' | 'light' | 'night';
export const lookModes: LookMode[] = ['auto', 'light', 'night', 'device'];

/** Night from 19:00 to 06:59, as on the tablets. */
export const isNightHour = (d: Date) => d.getHours() >= 19 || d.getHours() < 7;

const dark =
  typeof matchMedia === 'function' ? matchMedia('(prefers-color-scheme: dark)') : null;
const watchDark = (fn: () => void) => {
  dark?.addEventListener('change', fn);
  return () => dark?.removeEventListener('change', fn);
};

const Context = createContext<{ mode: LookMode; night: boolean; setMode: (m: LookMode) => void }>({
  mode: 'auto',
  night: false,
  setMode: () => {},
});

export function LookProvider({ children }: { children: ReactNode }) {
  const [mode, setMode] = useState<LookMode>(() => {
    const saved = readPref('look') as LookMode | null;
    return saved && lookModes.includes(saved) ? saved : 'auto';
  });
  const now = useNow();
  const deviceDark = useSyncExternalStore(watchDark, () => dark?.matches ?? false);
  const night =
    mode === 'night' ||
    (mode === 'device' && deviceDark) ||
    (mode === 'auto' && isNightHour(now));
  useLayoutEffect(() => {
    document.documentElement.dataset.look = night ? 'nuit' : 'ivoire';
    document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute('content', night ? '#121110' : '#FAFAF9');
  }, [night]);
  const value = useMemo(
    () => ({
      mode,
      night,
      setMode: (m: LookMode) => {
        writePref('look', m);
        setMode(m);
      },
    }),
    [mode, night],
  );
  return <Context value={value}>{children}</Context>;
}
export const useLook = () => useContext(Context);
