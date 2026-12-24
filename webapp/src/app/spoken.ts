import { useMemo } from 'react';
import type { Heard, Order, World } from '../lib/spoken/orders';
import { useNow } from './clock';
import {
  useAppointments,
  useAudiences,
  useFolders,
  useModules,
  usePeople,
  useSummons,
  useToday,
  useVisitorCategories,
  useVisits,
} from './data';
import { usePages } from './pages';
import { useSession, useUser } from './session';
import { isPrincipal } from '../data/roles';

/** How far ahead a spoken « lundi » or « le 12 janvier » finds an appointment. */
const daysAhead = 31;

/** « Parler »: for the Minister and the SG, unless the ministry switched it off. */
export function useMaySpeak() {
  const on = useModules()('spoken');
  return isPrincipal(useUser().role) && on;
}

/** What the office has at this moment, for a sentence to speak of. */
export function useWorld(): World {
  const now = useNow();
  const { office } = useSession();
  const { personId, role } = useUser();
  const people = usePeople().data;
  const visits = useVisits().data;
  const appointments = useAppointments(useToday(), daysAhead).data;
  const requests = useAudiences().data;
  const folders = useFolders().data;
  const summons = useSummons().data;
  const { list: categories } = useVisitorCategories();
  return useMemo(
    () => ({
      now,
      office,
      me: personId || people?.find((p) => p.role === role)?.id || '',
      people: people ?? [],
      visits: visits ?? [],
      appointments: appointments ?? [],
      requests: requests ?? [],
      folders: folders ?? [],
      summons: summons ?? [],
      categories,
    }),
    [now, office, personId, role, people, visits, appointments, requests, folders, summons, categories],
  );
}

/** The page where the same thing is done by touch; none: always there. */
function pageOf(o: Order): string | null {
  switch (o.do) {
    case 'call':
      return '/calls';
    case 'instruct':
    case 'dictate':
      return '/instructions';
    case 'bring':
      return '/folders';
    case 'accept':
    case 'decline':
      return '/audiences';
    case 'open':
      return o.path;
    case 'list':
      return o.list === 'sign' ? '/folders' : o.list === 'instructions' ? '/instructions' : null;
    default:
      return null;
  }
}
/** A module that is off has no spoken order either. */
export function useMayOrder() {
  const pages = usePages();
  return (h: Heard) => {
    const order = h.kind === 'order' ? h.order : h.kind === 'choose' ? h.options[0] : null;
    const page = order && pageOf(order);
    return !page || pages.some((p) => p.path === page);
  };
}
