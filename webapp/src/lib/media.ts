import { useSyncExternalStore } from 'react';
import { useSearchParams } from 'react-router';

export function useMedia(query: string) {
  return useSyncExternalStore(
    (fn) => {
      const m = matchMedia(query);
      m.addEventListener('change', fn);
      return () => m.removeEventListener('change', fn);
    },
    () => matchMedia(query).matches,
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
