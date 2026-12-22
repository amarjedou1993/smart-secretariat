import {
  ArrowRightIcon,
  CheckCircleIcon,
  ClipboardTextIcon,
  FileTextIcon,
  HandWavingIcon,
  type Icon,
  SealCheckIcon,
  SignatureIcon,
  SunHorizonIcon,
  UsersThreeIcon,
  CalendarBlankIcon,
  CalendarStarIcon,
  CrownIcon,
  ClockIcon,
} from '@phosphor-icons/react';
import { type ReactNode, useState } from 'react';
import { Link } from 'react-router';
import { useNow } from '../app/clock';
import {
  useAudiences,
  useFolders,
  useInstructions,
  useMeetings,
  useModules,
  useSettings,
  useTodayAppointments,
  useVisitorCategories,
} from '../app/data';
import { useSession, useUser } from '../app/session';
import { type Brief, buildBrief, type ProgrammeItem } from '../data/brief';
import { protocolBetween } from '../data/protocol';
import { isPrincipal } from '../data/roles';
import { useI18n } from '../i18n';
import { minuteOfDay, startOfDay } from '../lib/time';
import { Button, Empty, Tile, type Tone, BoxTitle } from '../ui/kit';
import { FigureTile } from '../ui/figures';
import { PageHeader, useHijri } from '../ui/tools';
import { priorityTone } from './folders/folder';
import { greeting } from './home';
import { protocolIcon, protocolTone, useProtocolTitle } from './protocol';
import { useDaysAway } from './ProtocolPage';
import { ReportDialog } from './WeeklyReport';
import { instructionName } from '../app/words';
import { lookOf } from './events';

function useBrief(): Brief {
  const { office } = useSession();
  const now = useNow();
  const categories = useVisitorCategories().byId;
  const agenda = useTodayAppointments().data ?? [];
  const meetings = useMeetings().data ?? [];
  const audiences = useAudiences().data ?? [];
  const instructions = useInstructions().data ?? [];
  const folders = (useFolders().data ?? []).filter((f) => f.hostId === office);
  return buildBrief({ now, agenda, categories, meetings, audiences, instructions, folders });
}

/** The day at a glance, and the report of the week. */
export function BriefPage() {
  const { t } = useI18n();
  const now = useNow();
  const on = useModules();
  const brief = useBrief();
  const [report, setReport] = useState(false);
  // The week ends on Thursday at noon: the report is worth reading then.
  const ready = now.getDay() === 5 || (now.getDay() === 4 && now.getHours() >= 12);
  return (
    <>
      <PageHeader back title={t('navBrief')} subtitle={t('briefSubtitle')} />
      <Hero brief={brief} />
      {ready && (
        <p className="note tone-accent report-ready">
          <FileTextIcon size={18} weight="bold" aria-hidden />
          <span>{t('reportReady')}</span>
          <button type="button" className="text-link" onClick={() => setReport(true)}>
            {t('reportOpen')}
          </button>
        </p>
      )}
      <Figures brief={brief} />
      <div className="cols brief-cols">
        <Programme items={brief.programme} onReport={() => setReport(true)} />
        <div className="stack">
          {on('folders') && <Folders brief={brief} />}
          <ToDecide brief={brief} />
          {on('instructions') && <FollowUp brief={brief} />}
          <Coming />
        </div>
      </div>
      {report && <ReportDialog onClose={() => setReport(false)} />}
    </>
  );
}

const from = 8 * 60;
const to = 19 * 60;
const place = (d: Date) => `${(Math.min(Math.max(minuteOfDay(d) - from, 0), to - from) / (to - from)) * 100}%`;

