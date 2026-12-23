const arabic = /[\u0600-\u06ff]/;
const latin = /[A-Za-z\u00c0-\u024f]/;

/**
 * « A · B · C », empty parts left out. Where Arabic and Latin words meet, each
 * part keeps its own direction: « 24 د » stays whole beside a French name.
 */
export function facts(parts: (string | number | false | null | undefined)[]) {
  const list = parts.filter(Boolean).map(String);
  const mixed = list.some((p) => arabic.test(p)) && list.some((p) => latin.test(p));
  return list.map((p) => (mixed ? `\u2068${p}\u2069` : p)).join(' · ');
}
