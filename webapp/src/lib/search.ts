/** Without accents, case or Arabic letter variants: « aicha » finds « Aïcha ». */
export const fold = (s: string) =>
  s
    .normalize('NFD')
    .replace(/[\u0300-\u036f\u064b-\u0655\u0640]/g, '')
    .replace(/\u0671/g, 'ا')
    .replace(/ى/g, 'ي')
    .replace(/ة/g, 'ه')
    .toLowerCase();

/** Every word of [query] is somewhere in [fields]. */
export function matches(query: string, ...fields: (string | null | undefined)[]) {
  const text = fold(fields.filter(Boolean).join(' '));
  return fold(query)
    .split(/\s+/)
    .every((w) => text.includes(w));
}
