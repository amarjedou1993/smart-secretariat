/** Why the server refused, in words: what a person can do about it, or that nothing was saved. */
const words: Record<string, string> = {
  'permission-denied': 'webRefused',
  'not-authorized': 'webRefused',
  stale: 'refusedStale',
  conflict: 'refusedStale',
  'wrong-state': 'refusedState',
  'not-found': 'refusedState',
  'locked-pdf': 'webLockedPdf',
  'wrong-pdf': 'webBadPdf',
  'not-pdf': 'speechNotPdf',
  'wrong-photo': 'photoError',
  'photo-too-large': 'photoError',
  'too-large': 'webTooLarge',
  'file-too-large': 'webTooLarge',
  invalid: 'refusedOther',
  'wrong-person': 'refusedOther',
  'cannot-be-summoned': 'webCannotSummon',
  'last-super-admin': 'webLastAdmin',
};
export function refusalOf(e: unknown): string {
  const code = String((e as { code?: unknown } | null)?.code ?? '');
  return words[code.replace('firestore/', '')] ?? 'webActionFailed';
}
