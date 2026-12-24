import {
  useAppointments,
  useAudiences,
  useFolders,
  useInstructions,
  useMeetings,
  useSummonsSince,
  useVisitorCategories,
  useVisitsSince,
} from '../app/data';
import { useNow } from '../app/clock';
import { useSession } from '../app/session';
import { isVisit } from '../data/events';
import { asHandledBy, type Average, type Week, weekOf } from '../data/figures';
import { useI18n } from '../i18n';
import { facts } from '../lib/facts';
import { addDays, dateValue, mondayOf, startOfDay, timeValue } from '../lib/time';
import { About, ar, Ar, date, daySpan, fr, Page, PrintDialog, Section, Tag, Title } from '../ui/paper';
import { kinds } from './events';

const daysSince = (a: Date, b: Date) => Math.round((startOfDay(b).getTime() - startOfDay(a).getTime()) / 86_400_000);
/** « lun. 21/12 » */
const shortDate = (d: Date) => `${new Intl.DateTimeFormat('fr-FR', { weekday: 'short' }).format(d)} ${date(d).slice(0, 5)}`;

/** « 45 min », « 1 h 30 », « 2 j 5 h »: the same in both columns. */
function span(m: Average) {
  if (m === null) return '—';
  const n = Math.round(m);
  if (n < 60) return `${n} min`;
  if (n < 1440) return `${Math.floor(n / 60)} h ${String(n % 60).padStart(2, '0')}`;
  return `${Math.floor(n / 1440)} j ${Math.floor((n % 1440) / 60)} h`;
}

/** Read on the screen, then printed or kept as a PDF by the browser. */
export function ReportDialog({ onClose }: { onClose: () => void }) {
  const { t } = useI18n();
  const { office } = useSession();
  const now = useNow();
  const monday = mondayOf(now);
  const past = daysSince(monday, now);
  const visits = useVisitsSince(past).data;
  const summons = useSummonsSince(past).data;
  // This week and the seven days ahead fit in two weeks.
  const agenda = useAppointments(monday, 14).data;
  const categories = useVisitorCategories().byId;
  const instructions = useInstructions().data ?? [];
  const audiences = useAudiences().data ?? [];
  const folders = useFolders().data ?? [];
  const meetings = useMeetings().data ?? [];
  const week =
    visits &&
    summons &&
    agenda &&
    weekOf(
      {
        now,
        visits,
        summons,
        instructions,
        audiences,
        meetings,
        folders: asHandledBy(folders, office),
      },
      agenda,
      categories,
    );
  return (
    <PrintDialog title={t('reportTitle')} file={`${t('reportFile')}-${dateValue(monday)}`} onClose={onClose}>
      {week && <Report week={week} />}
    </PrintDialog>
  );
}

/** Four lines of four: whom the office saw, what was decided, asked, and answered. */
function Figures({ week: w }: { week: Week }) {
  const lines: [tone: string, k: string, value: string | number][] = [
    ['tint', 'reportAppointments', w.held],
    ['tint', 'reportVip', w.vip],
    ['tint', 'reportVisitors', w.visitors],
    ['tint', 'reportWait', span(w.wait)],
    ['violet', 'reportMeetingsHeld', w.meetings.length],
    ['violet', 'reportDecisions', w.decisions],
    ['ok', 'reportFolders', `${w.foldersReceived} / ${w.foldersSigned}`],
    ['ok', 'reportSignTime', span(w.signTime)],
    ['accent', 'reportGiven', w.given],
    ['accent', 'reportDone', w.done],
    ['accent', 'reportOnTime', w.onTime === null ? '—' : `${w.onTime} %`],
    [w.late.length ? 'urgent' : 'accent', 'reportLateCount', w.late.length],
    ['info wide', 'reportRequests', `${w.requests} / ${w.answered}`],
    ['info', 'reportSummons', w.summons],
    ['info', 'reportSummonAnswer', span(w.summonAnswer)],
  ];
  return (
    <section className="tone-ink">
      <Title k="reportKeyFigures" />
      <dl>
        {lines.map(([tone, k, value]) => (
          <div key={k} className={`tone-${tone}`}>
            <dd>{value}</dd>
            <dt>
              {fr(k)}
              <Ar>{ar(k)}</Ar>
            </dt>
          </div>
        ))}
      </dl>
    </section>
  );
}

