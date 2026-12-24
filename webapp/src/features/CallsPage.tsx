import { facts } from '../lib/facts';
import { HeadsetIcon, PhoneIcon, PhoneIncomingIcon, PhoneOutgoingIcon, PhoneSlashIcon, ClockIcon, KeypadIcon } from '../ui/icons';
import { useEffect, useState } from 'react';
import { useCallEngine } from '../app/calls';
import { useNow } from '../app/clock';
import { markCallsSeen, useCalls, useModules, usePeople } from '../app/data';
import { useUser } from '../app/session';
import { deskLine, isMissedBy, lineOf } from '../data/lines';
import type { VoiceCall } from '../data/models';
import { useI18n } from '../i18n';
import { addDays, sameDay } from '../lib/time';
import { SwipeRow, useKept } from '../ui/Swipe';
import { Empty, Loaded, Portrait, BoxTitle, Segmented } from '../ui/kit';
import { PageHeader } from '../ui/tools';
import { clockOf, useLines } from './calls';
import { Keypad } from './Keypad';

/** The cabinet's lines in one tap, and the calls of the week. */
export function CallsPage() {
  const { t } = useI18n();
  const user = useUser();
  const on = useModules();
  const { engine, state } = useCallEngine();
  const lines = useLines();
  const [tab, setTab] = useState<'calls' | 'keypad'>('calls');
  const people = usePeople().data ?? [];
  const all = useCalls();
  const kept = useKept();
  const live = { ...all, data: all.data && kept(all.data, clearCall) };
  const last = all.data?.[0]?.createdAt.getTime() ?? 0;
  // Opening the page reads the missed calls.
  useEffect(() => markCallsSeen(user.uid, last), [user.uid, last]);
  const head = (role: string) => people.find((p) => p.role === role)?.id;
  const quick = [
    head('minister'),
    on('sgOffice') && head('secretaryGeneral'),
    deskLine('minister'),
    on('sgOffice') && deskLine('sg'),
  ].filter((l): l is string => !!l && l !== lineOf(user));
  return (
    <>
      <PageHeader back title={t('navCalls')} subtitle={t('callsSubtitle')} />
      <div className="calls-tabs">
        <Segmented
          wide
          label={t('navCalls')}
          value={tab}
          onChange={setTab}
          options={[
            { value: 'calls', label: t('navCalls'), icon: PhoneIcon },
            { value: 'keypad', label: t('callKeypad'), icon: KeypadIcon },
          ]}
        />
      </div>
      {tab === 'keypad' ? (
        <Keypad />
      ) : (
        <>
          <section className="part">
            <div className="box-head">
              <BoxTitle icon={PhoneIcon} tone="people">
                {t('callsQuick')}
              </BoxTitle>
            </div>
            <div className="box contacts">
              <ul>
                {quick.map((line) => {
                  const l = lines(line, '');
                  return (
                    <li key={line} className="contact-row">
                      <button
                        type="button"
                        aria-label={facts([t('callAction'), l.name])}
                        aria-disabled={!!state}
                        onClick={() => void engine.start(line, l.name)}
                      >
                        <Portrait person={l.person} name={l.name} icon={HeadsetIcon} />
                        <span>
                          <b dir="auto">{l.name}</b>
                        </span>
                      </button>
                      <span className="call-round" aria-hidden>
                        <span>
                          <PhoneIcon size={18} weight="fill" />
                        </span>
                      </span>
                    </li>
                  );
                })}
              </ul>
            </div>
            <p className="muted panel-hint">{t('callsHint')}</p>
          </section>
          <section className="part">
            <div className="box-head">
              <BoxTitle icon={ClockIcon} tone="progress">
                {t('callsRecent')}
              </BoxTitle>
              <span className="count">{live.data?.length ?? 0}</span>
            </div>
            <div className="box">
              <Loaded live={live}>
                {(calls) =>
                  calls.length ? (
                    <ul className="inner rows">
                      {calls.map((c) => (
                        <CallRow key={c.id} call={c} />
                      ))}
                    </ul>
                  ) : (
                    <Empty icon={PhoneIcon}>{t('callsEmpty')}</Empty>
                  )
                }
              </Loaded>
            </div>
          </section>
        </>
      )}
    </>
  );
}

const clearCall = (c: VoiceCall) => ({ kind: 'call' as const, id: c.id, at: c.createdAt });

function CallRow({ call: c }: { call: VoiceCall }) {
  const { t, hm, longDay } = useI18n();
  const user = useUser();
  const now = useNow();
  const { engine, state } = useCallEngine();
  const incoming = c.toLine === lineOf(user);
  const line = incoming ? c.fromLine : c.toLine;
  const other = useLines()(line, incoming ? c.fromName : c.toName);
  const missed = isMissedBy(c, user);
  const I = missed ? PhoneSlashIcon : incoming ? PhoneIncomingIcon : PhoneOutgoingIcon;
  const day = sameDay(c.createdAt, now)
    ? t('today')
    : sameDay(c.createdAt, addDays(now, -1))
      ? t('webYesterday')
      : longDay(c.createdAt);
  const talked = c.answeredAt && c.endedAt ? clockOf(c.endedAt.getTime() - c.answeredAt.getTime()) : null;
  return (
    <SwipeRow as="li" className="call-row" clear={clearCall(c)}>
      <Portrait person={other.person} name={other.name} icon={other.person ? undefined : HeadsetIcon} />
      <div>
        <b dir="auto" className={missed ? 'tone-urgent' : undefined}>
          {other.name}
        </b>
        <small>
          <I size={15} className={missed ? 'tone-urgent' : undefined} aria-hidden />
          {facts([
            t(missed ? 'callMissedShort' : incoming ? 'callIncomingShort' : 'callOutgoing'),
            `${day} ${hm(c.createdAt)}`,
            talked,
          ])}
        </small>
      </div>
      <button
        type="button"
        className="call-round"
        aria-label={facts([t('callBack'), other.name])}
        title={t('callBack')}
        aria-disabled={!!state}
        onClick={() => void engine.start(line, other.name)}
      >
        <span>
          <PhoneIcon size={18} weight="fill" aria-hidden />
        </span>
      </button>
    </SwipeRow>
  );
}
