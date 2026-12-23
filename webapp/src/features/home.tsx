import { facts } from '../lib/facts';
import { CheckCircleIcon, CheckIcon, MoonStarsIcon, ProhibitIcon, SealCheckIcon, SignInIcon, SunIcon, UsersFourIcon } from '../ui/icons';
import type { Icon } from '../ui/glyph';
import type { ReactNode } from 'react';
import { Link } from 'react-router';
import { useNow } from '../app/clock';
import { useAvailable, useMeetings, useTodayAppointments, useVisits, useVisitorCategories } from '../app/data';
import { useSession, useUser } from '../app/session';
import { type Appointment, endOf, type Visit } from '../data/models';
import { canManageAgenda, isPrincipal } from '../data/roles';
import { type I18n, useI18n } from '../i18n';
import { useMedia } from '../lib/media';
import { addMinutes, sameDay } from '../lib/time';
import { Button, categoryIcon, Tile, type Tone, useAct } from '../ui/kit';
import { Shrunk } from '../ui/WholeRows';
import { Bell, LookButton, useHijri, usePageTitle } from '../ui/tools';
import { lookOf } from './events';
import { UserMenu } from './UserMenu';

export const greeting = ({ t }: I18n, now: Date) => t(now.getHours() < 18 ? 'goodMorning' : 'goodEvening');

/** The date, who is greeted, the live clock and the tools. */
export function Hello({ principal, name, extra }: { principal?: boolean; name: string; extra?: ReactNode }) {
  const i18n = useI18n();
  const { t, ar, dayWords, fullDay, hm } = i18n;
  const phone = useMedia('(max-width: 599px)');
  const now = useNow();
  const hijri = useHijri()(now);
  const hi = greeting(i18n, now);
  usePageTitle(t(principal ? 'navNow' : 'navHome'));
  return (
    <header className={`head hello ${principal ? 'principal' : ''}`}>
      <div className="head-text">
        <p className="date">
          <span>{phone || principal ? dayWords(now) : fullDay(now)}</span>
          {hijri && (
            <>
              <i aria-hidden> · </i>
              <span>{hijri}</span>
            </>
          )}
        </p>
        <h1>
          {principal && !phone ? (
            <>
              <span className="soft">{hi}</span> {name}
            </>
          ) : (
            `${hi}${ar ? '،' : ','} ${name}`
          )}
        </h1>
        <Availability />
      </div>
      <div className="side-tools">
        <div className="tools">
          {extra}
          <HeaderTools />
          <UserMenu />
        </div>
        <p className="clock" aria-hidden>
          <time>{hm(now)}</time>
        </p>
      </div>
    </header>
  );
}

/** The look and the notices, in one capsule. */
export const HeaderTools = () => (
  <div className="capsule">
    <LookButton />
    <Bell />
  </div>
);

/** Only the head of the office changes it; the others read it. */
export function Availability() {
  const { t } = useI18n();
  const { api, office } = useSession();
  const user = useUser();
  const act = useAct();
  const on = useAvailable();
  const word = t(on ? 'ministerAvailable' : 'ministerUnavailable');
  const I = on ? CheckIcon : ProhibitIcon;
  const cls = `avail ${on ? '' : 'off'}`;
  if (!isPrincipal(user.role)) {
    return (
      <span className={cls}>
        <i aria-hidden>
          <I />
        </i>
        {word}
      </span>
    );
  }
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      aria-label={t('ministerAvailable')}
      title={t('availabilityHint')}
      className={cls}
      onClick={() => void act(() => api.setAvailable(office, !on))}
    >
      <i aria-hidden>
        <I />
      </i>
      {word}
      <span className="switch" />
    </button>
  );
}

/** Today's appointments that still count, in order. */
export function useProgramme() {
  const live = useTodayAppointments();
  const now = useNow();
  const all = (live.data ?? []).filter((a) => a.status !== 'cancelled');
  return {
    live,
    all,
    ahead: all.filter((a) => a.status === 'scheduled' && endOf(a) > now),
    isNow: (a: Appointment) => a.status === 'scheduled' && a.start <= now && now < endOf(a),
  };
}

/** Today's appointments and meetings, in order. */
export function useDayRows() {
  const i18n = useI18n();
  const { t } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const { live, all, isNow } = useProgramme();
  const meetings = (useMeetings().data ?? []).filter((m) => !m.cancelled && sameDay(m.start, now));
  const rows = [
    ...all.map((a) => {
      const look = lookOf(a, cats.get(a.categoryId), i18n);
      return {
        id: a.id,
        meeting: false,
        start: a.start,
        end: endOf(a),
        title: a.visitorName,
        icon: look.icon,
        kind: look.name,
        tone: look.tone,
        urgent: !!a.urgent,
        live: isNow(a),
        past: a.status === 'done' || endOf(a) <= now,
      };
    }),
    ...meetings.map((m) => {
      const end = addMinutes(m.start, m.minutes);
      return {
        id: m.id,
        meeting: true,
        start: m.start,
        end,
        title: m.title,
        icon: UsersFourIcon,
        kind: m.location || t('homeMeeting'),
        tone: 'info' as const,
        urgent: !!m.urgent,
        live: m.start <= now && now < end,
        past: end <= now,
      };
    }),
  ].sort((a, b) => a.start.getTime() - b.start.getTime());
  return { live, rows };
}
export type DayRow = ReturnType<typeof useDayRows>['rows'][number];