function Hero({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, ar, pick, fullDay, hm } = i18n;
  const { office } = useSession();
  const user = useUser();
  const now = useNow();
  const s = useSettings();
  const hijri = useHijri()(now);
  const next = b.programme.find((p) => p.start > now);
  const name = isPrincipal(user.role)
    ? t(office === 'sg' ? 'sgAddress' : 'ministerAddress')
    : user.displayName;
  const summary = b.calm
    ? t('briefCalm')
    : [
        b.toDecide > 0 && t('briefDecideCount', { count: b.toDecide }),
        b.folders.length > 0 && t('briefSignCount', { count: b.folders.length }),
        b.late.length > 0 && t('briefLateCount', { count: b.late.length }),
      ]
        .filter(Boolean)
        .join(' · ');
  return (
    <section className="hero" aria-label={t('briefOpen')}>
      <p className="kicker">
        {t('navBrief')} · {pick(s.ministryFr, s.ministryAr)}
      </p>
      <h2>
        {greeting(i18n, now)}
        {ar ? '،' : ','} {name}
      </h2>
      <p className="soft">{[fullDay(now), hijri].filter(Boolean).join(' · ')}</p>
      {/* The day from 8 to 19: the programme below says the same in words. */}
      <div className="ribbon" aria-hidden>
        <div className="ribbon-line">
          {b.programme.map((p) => (
            <i
              key={p.id}
              className={`${p.kind} ${p.vip ? 'vip' : ''} ${p.end <= now ? 'past' : ''}`}
              style={{ insetInlineStart: place(p.start) }}
            />
          ))}
          {minuteOfDay(now) >= from && minuteOfDay(now) <= to && (
            <span className="mark" style={{ insetInlineStart: place(now) }}>
              {hm(now)}
            </span>
          )}
        </div>
        <div className="ribbon-hours">
          {[8, 10, 12, 14, 16, 18].map((h) => (
            <span key={h} style={{ insetInlineStart: `${((h * 60 - from) / (to - from)) * 100}%` }}>
              {h} h
            </span>
          ))}
        </div>
      </div>
      {next && (
        <p className="hero-next">
          <span className="soft">{t(next.kind === 'meeting' ? 'briefMeetingTag' : 'nextAppointment')}</span>
          <b>
            {hm(next.start)} · <bdi>{next.kind === 'meeting' ? next.item.title : next.item.visitorName}</bdi>
          </b>
        </p>
      )}
      <p className="hero-sum">
        <CheckCircleIcon size={18} weight={b.calm ? 'fill' : 'bold'} aria-hidden />
        {summary}
      </p>
    </section>
  );
}

function Figures({ brief: b }: { brief: Brief }) {
  const { t } = useI18n();
  const on = useModules();
  const all: [string, number, string, Icon, Tone, boolean][] = [
    ['briefFactAppointments', b.appointments, '/agenda', CalendarBlankIcon, 'agenda', true],
    ['briefFactVip', b.vip, '/agenda', CrownIcon, 'people', true],
    ['briefFactMeetings', b.meetings, '/meetings', UsersThreeIcon, 'progress', on('meetings')],
    ['briefFactDecide', b.toDecide, '/audiences', HandWavingIcon, 'people', on('audiences')],
    ['briefFactSign', b.folders.length, '/folders', SignatureIcon, 'folders', on('folders')],
    ['briefFactLate', b.late.length, '/instructions', ClockIcon, 'instructions', on('instructions')],
  ];
  return (
    <section className="tiles six" aria-label={t('briefSubtitle')}>
      {all
        .filter((f) => f[5])
        .map(([label, n, path, icon, tone]) => (
          <FigureTile key={label} to={path} icon={icon} tone={tone} label={t(label)} value={n} />
        ))}
    </section>
  );
}

