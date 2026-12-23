import { useRef, useSyncExternalStore } from 'react';
import { useSearchParams } from 'react-router';

export function useMedia(query: string) {
  const last = useRef<boolean | null>(null);
  return useSyncExternalStore(
    (fn) => {
      const m = matchMedia(query);
      m.addEventListener('change', fn);
      return () => m.removeEventListener('change', fn);
    },
    () => {
      // A sheet of paper is narrower than the window: printing changes nothing on screen.
      if (last.current === null || !matchMedia('print').matches) last.current = matchMedia(query).matches;
      return last.current;
    },
  );
}

/** The opened record, kept in the address (?id=): reload and links work. */
export function useOpened(): [string | null, (id: string | null) => void] {
  const [params, setParams] = useSearchParams();
  return [
    params.get('id'),
    (id) =>
      setParams(
        (p) => {
          if (id) p.set('id', id);
          else p.delete('id');
          return p;
        },
        { replace: true },
      ),
  ];
}
