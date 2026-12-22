import { BellRingingIcon, DeskIcon, XIcon } from '../ui/icons';
import { useState } from 'react';
import { usePresence, useSummons } from '../app/data';
import { useCallTargets } from '../app/entrusted';
import { useSession } from '../app/session';
import { isSummonOpen, type Person } from '../data/models';
import { useI18n } from '../i18n';
import { Portrait, Tile, useAct, BoxTitle } from '../ui/kit';
import { summonState } from './summons';

/**
 * « Faire venir »: the head of the office calls their secretariat, the SG or
 * the Directeur de Cabinet with one tap, no form. The button then shows the
 * answer, and takes the call back.
 */
export function BringIn() {
  const { t } = useI18n();
  const targets = useCallTargets();
  if (!targets.length) return null;
  return (
    <section className="box open bring">
      <div className="box-head">
        <BoxTitle icon={BellRingingIcon} tone="people">
          {t('bringIn')}
        </BoxTitle>
      </div>
      <CallTargets />
    </section>
  );
}

/** Whom one tap calls: side by side, or in [columns]. */
export function CallTargets({ columns }: { columns?: number }) {
  const targets = useCallTargets();
  return (
    <ul className="targets" style={{ '--n': columns ?? targets.length } as React.CSSProperties}>
      {targets.map((p) => (
        <Target key={p?.id ?? 'desk'} person={p} />
      ))}
    </ul>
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
            <XIcon size={18} aria-hidden />
          </button>
        </>
      ) : (
        <button
          type="button"
          className="call"
          aria-label={t('bringInPerson', { name: title })}
          aria-busy={sending || undefined}
          onClick={() => void call()}
        >
          {words}
          <BellRingingIcon size={20} className="ring-ico" aria-hidden />
        </button>
      )}
    </li>
  );
}