function Programme({ items, onReport }: { items: ProgrammeItem[]; onReport: () => void }) {
  const i18n = useI18n();
  const { t, hm, duration } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  return (
    <section className="box">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">{t('briefProgramme')}</BoxTitle>
        {items.length > 0 && <span className="count">{items.length}</span>}
        <Button kind="ghost" icon={FileTextIcon} className="end small" onClick={onReport}>
          {t('reportButton')}
        </Button>
      </div>
      {items.length ? (
        <ol className="line">
          {items.map((p) => {
            const past = p.end <= now;
            const live = p.start <= now && !past;
            const meeting = p.kind === 'meeting';
            const cat = meeting ? undefined : cats.get(p.item.categoryId);
            const look = meeting ? { name: t('briefMeetingTag'), icon: UsersThreeIcon, tone: 'info' } : lookOf(p.item, cat, i18n);
            const about = meeting ? p.item.location : p.item.organisation || p.item.location;
            return (
              <li key={p.id} className={`${live ? 'live' : past ? 'past' : ''} tone-${look.tone}`}>
                <time dateTime={p.start.toISOString()}>{hm(p.start)}</time>
                <i aria-hidden />
                <Link to={meeting ? `/meetings?id=${p.id}` : `/agenda?id=${p.id}`} className="inner">
                  <b dir="auto">{meeting ? p.item.title : p.item.visitorName}</b>
                  {about && <small dir="auto">{about}</small>}
                  <span className="facts">
                    <span className="strong">
                      <look.icon size={15} weight="bold" aria-hidden />
                      {look.name}
                    </span>
                    {p.item.urgent && <span className="strong tone-urgent">{t('urgentPill')}</span>}
                    <span>{duration((p.end.getTime() - p.start.getTime()) / 60_000)}</span>
                    {(live || past) && <span>{t(live ? 'briefNow' : 'briefDone')}</span>}
                  </span>
                </Link>
              </li>
            );
          })}
        </ol>
      ) : (
        <Empty icon={SunHorizonIcon}>{t('briefNoProgramme')}</Empty>
      )}
    </section>
  );
}

interface Row {
  id: string;
  to: string;
  icon: Icon;
  tone: Tone;
  kind?: string;
  title: string;
  meta: string;
}
/** A short list; the page behind it holds the rest. */
function Panel({
  icon,
  tone,
  title,
  count,
  more,
  rows,
  empty,
  hint,
}: {
  icon: Icon;
  tone: Tone;
  title: string;
  count?: number;
  more?: string;
  rows: Row[];
  empty?: ReactNode;
  hint?: string;
}) {
  const { t } = useI18n();
  return (
    <section className="box">
      <div className="box-head">
        <BoxTitle icon={icon} tone={tone}>
          {title}
        </BoxTitle>
        {!!count && <span className="count">{count}</span>}
        {more && rows.length > 0 && (
          <Link className="link end" to={more} aria-label={`${t('seeAll')} · ${title}`}>
            {t('seeAll')}
            <ArrowRightIcon size={16} weight="bold" className="flip" aria-hidden />
          </Link>
        )}
      </div>
      {hint && <p className="muted panel-hint">{hint}</p>}
      {rows.length ? (
        <ul className="inner rows">
          {rows.map((r) => (
            <li key={r.id}>
              <Link to={r.to} className="brief-row">
                <Tile icon={r.icon} tone={r.tone} />
                <span>
                  {r.kind && <small className={`kicker tone-${r.tone}`}>{r.kind}</small>}
                  <b dir="auto">{r.title}</b>
                  <small>{r.meta}</small>
                </span>
              </Link>
            </li>
          ))}
        </ul>
      ) : (
        <p className="panel-empty">
          <CheckCircleIcon size={18} weight="bold" aria-hidden />
          {empty}
        </p>
      )}
    </section>
  );
}

function Folders({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, pick, waited } = i18n;
  const now = useNow();
  return (
    <Panel
      icon={SignatureIcon}
      tone="folders"
      title={t('briefFolders')}
      count={b.folders.length}
      more="/folders"
      empty={t('briefNothingToSign')}
      rows={b.folders.slice(0, 4).map((f) => ({
        id: f.id,
        to: `/folders?id=${f.id}`,
        icon: SignatureIcon,
        tone: f.priority === 'normal' ? 'muted' : priorityTone[f.priority],
        kind:
          f.priority === 'normal'
            ? undefined
            : t(f.priority === 'urgent' ? 'folderPriorityUrgent' : 'folderPriorityVeryUrgent'),
        title: f.subject,
        meta: `${pick(f.fromNameFr, f.fromNameAr)} · ${waited(f.receivedAt, now)}`,
      }))}
    />
  );
}

