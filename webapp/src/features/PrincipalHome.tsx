import { ArrowRightIcon, SunHorizonIcon, UsersThreeIcon } from '@phosphor-icons/react';
import { Link } from 'react-router';
import { useNow } from '../app/clock';
import { useMeetings, useVisitorCategories } from '../app/data';
import { useSession } from '../app/session';
import { endOf } from '../data/models';
import { useI18n } from '../i18n';
import { addMinutes, sameDay } from '../lib/time';
import { categoryIcon, Empty, Loaded } from '../ui/kit';
import { DecideList, DecideMore, useDecideItems } from './Decide';
import { Hello, NowCard, useProgramme } from './home';

const shownItems = 5;

/** What is happening now, what waits for a decision, the day ahead. */
export function PrincipalHome() {
  const { t } = useI18n();
  const { office } = useSession();
  const items = useDecideItems();
  const more = items.length - shownItems;
  return (
    <>
      <Hello principal name={t(office === 'sg' ? 'sgAddress' : 'ministerAddress')} />
      <NowCard />
      <div className="cols" style={{ marginBlockStart: 'var(--gap)' }}>
        <section className="box">
          <div className="box-head">
            <h2>{t('homeDecide')}</h2>
            {items.length > 0 && <span className="count">{items.length}</span>}
          </div>
          <DecideList items={items.slice(0, shownItems)} />
          {more > 0 && <DecideMore count={more} />}
        </section>
        <Today />
      </div>
    </>
  );
}

function Today() {
  const { t, pick, hm, range } = useI18n();
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const { live, all, isNow } = useProgramme();
  const meetings = (useMeetings().data ?? []).filter((m) => !m.cancelled && sameDay(m.start, now));
  const rows = [
    ...all.map((a) => {
      const c = cats.get(a.categoryId);
      return {
        id: a.id,
        to: `/agenda?id=${a.id}`,
        start: a.start,
        end: endOf(a),
        title: a.visitorName,
        icon: categoryIcon(c),
        kind: c ? pick(c.nameFr, c.nameAr) : '',
        live: isNow(a),
        past: a.status === 'done' || endOf(a) <= now,
      };
    }),
    ...meetings.map((m) => {
      const end = addMinutes(m.start, m.minutes);
      return {
        id: m.id,
        to: '/agenda',
        start: m.start,
        end,
        title: m.title,
        icon: UsersThreeIcon,
        kind: t('homeMeeting'),
        live: m.start <= now && now < end,
        past: end <= now,
      };
    }),
  ].sort((a, b) => a.start.getTime() - b.start.getTime());
  return (
    <section className="box">
      <div className="box-head">
        <h2>{t('homeToday')}</h2>
        {rows.length > 0 && <span className="count">{rows.length}</span>}
        <Link className="link end" to="/agenda">
          {t('seeAll')}
          <ArrowRightIcon size={16} weight="bold" className="flip" aria-hidden />
        </Link>
      </div>
      <Loaded live={live}>
        {() =>
          rows.length ? (
            <ul className="inner rows day-list">
              {rows.map((r) => (
                <li key={r.id}>
                  <Link className={`day-row ${r.live ? 'live' : r.past ? 'past' : ''}`} to={r.to}>
                    <time dateTime={r.start.toISOString()}>{hm(r.start)}</time>
                    <span>
                      <b dir="auto">{r.title}</b>
                      <small>
                        <r.icon size={14} weight="bold" aria-hidden />
                        {[r.live ? t('statusNow') : r.kind, range(r.start, r.end)].join(' · ')}
                      </small>
                    </span>
                  </Link>
                </li>
              ))}
            </ul>
          ) : (
            <Empty icon={SunHorizonIcon}>{t('homeTodayEmpty')}</Empty>
          )
        }
      </Loaded>
    </section>
  );
}