function Report({ week: w }: { week: Week }) {
  const { office } = useSession();
  const cats = useVisitorCategories().byId;
  const head = office === 'sg' ? 'headSg' : 'headMinister';
  const sunday = addDays(w.from, 6);
  const late = (since: Date, tone: string) => {
    const days = { days: daysSince(since, w.to) };
    return <Tag tone={tone} f={fr('reportDays', days)} a={ar('reportDays', days)} />;
  };
  return (
    <Page title="reportTitle">
      <section>
        <ul>
          <li className="subject">
            <b>{daySpan(w.from, sunday, 'fr')}</b>
            <b>
              <Ar>{daySpan(w.from, sunday, 'ar')}</Ar>
            </b>
          </li>
          <About k="navGroupCabinet" f={fr(head)} a={ar(head)} />
        </ul>
      </section>
      <Figures week={w} />
      <Section k="reportWeekMeetings" tone="violet" count={w.meetings.length}>
        {w.meetings.map((m) => {
          const n = m.decisions?.length ?? 0;
          return (
            <li key={m.id}>
              <Lead at={m.start} />
              <div>
                <b dir="auto">{m.title}</b>
                <small>
                  {fr('reportColPeople')} : {m.invitees.length + (m.guests?.length ?? 0)}
                </small>
              </div>
              {n ? (
                <Tag tone="ok" f={`${fr('reportColDecisions')} : ${n}`} a={`${ar('reportColDecisions')}: ${n}`} />
              ) : (
                <Tag tone="muted" f={fr('noDecisions')} a={ar('noDecisions')} />
              )}
            </li>
          );
        })}
      </Section>
      <Section k="reportLate" tone="urgent" count={w.late.length}>
        {w.late.map((i) => (
          <li key={i.id}>
            <div>
              <b dir="auto">{i.title || fr('voiceInstruction')}</b>
              <small>
                {facts([`${fr('reportColOwner')} : \u2068${i.toName}\u2069`, `${fr('reportColDue')} : ${date(i.dueAt!)}`])}
              </small>
            </div>
            {late(i.dueAt!, 'urgent')}
          </li>
        ))}
      </Section>
      {w.oldFolders.length > 0 && (
        <Section k="reportOldFolders" tone="accent" count={w.oldFolders.length}>
          {w.oldFolders.map((f) => (
            <li key={f.id}>
              <div>
                <b dir="auto">{f.subject}</b>
                <small>{facts([f.fromNameFr, date(f.receivedAt)])}</small>
              </div>
              {late(f.receivedAt, 'accent')}
            </li>
          ))}
        </Section>
      )}
      <Section k="reportUpcoming" tone="tint" count={w.upcoming.length}>
        {w.upcoming.map((a) => (
          <li key={a.id}>
            <Lead at={a.start} />
            <div>
              <b dir="auto">{a.visitorName}</b>
              <small dir="auto">
                {facts([
                  isVisit(a) ? a.categoryDetail || cats.get(a.categoryId)?.nameFr : fr(kinds[a.kind!][0]),
                  a.subject ?? a.notes,
                ])}
              </small>
            </div>
            {a.urgent && <Tag tone="urgent" f={fr('urgentPill')} a={ar('urgentPill')} />}
          </li>
        ))}
      </Section>
    </Page>
  );
}

/** The day over the hour, at the start of a line. */
const Lead = ({ at }: { at: Date }) => (
  <p className="lead">
    <b>{timeValue(at)}</b>
    <small>{shortDate(at)}</small>
  </p>
);