function ToDecide({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, waited } = i18n;
  const now = useNow();
  const rows: Row[] = [
    ...b.requests.slice(0, 4).map((r) => ({
      id: r.id,
      to: `/audiences?id=${r.id}`,
      icon: HandWavingIcon,
      tone: (r.urgent ? 'urgent' : 'info') as Tone,
      kind: t(r.kind === 'meeting' ? 'homeKindMeetingRequest' : 'homeKindAudience'),
      title: r.subject,
      meta: `${r.fromName} · ${waited(r.createdAt, now)}`,
    })),
    ...b.toValidate.slice(0, 3).map((i) => ({
      id: i.id,
      to: `/instructions?id=${i.id}`,
      icon: SealCheckIcon,
      tone: 'ok' as const,
      kind: t('briefToValidate'),
      title: instructionName(i, i18n),
      meta: i.toName,
    })),
    ...b.decisions.slice(0, 3).map(({ meeting, decision }) => ({
      id: decision.id,
      to: `/meetings?id=${meeting.id}`,
      icon: UsersThreeIcon,
      tone: 'accent' as const,
      kind: t('briefDecisionToAssign'),
      title: decision.text,
      meta: [decision.personName, meeting.title].filter(Boolean).join(' · '),
    })),
  ];
  return <Panel icon={HandWavingIcon} tone="people" title={t('briefToDecide')} count={b.toDecide} rows={rows} empty={t('briefDecideCount', { count: 0 })} />;
}

function FollowUp({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, hm } = i18n;
  const now = useNow();
  const days = (d: Date) => Math.round((startOfDay(now).getTime() - startOfDay(d).getTime()) / 86_400_000);
  return (
    <Panel
      icon={ClipboardTextIcon}
      tone="instructions"
      title={t('briefFollowUp')}
      count={b.late.length + b.dueToday.length}
      more="/instructions"
      empty={t('briefNothingLate')}
      rows={[
        ...b.late.slice(0, 4).map((i) => ({
          id: i.id,
          to: `/instructions?id=${i.id}`,
          icon: ClipboardTextIcon,
          tone: 'urgent' as const,
          kind: t('briefLateBy', { days: days(i.dueAt!) }),
          title: instructionName(i, i18n),
          meta: i.toName,
        })),
        ...b.dueToday.slice(0, 3).map((i) => ({
          id: i.id,
          to: `/instructions?id=${i.id}`,
          icon: ClipboardTextIcon,
          tone: 'accent' as const,
          kind: t('briefDueAt', { time: hm(i.dueAt!) }),
          title: instructionName(i, i18n),
          meta: i.toName,
        })),
      ]}
    />
  );
}

/** Feasts and national days to prepare a message for. */
function Coming() {
  const { t, longDay } = useI18n();
  const user = useUser();
  const title = useProtocolTitle();
  const away = useDaysAway();
  const events = protocolBetween(startOfDay(useNow()), 8, useSettings());
  if (!events.length) return null;
  const page = user.role === 'superAdmin' ? '/admin/protocol' : '/protocol';
  return (
    <Panel
      icon={CalendarStarIcon}
      tone="agenda"
      title={t('briefProtocol')}
      hint={t('briefProtocolHint')}
      more={page}
      rows={events.slice(0, 5).map(({ day, date }) => ({
        id: `${day.id}-${date.getTime()}`,
        to: page,
        icon: protocolIcon[day.kind],
        tone: protocolTone[day.kind],
        title: title(day),
        meta: `${away(date).label} · ${longDay(date)}`,
      }))}
    />
  );
}
