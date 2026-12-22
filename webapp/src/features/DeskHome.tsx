import {
  ArrowRightIcon,
  CalendarBlankIcon,
  CaretRightIcon,
  ClipboardTextIcon,
  CouchIcon,
  HandWavingIcon,
  MegaphoneSimpleIcon,
  SignatureIcon,
  SunHorizonIcon,
} from '@phosphor-icons/react';
import { Link } from 'react-router';
import { useNow } from '../app/clock';
import {
  useAudiences,
  useInstructions,
  useModules,
  useSummons,
  useVisitorCategories,
  useVisits,
  useWaitingFolders,
} from '../app/data';
import { type Page, usePages } from '../app/pages';
import { useSession, useUser } from '../app/session';
import { type Instruction, isInstructionLate, isInstructionOpen, isSummonOpen } from '../data/models';
import { useI18n } from '../i18n';
import { initialsOf } from '../lib/names';
import { addDays, mondayOf, sameDay } from '../lib/time';
import { FigureTile, Ring, WeekBars } from '../ui/figures';
import { BoxTitle, Empty, Loaded, Tile } from '../ui/kit';
import { lookOf } from './events';
import { Hello, useProgramme } from './home';

const quick: Record<string, string> = {
  '/agenda': 'quickAgendaBody',
  '/visitors': 'quickVisitorsBody',
  '/audiences': 'quickAudiencesBody',
  '/folders': 'foldersSubtitle',
  '/summons': 'quickSummonsBody',
  '/instructions': 'quickInstructionsBody',
  '/meetings': 'meetingsSubtitle',
  '/directory': 'quickDirectoryBody',
};

/** The secretariat's day: the programme, then one box for each subject. */
export function DeskHome() {
  const { t } = useI18n();
  const user = useUser();
  const on = useModules();
  const pages = usePages().filter((p) => quick[p.path]);
  const requests = (useAudiences().data ?? []).filter((r) => r.status === 'pending');
  const calls = (useSummons().data ?? []).filter(isSummonOpen).length;
  const urgent = requests.filter((r) => r.urgent).length;
  return (
    <>
      <Hello name={user.displayName} />
      <div className="desk">
        <Programme />
        <div className="tiles two">
          <Waiting />
          {on('folders') && <ToSign />}
          {on('instructions') && <Orders />}
          {on('audiences') && (
            <FigureTile icon={HandWavingIcon} tone="people" label={t('navAudiences')} value={requests.length} to="/audiences">
              <small>{urgent ? t('webUrgentOf', { count: urgent }) : t('statPendingAudiences')}</small>
            </FigureTile>
          )}
          <FigureTile icon={MegaphoneSimpleIcon} tone="progress" label={t('navSummons')} value={calls} to="/summons">
            <small>{t('openSummons')}</small>
          </FigureTile>
        </div>
      </div>
      <section className="box quick-box">
        <div className="box-head">
          <h2 className="box-title">{t('quickAccess')}</h2>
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

function Waiting() {
  const { t } = useI18n();
  const waiting = (useVisits().data ?? []).filter((v) => v.status === 'waiting');
  return (
    <FigureTile
      icon={CouchIcon}
      tone="waiting"
      label={t('navVisitorsShort')}
      value={waiting.length}
      unit={t('webVisitorsWord', { count: waiting.length })}
      to="/visitors"
    >
      {waiting.length > 0 && (
        <span className="initials" aria-hidden>
          {waiting.slice(0, 4).map((v) => (
            <span key={v.id} className="avatar">
              {initialsOf(v.visitorName)}
            </span>
          ))}
        </span>
      )}
    </FigureTile>
  );
}

function ToSign() {
  const { t } = useI18n();
  const folders = useWaitingFolders();
  const urgent = folders.filter((f) => f.priority !== 'normal').length;
  return (
    <FigureTile
      icon={SignatureIcon}
      tone="folders"
      label={t('homeToSign')}
      value={folders.length}
      side={<Ring part={folders.length ? urgent / folders.length : 0} tone="folders" />}
      to="/folders"
    >
      <small>{t('webUrgentOf', { count: urgent })}</small>
    </FigureTile>
  );
}

/** The instructions that count: how many are done, and what this week expects. */
function Orders() {
  const { t, longDay, dayMark } = useI18n();
  const now = useNow();
  const all = (useInstructions().data ?? []).filter((i) => i.status !== 'cancelled');
  const isDone = (i: Instruction) => !isInstructionOpen(i);
  const monday = mondayOf(now);
  const days = Array.from({ length: 7 }, (_, n) => {
    const day = addDays(monday, n);
    const due = all.filter((i) => i.dueAt && sameDay(i.dueAt, day));
    const done = due.filter(isDone).length;
    return {
      letter: dayMark(day),
      label: t('webDueDay', { day: longDay(day), done, total: due.length }),
      done,
      total: due.length,
    };
  });
  return (
    <FigureTile
      icon={ClipboardTextIcon}
      tone="instructions"
      label={t('navInstructions')}
      value={all.filter(isDone).length}
      unit={t('webDoneOf', { total: all.length })}
      to="/instructions"
      end={<WeekBars label={t('webDueWeek')} days={days} tone="instructions" />}
    >
      <small>
        {t('webInsDetail', {
          late: all.filter((i) => isInstructionLate(i, now)).length,
          validate: all.filter((i) => i.status === 'done').length,
        })}
      </small>
    </FigureTile>
  );
}

function Programme() {
  const i18n = useI18n();
  const { t, hm, duration } = i18n;
  const cats = useVisitorCategories().byId;
  const { live, ahead, isNow } = useProgramme();
  return (
    <section className="box">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {t('upNext')}
        </BoxTitle>
        <Link className="link end" to="/agenda">
          {t('seeAll')}
          <ArrowRightIcon size={16} weight="bold" className="flip" aria-hidden />
        </Link>
      </div>
      <Loaded live={live}>
        {() =>
          ahead.length ? (
            <ul className="inner rows day-list">
              {ahead.slice(0, 6).map((a) => {
                const look = lookOf(a, cats.get(a.categoryId), i18n);
                const on = isNow(a);
                return (
                  <li key={a.id}>
                    <Link to={`/agenda?id=${a.id}`} className={`day-row tone-${look.tone} ${on ? 'live' : ''}`}>
                      <time dateTime={a.start.toISOString()}>{hm(a.start)}</time>
                      <span>
                        <b dir="auto">{a.visitorName}</b>
                        <small>
                          {[look.name, on ? t('statusNow') : duration(a.minutes), a.organisation].filter(Boolean).join(' · ')}
                          {a.urgent && <b className="tone-urgent">{t('urgentPill')}</b>}
                        </small>
                      </span>
                    </Link>
                  </li>
                );
              })}
            </ul>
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
  const { office } = useSession();
  const head = t(office === 'sg' ? 'headSg' : 'headMinister');
  return (
    <Link className="inner" to={page.path}>
      <Tile icon={page.icon} tone={page.tone} />
      <div>
        <b>{t(page.label)}</b>
        <small>{t(quick[page.path], { head })}</small>
      </div>
      <CaretRightIcon size={18} weight="bold" className="flip" aria-hidden />
    </Link>
  );
}
