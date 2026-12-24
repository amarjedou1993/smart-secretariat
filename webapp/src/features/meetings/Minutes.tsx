import { useOrgans } from '../../app/data';
import { officeNames } from '../../app/words';
import { endOf, type Meeting, type MeetingResponse } from '../../data/models';
import { useI18n } from '../../i18n';
import { facts } from '../../lib/facts';
import { dateValue, timeValue } from '../../lib/time';
import { About, ar, Both, date, fr, longDate, Page, PrintDialog, Section, Tag } from '../../ui/paper';

const answers: Record<MeetingResponse, [string, string]> = {
  present: ['responsePresent', 'ok'],
  represented: ['responseRepresented', 'info'],
  absent: ['responseAbsent', 'urgent'],
  pending: ['responsePending', 'muted'],
};

/** The minutes of a meeting on paper: read here, then printed or kept as a PDF. */
export function MinutesDialog({ meeting: m, onClose }: { meeting: Meeting; onClose: () => void }) {
  const { t } = useI18n();
  return (
    <PrintDialog title={t('minutesTitle')} file={`${t('minutesFile')}-${dateValue(m.start)}`} onClose={onClose}>
      <Minutes meeting={m} />
    </PrintDialog>
  );
}

function Minutes({ meeting: m }: { meeting: Meeting }) {
  const organs = (useOrgans().data ?? []).filter((o) => m.organIds?.includes(o.id));
  const points = (m.agenda ?? '')
    .split('\n')
    .map((p) => p.trim())
    .filter(Boolean);
  const decisions = m.decisions ?? [];
  const state = m.closedAt ? 'meetingClosed' : 'minutesDraft';
  const chair = m.createdBy && officeNames[m.createdBy];
  return (
    <Page title="minutesTitle">
      <section>
        <ul>
          <li className="subject">
            <b dir="auto">{m.title}</b>
            <Tag tone={m.closedAt ? 'ok' : 'accent'} f={fr(state)} a={ar(state)} />
          </li>
          <About k="reportColDate" f={longDate(m.start, 'fr')} a={longDate(m.start, 'ar')} />
          <About k="daySheetColTime" f={`${timeValue(m.start)} – ${timeValue(endOf(m))}`} />
          <About k="locationLabel" f={m.location} />
          <About k="meetingChair" f={chair ? fr(chair) : m.createdBy} a={chair ? ar(chair) : undefined} />
          <About k="bodiesLabel" f={organs.map((o) => o.nameFr).join(' · ')} a={organs.map((o) => o.nameAr).join(' · ')} />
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
              <Tag tone={tone} f={fr(word)} a={ar(word)} />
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
      <Section k="decisions" tone="ok" count={decisions.length} none="noDecisions">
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
    </Page>
  );
}
