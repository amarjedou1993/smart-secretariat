import { useSyncExternalStore } from 'react';

/** The current minute, shared by every screen: one timer for the whole app. */
const listeners = new Set<() => void>();
let current = floor(new Date());
let timer: ReturnType<typeof setTimeout> | undefined;

function floor(d: Date) {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate(), d.getHours(), d.getMinutes());
}
function tick() {
  const now = floor(new Date());
  if (now.getTime() !== current.getTime()) {
    current = now;
    listeners.forEach((fn) => fn());
  }
  timer = setTimeout(tick, 60_000 - (Date.now() % 60_000) + 20);
}
function subscribe(fn: () => void) {
  if (!listeners.size) tick();
  listeners.add(fn);
  return () => {
    listeners.delete(fn);
    if (!listeners.size) clearTimeout(timer);
  };
}

export const useNow = () => useSyncExternalStore(subscribe, () => current);
