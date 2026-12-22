import { BellRingingIcon, DeskIcon, MicrophoneIcon, XIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useModules, usePresence, useSummons } from '../app/data';
import { useCallTargets } from '../app/entrusted';
import { useSession } from '../app/session';
import { isSummonOpen, type Person } from '../data/models';
import { useI18n } from '../i18n';
import { Portrait, Tile, useAct, BoxTitle } from '../ui/kit';
import { NewInstruction } from './instructions';
import { summonState } from './summons';

/**
 * « Faire venir »: the head of the office calls their secretariat, the SG or
 * the Directeur de Cabinet with one tap, no form. The button then shows the
 * answer, and takes the call back. The spoken instruction is beside it.
 */
export function BringIn() {
  const { t } = useI18n();
  const targets = useCallTargets();
  const spoken = useModules()('instructions');
  const [speaking, setSpeaking] = useState(false);
  if (!targets.length) return null;
  return (
    <section className="box bring">
      <div className="box-head">
        <BoxTitle icon={BellRingingIcon} tone="progress">{t('bringIn')}</BoxTitle>
        {spoken && (
          <button type="button" className="link end" onClick={() => setSpeaking(true)}>
            <MicrophoneIcon size={18} weight="bold" aria-hidden />
            {t('voiceInstruction')}
          </button>
        )}
      </div>
      <ul style={{ '--n': targets.length } as React.CSSProperties}>
        {targets.map((p) => (
          <Target key={p?.id ?? 'desk'} person={p} />
        ))}
      </ul>
      {speaking && <NewInstruction spoken onClose={() => setSpeaking(false)} />}
    </section>
  );
}

function Target({ person: p }: { person: Person | null }) {
  const { t, pick } = useI18n();
  const { api, office } = useSession();
  const act = useAct();
  const presence = usePresence();
  const [sending, setSending] = useState(false);
  // Who it is matters more than their name: the function leads.
  const title = p ? pick(p.titleFr, p.titleAr) : t('bringInDesk');
  const open = (useSummons().data ?? []).find((s) => isSummonOpen(s) && (p ? s.toPersonId === p.id : s.toDesk));
  const [word, tone] = open ? summonState(open) : ['', 'muted'];
  const status = open ? t(word, { minutes: open.etaMinutes ?? 10 }) : t('bringInHint');
  const call = async () => {
    if (sending) return;
    setSending(true);
    await act(() => api.callIn(office, p, t(office === 'sg' ? 'callDeskSg' : 'callDeskMinister')));
    setSending(false);
  };
  const words = (
    <>
      {p ? <Portrait person={p} name={p.fullName} presence={presence[p.id]} /> : <Tile icon={DeskIcon} />}
      <span className="words">
        <b>{title}</b>
        <small role={open ? 'status' : undefined}>
          {open ? (
            status
          ) : (
            <>
              <span className="long">{status}</span>
              <span className="short">{t('bringInShort')}</span>
            </>
          )}
        </small>
      </span>
    </>
  );
  return (
    <li className={`target inner tone-${tone} ${open ? 'open' : ''}`}>
      {open ? (
        <>
          <div className="call">{words}</div>
          <button
            type="button"
            className="dots"
            aria-label={`${t('bringInCancel')} · ${title}`}
            title={t('bringInCancel')}
            onClick={() => void act(() => api.withdrawSummon(open))}
          >
            <XIcon size={18} weight="bold" aria-hidden />
          </button>
        </>
      ) : (
        <button type="button" className="call" aria-label={t('bringInPerson', { name: title })} aria-busy={sending || undefined} onClick={() => void call()}>
          {words}
          <BellRingingIcon size={20} weight="bold" className="ring-ico" aria-hidden />
        </button>
      )}
    </li>
  );
}
