import IntlMessageFormat from 'intl-messageformat';
import { createContext, type ReactNode, useContext, useLayoutEffect, useMemo, useState } from 'react';
import ar from '../../../lib/l10n/app_ar.arb';
import fr from '../../../lib/l10n/app_fr.arb';
import { readPref, writePref } from '../lib/prefs';
import { minute, timeValue } from '../lib/time';
import { webWords } from './web';

export type Lang = 'fr' | 'ar';
type Args = Record<string, string | number>;

const words: Record<Lang, Record<string, string>> = {
  fr: { ...fr, ...webWords.fr },
  ar: { ...ar, ...webWords.ar },
};

const cache = new Map<string, IntlMessageFormat>();

/** The words of [key], with its placeholders filled in. */
export function translate(lang: Lang, key: string, args?: Args): string {
  const raw = words[lang][key];
  if (raw === undefined) {
    if (import.meta.env.DEV) console.error(`Missing words: ${lang}.${key}`);
    return key;
  }
  if (!args && !raw.includes('{')) return raw;
  const id = `${lang}.${key}`;
  let format = cache.get(id);
  if (!format) {
    // Flutter reads an apostrophe as itself; ICU would open a quote.
    format = new IntlMessageFormat(raw.replaceAll("'", "''"), lang === 'ar' ? 'ar-u-nu-latn' : 'fr');
    cache.set(id, format);
  }
  // A Latin name inside an Arabic sentence keeps its own direction.
  const safe =
    lang === 'ar' && args
      ? Object.fromEntries(
          Object.entries(args).map(([k, v]) => [
            k,
            typeof v === 'string' && !/^\d+$/.test(v) ? `\u2068${v}\u2069` : v,
          ]),
        )
      : args;
  return String(format.format(safe));
}

function makeI18n(lang: Lang, setLang: (l: Lang) => void) {
  // Latin digits everywhere, as in the rest of the app.
  const locale = lang === 'ar' ? 'ar-u-nu-latn-ca-gregory' : 'fr-FR';
  const f = (o: Intl.DateTimeFormatOptions) => new Intl.DateTimeFormat(locale, o);
  const longDay = f({ weekday: 'long', day: 'numeric', month: 'long' });
  const fullDay = f({ weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
  const shortDay = f({ weekday: 'short', day: 'numeric', month: 'short' });
  const month = f({ month: 'long', year: 'numeric' });
  const weekday = f({ weekday: 'short' });
  const dayMark = f({ weekday: 'narrow' });
  const cap = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);
  const t = (key: string, args?: Args) => translate(lang, key, args);
  return {
    lang,
    setLang,
    t,
    ar: lang === 'ar',
    /** nameFr / nameAr, titleFr / titleAr… of a record. */
    pick: (fr: string, ar: string) => (lang === 'ar' && ar ? ar : fr),
    hm: timeValue,
    range: (a: Date, b: Date) => `\u2066${timeValue(a)} – ${timeValue(b)}\u2069`,
    longDay: (d: Date) => cap(longDay.format(d)),
    fullDay: (d: Date) => cap(fullDay.format(d)),
    shortDay: (d: Date) => shortDay.format(d),
    dayTime: (d: Date) => `${shortDay.format(d)}${lang === 'ar' ? '،' : ','} ${timeValue(d)}`,
    month: (d: Date) => cap(month.format(d)),
    /** Inside a line: « mardi 22 décembre ». */
    dayWords: (d: Date) => longDay.format(d),
    /** Beside a name: « mer. 17:00 » this week, else the date. */
    shortDue: (d: Date) =>
      Math.abs(d.getTime() - Date.now()) < 6 * 86_400_000 ? `${weekday.format(d)} ${timeValue(d)}` : shortDay.format(d),
    weekday: (d: Date) => weekday.format(d),
    dayMark: (d: Date) => dayMark.format(d),
    /** « 45 min », « 1 h 30 ». */
    duration: (minutes: number) => {
      const m = Math.max(1, Math.round(minutes));
      if (m < 60) return t('minutesShort', { count: m });
      return t('hoursMinutes', {
        hours: Math.floor(m / 60),
        minutes: String(m % 60).padStart(2, '0'),
      });
    },
    /** « 20 min », « 3 h », « 2 jours »: since [from]. */
    waited: (from: Date, now: Date) => {
      const m = Math.max(1, Math.floor((now.getTime() - from.getTime()) / minute));
      if (m < 60) return t('minutesShort', { count: m });
      if (m < 1440) return t('agoHours', { count: Math.floor(m / 60) });
      return t('agoDays', { count: Math.floor(m / 1440) });
    },
  };
}
export type I18n = ReturnType<typeof makeI18n>;

const Context = createContext<I18n | null>(null);

export function I18nProvider({ children, initial }: { children: ReactNode; initial?: Lang }) {
  const [lang, setLang] = useState<Lang>(
    () => initial ?? (readPref('lang') === 'ar' ? 'ar' : 'fr'),
  );
  useLayoutEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';
  }, [lang]);
  const value = useMemo(
    () =>
      makeI18n(lang, (l) => {
        writePref('lang', l);
        setLang(l);
      }),
    [lang],
  );
  return <Context value={value}>{children}</Context>;
}

export function useI18n(): I18n {
  const v = useContext(Context);
  if (!v) throw new Error('I18nProvider missing');
  return v;
}

/** Tests: both languages must know the same words. */
export const allWords = words;