/** What a line of the day says: the hour, who, and what for. */
export function DayRowFace({ row: r }: { row: DayRow }) {
  const { t, hm, range } = useI18n();
  return (
    <>
      <time dateTime={r.start.toISOString()}>{hm(r.start)}</time>
      <span>
        <b dir="auto">{r.title}</b>
        <small>
          <r.icon size={14} aria-hidden />
          {facts([range(r.start, r.end), r.kind])}
          {r.urgent && <b className="tone-urgent">{t('urgentPill')}</b>}
        </small>
      </span>
    </>
  );
}
export const dayRowClass = (r: DayRow) => `day-row tone-${r.tone} ${r.live ? 'live' : r.past ? 'past' : ''}`;

/**
 * The one thing that matters this minute. [fill]: on the big screen, who it is
 * in letters one reads from the desk, the action at the bottom.
 */
export function NowCard({ fill }: { fill?: boolean }) {
  const i18n = useI18n();
  const { t, pick, duration, waited, hm } = i18n;
  const { api } = useSession();
  const user = useUser();
  const act = useAct();
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const visits = useVisits().data ?? [];
  const { ahead } = useProgramme();
  const inside = visits.filter((v) => v.status === 'withHost');
  const waiting = visits.filter((v) => v.status === 'waiting');
  const next = ahead[0];

  const card = (
    kicker: string,
    since: string | null,
    title: string,
    detail: string,
    icon: Parameters<typeof Tile>[0]['icon'],
    tone: Tone,
    action?: ReactNode,
    calm?: Tone,
  ) =>
    fill ? (
      <div className={`bx-now tone-${tone}`}>
        <p className="bx-now-top">
          <Tile icon={icon} tone={calm ?? tone} filled={!!calm} />
          <b>{facts([kicker, since])}</b>
        </p>
        <div className="bx-now-foot">
          <Shrunk>
            <h2 dir="auto">{title}</h2>
            {detail && <p>{detail}</p>}
          </Shrunk>
          {action}
        </div>
      </div>
    ) : (
      <section className={`box pad now ${calm ? 'calm' : ''}`} aria-label={t('now')}>
        <Tile icon={icon} tone={calm ?? tone} filled={!!calm} big />
        <div className="now-text">
          {!calm && (
            <p className={`now-state tone-${tone}`}>
              {kicker}
              {since && <span className="muted"> · {since}</span>}
            </p>
          )}
          <h2 dir="auto">{title}</h2>
          <p>{detail}</p>
        </div>
        {action}
      </section>
    );
  const about = (v: Pick<Visit, 'categoryId' | 'categoryDetail' | 'organisation'>) => {
    const c = cats.get(v.categoryId);
    return facts([v.categoryDetail || (c && pick(c.nameFr, c.nameAr)), v.organisation]);
  };

  if (inside.length) {
    return card(
      t('homeInAudience'),
      waited(inside[0].admittedAt ?? now, now),
      facts(inside.map((v) => v.visitorName)),
      about(inside[0]),
      categoryIcon(cats.get(inside[0].categoryId)),
      'accent',
      <Button
        kind="outline"
        icon={CheckCircleIcon}
        onClick={() =>
          void act(async () => {
            for (const v of inside) await api.finish(v);
          })
        }
      >
        {t('finishVisit')}
      </Button>,
    );
  }
  if (waiting.length) {
    const v = waiting[0];
    return card(
      t('homeNextVisitor'),
      waited(v.arrivedAt, now),
      v.visitorName,
      about(v),
      categoryIcon(cats.get(v.categoryId)),
      'accent',
      <Button icon={SignInIcon} flip onClick={() => void act(() => api.admit(v))}>
        {t('admit')}
      </Button>,
    );
  }
  if (next && next.start.getTime() - now.getTime() <= 90 * 60_000) {
    const look = lookOf(next, cats.get(next.categoryId), i18n);
    return card(
      t('homeNextAppointment'),
      next.start > now
        ? t('homeNextIn', {
            time: duration((next.start.getTime() - now.getTime()) / 60_000),
          })
        : t('statusNow'),
      next.visitorName,
      facts([look.name, next.organisation || next.location]),
      look.icon,
      look.tone,
      canManageAgenda(user.role) && (
        <Link className="btn outline" to={`/agenda?id=${next.id}`}>
          {t('notifOpen')}
        </Link>
      ),
    );
  }
  // The sun while something is still to come, then the day is done, then the evening.
  const [calmIcon, calm]: [Icon, Tone] = next
    ? [SunIcon, 'instructions']
    : now.getHours() >= 18
      ? [MoonStarsIcon, 'folders']
      : [SealCheckIcon, 'ok'];
  return card(
    t('now'),
    null,
    t('homeCalmTitle'),
    next ? t('homeCalmNext', { what: next.visitorName, time: hm(next.start) }) : t('homeCalmFree'),
    calmIcon,
    'muted',
    undefined,
    calm,
  );
}
