import { isFolderLate, isInstructionLate, isInstructionOpen, isSummonOpen } from '../data/models';
import { addMinutes, sameDay } from '../lib/time';
import { useNow } from './clock';
import {
  useAudiences,
  useInstructions,
  useMeetings,
  useMissedCalls,
  useMyInstructions,
  useMySummons,
  usePhotoRequests,
  useSummons,
  useVisits,
  useWaitingFolders,
} from './data';
import { useSpeechEvents } from './entrusted';
import { useSession } from './session';

export interface NavCount {
  count: number;
  urgent: boolean;
}
/** What waits behind each page, for the menu and the phone tabs. */
export function useNavCounts(): Record<string, NavCount> {
  const now = useNow();
  const { office } = useSession();
  const folders = useWaitingFolders();
  const audiences = (useAudiences().data ?? []).filter((r) => r.status === 'pending');
  const instructions = useInstructions().data ?? [];
  const done = instructions.filter((i) => i.status === 'done').length;
  const summons = (useSummons().data ?? []).filter(isSummonOpen);
  const photos = (usePhotoRequests().data ?? []).length;
  const mine =
    (useMyInstructions().data ?? []).filter(isInstructionOpen).length + useMySummons().filter(isSummonOpen).length;
  const missed = useMissedCalls().length;
  const waiting = (useVisits().data ?? []).filter((v) => v.status === 'waiting').length;
  const late = instructions.filter((i) => isInstructionLate(i, now)).length;
  const meetings = (useMeetings().data ?? []).filter(
    (m) => !m.cancelled && sameDay(m.start, now) && addMinutes(m.start, m.minutes) > now,
  ).length;
  const speeches = (useSpeechEvents(office).data ?? []).filter((e) => !e.speech);
  return {
    '/decide': {
      count: folders.length + audiences.length + done,
      urgent:
        folders.some((f) => f.priority === 'veryUrgent') || audiences.some((r) => r.urgent),
    },
    '/folders': {
      count: folders.length,
      urgent: folders.some((f) => f.priority === 'veryUrgent' || isFolderLate(f, now)),
    },
    '/audiences': { count: audiences.length, urgent: audiences.some((r) => r.urgent) },
    '/visitors': { count: waiting, urgent: false },
    '/summons': { count: summons.length, urgent: summons.some((s) => s.urgency === 'immediate') },
    '/instructions': { count: done + late, urgent: late > 0 },
    '/meetings': { count: meetings, urgent: false },
    '/speeches': { count: speeches.length, urgent: speeches.some((e) => e.event.urgent) },
    '/manage': { count: photos, urgent: false },
    '/me': { count: mine, urgent: false },
    '/calls': { count: missed, urgent: missed > 0 },
  };
}
