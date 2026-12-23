import { type ReactNode, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { useNow } from '../../app/clock';
import { useOrgans, useSettings } from '../../app/data';
import { officeNames } from '../../app/words';
import { endOf, type Meeting, type MeetingResponse } from '../../data/models';
import { translate, useI18n } from '../../i18n';
import { facts } from '../../lib/facts';
import { dateValue, timeValue } from '../../lib/time';
import { Button, Dialog } from '../../ui/kit';

const fr = (key: string, args?: Record<string, string>) => translate('fr', key, args);
const ar = (key: string, args?: Record<string, string>) => translate('ar', key, args);
const date = (d: Date) => dateValue(d).split('-').reverse().join('/');
const day = (d: Date, lang: string) =>
  new Intl.DateTimeFormat(lang === 'ar' ? 'ar-u-nu-latn-ca-gregory' : 'fr-FR', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  }).format(d);

const answers: Record<MeetingResponse, [string, string]> = {
  present: ['responsePresent', 'ok'],
  represented: ['responseRepresented', 'info'],
  absent: ['responseAbsent', 'urgent'],
  pending: ['responsePending', 'muted'],
};

const Ar = ({ children }: { children: ReactNode }) => (
  <span lang="ar" dir="rtl">
    {children}
  </span>
);

/** The same word in French, then in Arabic at the other end of the line. */
const Both = ({ k }: { k: string }) => (
  <>
    <span>{fr(k)}</span>
    <Ar>{ar(k)}</Ar>
  </>
);

/** The minutes of a meeting on paper: read here, then printed or kept as a PDF. */
export function MinutesDialog({ meeting: m, onClose }: { meeting: Meeting; onClose: () => void }) {
  const { t } = useI18n();
  const print = () => {
    // The browser proposes the page's title as the name of the PDF.
    const before = document.title;
    document.title = `${t('minutesFile')}-${dateValue(m.start)}`;
    window.print();
    document.title = before;
  };
  return (
    <>
      <Dialog wide title={t('minutesTitle')} onClose={onClose} foot={<Button onClick={print}>{t('reportPrint')} · PDF</Button>}>
        <Paper>
          <Minutes meeting={m} />
        </Paper>
      </Dialog>
      {createPortal(
        <div className="print-only" aria-hidden>
          <Minutes meeting={m} />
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

function Section({ k, tone, count, children }: { k: string; tone: string; count?: number; children: ReactNode }) {
  return (
    <section className={`tone-${tone}`}>
      <h3>
        <span>
          {fr(k)}
          {count !== undefined && <i>{count}</i>}
        </span>
        <Ar>{ar(k)}</Ar>
      </h3>
      <ul>{children}</ul>
    </section>
  );
}

function Minutes({ meeting: m }: { meeting: Meeting }) {
  const s = useSettings();
  const now = useNow();
  const organs = (useOrgans().data ?? []).filter((o) => m.organIds?.includes(o.id));
  const points = (m.agenda ?? '')
    .split('\n')
    .map((p) => p.trim())
    .filter(Boolean);
  const decisions = m.decisions ?? [];
  const hours = `${timeValue(m.start)} – ${timeValue(endOf(m))}`;
  const chair = m.createdBy && officeNames[m.createdBy];
  const made = `${date(now)} ${timeValue(now)}`;
  const about: [string, string, string?][] = [
    ['reportColDate', day(m.start, 'fr'), day(m.start, 'ar')],
    ['daySheetColTime', hours],
    ['locationLabel', m.location ?? ''],
    ['meetingChair', chair ? fr(chair) : m.createdBy, chair ? ar(chair) : undefined],
    ['bodiesLabel', organs.map((o) => o.nameFr).join(' · '), organs.map((o) => o.nameAr).join(' · ')],
  ];
  return (
    <article className="minutes" lang="fr" dir="ltr">
      <header>
        <p>
          <span>{s.ministryFr}</span>
          <Ar>{s.ministryAr}</Ar>
        </p>
        <h2>
          <Both k="minutesTitle" />
        </h2>
      </header>
      <section>
        <ul>
          <li className="subject">
            <b dir="auto">{m.title}</b>
            <em className={m.closedAt ? 'tone-ok' : 'tone-accent'}>
              {fr(m.closedAt ? 'meetingClosed' : 'minutesDraft')} · <Ar>{ar(m.closedAt ? 'meetingClosed' : 'minutesDraft')}</Ar>
            </em>
          </li>
          {about.map(
            ([k, f, a]) =>
              f && (
                <li key={k} className="about">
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
              ),
          )}
        </ul>
      </section>
      {points.length > 0 && (
        <Section k="agendaSection" tone="tint">
          {points.map((p, i) => (
            <li key={i}>
              <i>{i + 1}</i>
              <p dir="auto">{p}</p>
            </li>
          ))}
        </Section>
      )}
      <Section k="participants" tone="violet" count={m.invitees.length}>
        {m.invitees.map((p) => {
          const [word, tone] = answers[p.response];
          return (
            <li key={p.personId}>
              <div>
                <b dir="auto">{p.name}</b>
                <small>
                  {p.response === 'represented' && p.delegate
                    ? fr('representedBy', { name: `\u2068${p.delegate}\u2069` })
                    : p.titleFr}
                </small>
              </div>
              <em className={`tone-${tone}`}>
                {fr(word)} · <Ar>{ar(word)}</Ar>
              </em>
            </li>
          );
        })}
      </Section>
      {m.guests?.length > 0 && (
        <Section k="outsideGuests" tone="violet" count={m.guests.length}>
          {m.guests.map((g, i) => (
            <li key={i}>
              <div>
                <b dir="auto">{g.name}</b>
                <small dir="auto">{facts([g.title, organs.find((o) => o.id === g.organId)?.nameFr])}</small>
              </div>
            </li>
          ))}
        </Section>
      )}
      <Section k="decisions" tone="ok" count={decisions.length}>
        {decisions.length === 0 && (
          <li className="none">
            <Both k="noDecisions" />
          </li>
        )}
        {decisions.map((d, i) => (
          <li key={d.id}>
            <i>{i + 1}</i>
            <div>
              <p dir="auto">{d.text}</p>
              {(d.personName || d.dueAt) && (
                <small>
                  {[
                    d.personName && `${fr('reportColOwner')} : \u2068${d.personName}\u2069`,
                    d.dueAt && `${fr('reportColDue')} : ${date(d.dueAt)}`,
                  ]
                    .filter(Boolean)
                    .join('  ·  ')}
                </small>
              )}
            </div>
          </li>
        ))}
      </Section>
      <div className="signs">
        {['minutesChair', 'minutesSecretary'].map((k) => (
          <p key={k}>
            <Both k={k} />
          </p>
        ))}
      </div>
      <footer>
        <span>{fr('reportFooter', { date: made })}</span>
        <Ar>{ar('reportFooter', { date: made })}</Ar>
      </footer>
    </article>
  );
}
