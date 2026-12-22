/** Small choices kept on this browser (language, look). Never any data. */
export function readPref(key: string): string | null {
  try {
    return localStorage.getItem(`ss.${key}`);
  } catch {
    return null; // Storage blocked: the default applies.
  }
}
export function writePref(key: string, value: string) {
  try {
    localStorage.setItem(`ss.${key}`, value);
  } catch {
    // Storage blocked: the choice lasts for this visit.
  }
}
