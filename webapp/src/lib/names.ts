const particles = /^(ould|mint|ben|bint|el|al)$/i;

/** « Sidi Mohamed Ould Brahim » is SB: same rule as the Flutter app. */
export function initialsOf(name: string) {
  const words = name.split(/\s+/).filter((w) => w && !particles.test(w));
  if (!words.length) return '?';
  const last = words.length > 1 ? words[words.length - 1][0] : '';
  return (words[0][0] + last).toUpperCase();
}
