import { type ReactNode, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { useNow } from '../app/clock';
import { useSettings } from '../app/data';
import { translate, useI18n } from '../i18n';
import { dateValue, timeValue } from '../lib/time';
import { Button, Dialog } from './kit';

/*
 * What is printed: white A4 pages, French at the start of each line and Arabic
 * at its end, whatever language is on screen. The app draws the same pages with
 * the same lengths (lib/core/paper_pdf.dart): change both together.
 */

type Args = Record<string, string | number>;
export const fr = (key: string, args?: Args) => translate('fr', key, args);
export const ar = (key: string, args?: Args) => translate('ar', key, args);
export const date = (d: Date) => dateValue(d).split('-').reverse().join('/');

const words = (options: Intl.DateTimeFormatOptions) => (d: Date, lang: 'fr' | 'ar') =>
  new Intl.DateTimeFormat(lang === 'ar' ? 'ar-u-nu-latn-ca-gregory' : 'fr-FR', options).format(d);
/** « lundi 21 décembre 2026 » */
export const longDate = words({ weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
const dayMonth = words({ day: 'numeric', month: 'long' });
/** « 21 – 27 décembre 2026 », « 28 décembre – 3 janvier 2027 » */
export const daySpan = (from: Date, to: Date, lang: 'fr' | 'ar') =>
  `${from.getMonth() === to.getMonth() ? from.getDate() : dayMonth(from, lang)} – ${dayMonth(to, lang)} ${to.getFullYear()}`;

export const Ar = ({ children }: { children: ReactNode }) => (
  <span lang="ar" dir="rtl">
    {children}
  </span>
);

/** The same word in French, then in Arabic at the other end of the line. */
export const Both = ({ k, args }: { k: string; args?: Args }) => (
  <>
    <span>{fr(k, args)}</span>
    <Ar>{ar(k, args)}</Ar>
  </>
);

/** A coloured word in both languages. */
export const Tag = ({ tone, f, a }: { tone: string; f: string; a: string }) => (
  <em className={`tone-${tone}`}>
    {f}
    {a !== f && (
      <>
        {' · '}
        <Ar>{a}</Ar>
      </>
    )}
  </em>
);

/** One line of the first box: what it is, then its value in both languages. */
export const About = ({ k, f, a }: { k: string; f?: string | null; a?: string }) =>
  f ? (
    <li className="about">
      <small>{fr(k)}</small>
      <p dir="auto">{f}</p>
      {a && (
        <p>
          <Ar>{a}</Ar>
        </p>
      )}
      <small>
        <Ar>{ar(k)}</Ar>
      </small>
    </li>
  ) : null;

export const Title = ({ k, count }: { k: string; count?: number }) => (
  <h3>
    <span>
      {fr(k)}
      {count !== undefined && <i>{count}</i>}
    </span>
    <Ar>{ar(k)}</Ar>
  </h3>
);

/** A coloured title over one grey box of lines. */
export const Section = ({
  k,
  tone,
  count,
  none = 'reportNone',
  children,
}: {
  k: string;
  tone: string;
  count?: number;
  /** What an empty box says. */
  none?: string;
  children: ReactNode;
}) => (
  <section className={`tone-${tone}`}>
    <Title k={k} count={count} />
    <ul>
      {count === 0 && (
        <li className="none">
          <Both k={none} />
        </li>
      )}
      {children}
    </ul>
  </section>
);

/** A page: the ministry, the title, what is said, and when it was made. */
export function Page({ title, children }: { title: string; children: ReactNode }) {
  const s = useSettings();
  const now = useNow();
  return (
    <article className="a4" lang="fr" dir="ltr">
      <header>
        <p>
          <span>{s.ministryFr}</span>
          <Ar>{s.ministryAr}</Ar>
        </p>
        <h2>
          <Both k={title} />
        </h2>
      </header>
      {children}
      <footer>
        <Both k="reportFooter" args={{ date: `${date(now)} ${timeValue(now)}` }} />
      </footer>
    </article>
  );
}

/** Read here, then printed or kept as a PDF by the browser. */
export function PrintDialog({
  title,
  file,
  onClose,
  children,
}: {
  title: string;
  /** The name of the PDF. */
  file: string;
  onClose: () => void;
  /** The page; nothing while it is being prepared. */
  children: ReactNode;
}) {
  const { t } = useI18n();
  const print = () => {
    // The browser proposes the page's title as the name of the PDF.
    const before = document.title;
    document.title = file;
    window.print();
    document.title = before;
  };
  return (
    <>
      <Dialog wide title={title} onClose={onClose} foot={children && <Button onClick={print}>{t('reportPrint')} · PDF</Button>}>
        {children ? (
          <Paper>{children}</Paper>
        ) : (
          <div role="status">
            <p className="muted">{t('reportPreparing')}</p>
            <div className="skeleton" style={{ minHeight: 320, marginBlockStart: 12 }} />
          </div>
        )}
      </Dialog>
      {children &&
        createPortal(
          <div className="print-only" aria-hidden>
            {children}
          </div>,
          document.body,
        )}
    </>
  );
}

/** A whole A4 page, made as wide as the window allows. */
function Paper({ children }: { children: ReactNode }) {
  const ref = useRef<HTMLDivElement>(null);
  const [zoom, setZoom] = useState(1);
  useLayoutEffect(() => {
    const fit = () => setZoom((ref.current?.clientWidth || 794) / 794);
    fit();
    if (typeof ResizeObserver === 'undefined') return;
    const seen = new ResizeObserver(fit);
    seen.observe(ref.current!);
    return () => seen.disconnect();
  }, []);
  return (
    <div ref={ref} className="paper-room">
      <div className="paper" style={{ zoom }}>
        {children}
      </div>
    </div>
  );
}
