import {
  ArrowRightIcon,
  CalendarBlankIcon,
  CaretRightIcon,
  ClockIcon,
  CouchIcon,
  HandWavingIcon,
  type Icon,
  SignatureIcon,
  SunHorizonIcon,
} from '@phosphor-icons/react';
import { Link } from 'react-router';
import {
  useAudiences,
  useInstructions,
  useModules,
  useVisitorCategories,
  useVisits,
  useWaitingFolders,
} from '../app/data';
import { type Page, usePages } from '../app/pages';
import { useUser } from '../app/session';
import type { InstructionStatus } from '../data/models';
import { useI18n } from '../i18n';
import { CategoryPill, Empty, Loaded, Tile, type Tone } from '../ui/kit';
import { Hello, useProgramme } from './home';

const openStatuses: InstructionStatus[] = ['sent', 'acknowledged', 'inProgress', 'blocked'];

const quick: Record<string, [string, Tone]> = {
  '/agenda': ['quickAgendaBody', 'muted'],
  '/visitors': ['quickVisitorsBody', 'muted'],
  '/audiences': ['quickAudiencesBody', 'info'],
  '/folders': ['foldersSubtitle', 'accent'],
  '/directory': ['quickDirectoryBody', 'ok'],
};

/** The secretariat's day: five numbers, then the programme. */
export function DeskHome() {
  const { t } = useI18n();
  const user = useUser();
  const on = useModules();
  const pages = usePages().filter((p) => quick[p.path]);
  const { all } = useProgramme();
  const waiting = (useVisits().data ?? []).filter((v) => v.status === 'waiting').length;
  const requests = (useAudiences().data ?? []).filter((r) => r.status === 'pending').length;
  const folders = useWaitingFolders().length;
  const instructions = (useInstructions().data ?? []).filter((i) => openStatuses.includes(i.status)).length;
  return (
    <>
      <Hello name={user.displayName} />
      <section className="box stats" aria-label={t('today')}>
        <Stat icon={CalendarBlankIcon} n={all.length} label="statAppointmentsToday" to="/agenda" />
        <Stat icon={CouchIcon} n={waiting} label="statWaiting" to="/visitors" />
        {on('audiences') && <Stat icon={HandWavingIcon} n={requests} label="statPendingAudiences" to="/audiences" />}
        {on('folders') && <Stat icon={SignatureIcon} n={folders} label="homeToSign" to="/folders" />}
        {on('instructions') && <Stat icon={ClockIcon} n={instructions} label="statOpenInstructions" />}
      </section>
      <Programme />
      <section className="box">
        <div className="box-head">
          <h2>{t('quickAccess')}</h2>
        </div>
        <div className="quick">
          {pages.map((p) => (
            <Quick key={p.path} page={p} />
          ))}
        </div>
      </section>
    </>
  );
}

function Stat({ icon: I, n, label, to }: { icon: Icon; n: number; label: string; to?: string }) {
  const { t } = useI18n();
  const inside = (
    <>
      <I size={22} weight="bold" aria-hidden />
      <strong>{n}</strong>
      <span>{t(label)}</span>
    </>
  );
  return to ? (
    <Link className="inner stat" to={to}>
      {inside}
    </Link>
  ) : (
    <div className="inner stat">{inside}</div>
  );
}

function Programme() {
  const { t, hm, duration } = useI18n();
  const cats = useVisitorCategories().byId;
  const { live, ahead } = useProgramme();
  return (
    <section className="box">
      <div className="box-head">
        <h2>{t('upNext')}</h2>
        <Link className="link end" to="/agenda">
          {t('seeAll')}
          <ArrowRightIcon size={16} weight="bold" className="flip" aria-hidden />
        </Link>
      </div>
      <Loaded live={live}>
        {() =>
          ahead.length ? (
            <div className="slots">
              {ahead.slice(0, 3).map((a, i) => {
                const focus = i === 0;
                return (
                  <Link
                    key={a.id}
                    to={`/agenda?id=${a.id}`}
                    className={`slot ${focus ? 'focus-card' : 'inner'}`}
                  >
                    <span className="when">
                      <time dateTime={a.start.toISOString()}>{hm(a.start)}</time>
                      <small>{duration(a.minutes)}</small>
                    </span>
                    <b className="clip" dir="auto">
                      {a.visitorName}
                    </b>
                    <span className="org clip" dir="auto">
                      {a.organisation ?? a.subject}
                    </span>
                    <CategoryPill category={cats.get(a.categoryId)} gold={focus} />
                  </Link>
                );
              })}
            </div>
          ) : (
            <Empty icon={SunHorizonIcon}>{t('noMoreToday')}</Empty>
          )
        }
      </Loaded>
    </section>
  );
}

function Quick({ page }: { page: Page }) {
  const { t } = useI18n();
  const [body, tone] = quick[page.path];
  return (
    <Link className="inner" to={page.path}>
      <Tile icon={page.icon} tone={tone} />
      <div>
        <b>{t(page.label)}</b>
        <small>{t(body)}</small>
      </div>
      <CaretRightIcon size={18} weight="bold" className="flip" aria-hidden />
    </Link>
  );
}
