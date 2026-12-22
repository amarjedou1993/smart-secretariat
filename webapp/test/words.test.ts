import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { allWords, translate } from '../src/i18n';

const files = (dir: string): string[] =>
  readdirSync(dir, { withFileTypes: true }).flatMap((f) =>
    f.isDirectory() ? files(join(dir, f.name)) : [join(dir, f.name)],
  );
const sources = files('src').filter((f) => /\.tsx?$/.test(f));

describe('words', () => {
  it('knows the same words in both languages', () => {
    expect(Object.keys(allWords.ar).sort()).toEqual(Object.keys(allWords.fr).sort());
  });
  it('has every key the screens ask for', () => {
    const missing = sources.flatMap((f) =>
      [...readFileSync(f, 'utf8').matchAll(/\bt\('(\w+)'/g)].map((m) => m[1]).filter((k) => !(k in allWords.fr)),
    );
    expect(missing).toEqual([]);
  });
  it('fills in counts, apostrophes and names', () => {
    expect(translate('fr', 'foldersWaitingCount', { count: 1 })).toBe('1 parapheur attend votre signature');
    expect(translate('fr', 'webHoverAdd', { time: '10:30' })).toBe('Ajouter à 10:30');
    expect(translate('ar', 'hoursMinutes', { hours: 1, minutes: '30' })).toBe('1:30 س');
  });
  it('reads a name as text, never as a message pattern', () => {
    expect(translate('fr', 'cancelAppointmentConfirm', { name: '{x} <b>' })).toContain('{x} <b>');
  });
});

/** Colours: contrast of the tokens, and no raw colour outside them. */
const css = readFileSync('src/styles/tokens.css', 'utf8');
const block = (selector: string) =>
  Object.fromEntries(
    [...css.slice(css.indexOf(selector)).split('\n}')[0].matchAll(/--([\w-]+): (#[0-9a-f]{6})/g)].map((m) => [m[1], m[2]]),
  );
const light = (hex: string) => {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const c = parseInt(hex.slice(i, i + 2), 16) / 255;
    return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const contrast = (a: string, b: string) => {
  const [x, y] = [light(a), light(b)].sort((p, q) => q - p);
  return (x + 0.05) / (y + 0.05);
};

describe.each([
  ['ivoire', ':root {'],
  ['nuit', ":root[data-look='nuit'] {"],
])('%s', (_, selector) => {
  // The night keeps the day's value of what it does not set.
  const c = { ...block(':root {'), ...block(selector) };
  const pairs = [
    ...['text', 'muted', 'accent', 'urgent', 'ok', 'info', 'violet'].flatMap((x) => [
      [x, 'card'],
      [x, 'inner'],
      [x, 'page'],
    ]),
    ['placeholder', 'card'],
    ['on-ink', 'ink'],
    ['on-ink', 'ink-hover'],
    ['on-badge', 'badge'],
    ['on-fill', 'tint-fill'],
    ['tint', 'card'],
    ['tint', 'page'],
    ['text', 'quiet'],
    ['muted', 'sheet'],
    ['accent', 'accent-soft'],
    ['urgent', 'urgent-soft'],
    ['ok', 'ok-soft'],
    ['text', 'chip'],
  ];
  it.each(pairs)('%s reads on %s', (a, b) => {
    expect(contrast(c[a], c[b])).toBeGreaterThanOrEqual(4.5);
  });
});

it('writes colours only in tokens.css', () => {
  const raw = [...sources, 'src/styles/app.css']
    .filter((f) => !f.endsWith('look.tsx'))
    .flatMap((f) => [...readFileSync(f, 'utf8').matchAll(/#[0-9a-fA-F]{6}\b|rgba?\(/g)].map((m) => `${f} ${m[0]}`));
  expect(raw).toEqual([]);
});

/** One look for the phone app and the web app: the Flutter scheme decides. */
describe('the Flutter app', () => {
  const dart = readFileSync('../lib/core/theme/scheme.dart', 'utf8');
  const accent = /brandAccent = Color\(0xFF(\w{6})\)/.exec(dart)![1];
  const scheme = (name: string) =>
    Object.fromEntries(
      [...dart.split(`static const ${name} = Scheme(`)[1].split('\n  );')[0].matchAll(/(\w+): (?:Color\(0xFF(\w{6})\)|brandAccent)/g)].map(
        (m) => [m[1].replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`), `#${(m[2] ?? accent).toLowerCase()}`],
      ),
    );
  // Two shades of the app that the web app has no use for.
  const unused = ['page-deep', 'info-soft'];
  it.each([
    ['ivoire', ':root {'],
    ['nuit', ":root[data-look='nuit']"],
  ])('has the same colours: %s', (name, selector) => {
    const wanted = Object.fromEntries(Object.entries(scheme(name)).filter(([k]) => !unused.includes(k)));
    expect(Object.keys(wanted).length).toBeGreaterThan(18);
    expect(block(selector)).toMatchObject(wanted);
  });
  it('has the same colour for each subject', () => {
    const [day, night] = [block(':root {'), block(":root[data-look='nuit']")];
    const tones = [...dart.matchAll(/^ {2}(\w+)\(Color\(0xFF(\w{6})\), Color\(0xFF(\w{6})\), Color\(0xFF(\w{6})\)\)/gm)];
    expect(tones).toHaveLength(8);
    for (const [, name, fill, ink, dark] of tones) {
      expect([name, day[`${name}-fill`], day[name], night[name]]).toEqual([
        name,
        ...[fill, ink, dark].map((c) => `#${c.toLowerCase()}`),
      ]);
    }
  });
});
