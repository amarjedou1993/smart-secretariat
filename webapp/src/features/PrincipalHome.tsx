import { CaretRightIcon, SunHorizonIcon, CheckCircleIcon, CalendarBlankIcon, SquaresFourIcon } from '../ui/icons';
import { Link } from 'react-router';
import { useBigScreen } from '../app/board';
import { useSession } from '../app/session';
import { useI18n } from '../i18n';
import { Empty, Loaded, BoxTitle } from '../ui/kit';
import { BringIn } from './BringIn';
import { DecideList, DecideMore, useDecideItems } from './Decide';
import { DayRowFace, dayRowClass, Hello, NowCard, useDayRows } from './home';
import { BoardPage } from './office/BoardPage';
import { VoiceCard } from './VoiceCard';

const shownItems = 5;

/** The usual home, or the big screen of the office where it was chosen. */
export const PrincipalHome = () => (useBigScreen().on ? <BoardPage /> : <UsualHome />);

/** What is happening now, what waits for a decision, the day ahead. */
function UsualHome() {
  const big = useBigScreen();
  const { t } = useI18n();
  const { office } = useSession();
  const items = useDecideItems();
  const more = items.length - shownItems;
  return (
    <>
      <Hello
        principal
        name={t(office === 'sg' ? 'sgAddress' : 'ministerAddress')}
        extra={
          big.offered && (
            <button type="button" className="link big-link" title={t('bigScreenHint')} onClick={() => big.set(true)}>
              <SquaresFourIcon size={18} aria-hidden />
              {t('bigScreen')}
            </button>
          )
        }
      />
      <NowCard />
      <VoiceCard />
      <BringIn />
      <div className="cols" style={{ marginBlockStart: 'var(--gap)' }}>
        <section className="part">
          <div className="box-head">
            <BoxTitle icon={CheckCircleIcon} tone="instructions">
              {[t('homeDecide'), items.length].filter(Boolean).join(' · ')}
            </BoxTitle>
          </div>
          <div className="box">
            <DecideList items={items.slice(0, shownItems)} />
            {more > 0 && <DecideMore count={more} />}
          </div>
        </section>
        <Today />
      </div>
    </>
  );
}

function Today() {
  const { t } = useI18n();
  const { live, rows } = useDayRows();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {[t('homeToday'), rows.length].filter(Boolean).join(' · ')}
        </BoxTitle>
        <Link className="link end" to="/agenda">
          {t('seeAll')}
          <CaretRightIcon size={14} className="flip" aria-hidden />
        </Link>
      </div>
      <div className="box">
        <Loaded live={live}>
          {() =>
            rows.length ? (
              <ul className="inner rows day-list dots-line">
                {rows.map((r) => (
                  <li key={r.id}>
                    <Link className={dayRowClass(r)} to={r.meeting ? '/agenda' : `/agenda?id=${r.id}`}>
                      <DayRowFace row={r} />
                    </Link>
                  </li>
                ))}
              </ul>
            ) : (
              <Empty icon={SunHorizonIcon}>{t('homeTodayEmpty')}</Empty>
            )
          }
        </Loaded>
      </div>
    </section>
  );
}
