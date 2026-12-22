import type { AppUser, CallStatus, OfficeId, VoiceCall } from './models';
import { isDesk, isPrincipal, officeOf } from './roles';

/**
 * Who a call rings for: each person answers on their own id, each secretariat
 * on its office's desk line, whichever device the secretary uses.
 */
export const deskLine = (o: OfficeId) => `desk-${o}`;

/** Where this account answers, and where a call back reaches it. */
export function lineOf(u: AppUser): string {
  if (isDesk(u.role)) return deskLine(officeOf(u.role)!);
  return u.personId || `uid-${u.uid}`;
}

/** Anyone may call back a call they received; these also start one. */
export const canPlaceCalls = (u: AppUser) =>
  isPrincipal(u.role) || isDesk(u.role) || u.role === 'superAdmin';

export const callRings = 30_000;
export const isCallOpen = (s: CallStatus) => s === 'ringing' || s === 'accepted';
export const isCallMine = (c: VoiceCall, u: AppUser) => c.fromUid === u.uid || c.toLine === lineOf(u);
export const isMissedBy = (c: VoiceCall, u: AppUser) => c.toLine === lineOf(u) && c.status === 'missed';
