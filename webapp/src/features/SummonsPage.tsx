import { CheckIcon, DeskIcon, MegaphoneSimpleIcon, ClockIcon } from '../ui/icons';
import { useNavigate } from 'react-router';
import { useNow } from '../app/clock';
import { usePeople, usePresence, useSummons } from '../app/data';
import { useSession } from '../app/session';
import { useHead } from '../app/words';
import { isSummonOpen, type Summon } from '../data/models';
import { useI18n } from '../i18n';
import { Button, Empty, Loaded, Portrait, Tile, useAct, BoxTitle } from '../ui/kit';
import { SwipeRow, useKept } from '../ui/Swipe';
import { PageHeader } from '../ui/tools';
import { SummonStatusPill, UrgencyPill } from './summons';

/** Who was called to the office today, and what they answered, live. */
export function SummonsPage() {
  const { t } = useI18n();
  const go = useNavigate();
  const live = useSummons();
  return (
    <>
      <PageHeader
        title={t('summonsTitle')}
        subtitle={t('summonsSubtitle', { head: useHead() })}
        action={{
          icon: MegaphoneSimpleIcon,
          label: t('summon'),
          onClick: () => void go('/directory'),
        }}
      />
      <Loaded live={live}>{(all) => <Board all={all ?? []} />}</Loaded>
    </>
  );
}

function Board({ all }: { all: Summon[] }) {
  const { t } = useI18n();
  const open = all.filter(isSummonOpen);
  const past = useKept()(
    all.filter((s) => !isSummonOpen(s)),
    clearSummon,
  );
  return (
    <>
      <section className="part">
        <div className="box-head">
          <BoxTitle icon={MegaphoneSimpleIcon} tone="progress">
            {t('openSummons')}
          </BoxTitle>
          <span className="count">{open.length}</span>
        </div>
        <div className="box">
          {open.length ? (
            <div className="queue">
              {open.map((s, i) => (
                <Open key={s.id} summon={s} first={i === 0} />
              ))}
            </div>
          ) : (
            <Empty icon={MegaphoneSimpleIcon} hint={t('summonFromDirectory')}>
              {t('noSummons')}
            </Empty>
          )}
        </div>
      </section>
      {past.length > 0 && (
        <section className="part">
          <div className="box-head">
            <BoxTitle icon={ClockIcon} tone="muted">
              {t('pastSummons')}
            </BoxTitle>
            <span className="count">{past.length}</span>
          </div>
          <div className="box">
            <div className="inner rows">
              {past.map((s) => (
                <Past key={s.id} summon={s} />
              ))}
            </div>
          </div>
        </section>
      )}
    </>
  );
}

function Open({ summon: s, first }: { summon: Summon; first: boolean }) {
  const { t, pick, hm, waited } = useI18n();
  const { api } = useSession();
  const now = useNow();
  const act = useAct();
  const person = usePeople().data?.find((p) => p.id === s.toPersonId);
  const presence = usePresence()[s.toPersonId];
  return (
    <article className={`summon ${first ? 'focus-card' : 'inner'}`}>
      {s.toDesk ? <Tile icon={DeskIcon} big /> : <Portrait person={person} name={s.toName} presence={presence} />}
      <div className="who">
        <h3 dir="auto">{s.toName}</h3>
        {person && <p className="org">{pick(person.titleFr, person.titleAr)}</p>}
        <p className="chips">
          <UrgencyPill urgency={s.urgency} />
          <SummonStatusPill summon={s} />
        </p>
        <p className="why">
          {t('sentAt', { time: hm(s.createdAt) })} · {waited(s.createdAt, now)}
        </p>
        {s.note && (
          <p className="quote" dir="auto">
            {s.note}
          </p>
        )}
      </div>
      <div className="acts">
        <Button icon={CheckIcon} onClick={() => void act(() => api.summonArrived(s))}>
          {t('markArrived')}
        </Button>
        <Button kind="ghost" onClick={() => void act(() => api.withdrawSummon(s))}>
          {t('withdrawSummon')}
        </Button>
      </div>
    </article>
  );
}

export const clearSummon = (s: Summon) => ({ kind: 'summon' as const, id: s.id, at: s.createdAt });

function Past({ summon: s }: { summon: Summon }) {
  const { hm } = useI18n();
  const person = usePeople().data?.find((p) => p.id === s.toPersonId);
  return (
    <SwipeRow className="received" clear={clearSummon(s)}>
      {s.toDesk ? <Tile icon={DeskIcon} /> : <Portrait person={person} name={s.toName} />}
      <b className="clip" dir="auto">
        {s.toName}
      </b>
      <time className="end">{hm(s.createdAt)}</time>
      <SummonStatusPill summon={s} />
    </SwipeRow>
  );
}
