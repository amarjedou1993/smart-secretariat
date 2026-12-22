import { type KeyboardEvent, useEffect, useRef, useState } from 'react';
import { useCallEngine } from '../app/calls';
import { usePeople } from '../app/data';
import { useUser } from '../app/session';
import type { Person } from '../data/models';
import { useI18n } from '../i18n';
import { keyLetters, padMatches } from '../lib/keypad';
import { BackspaceIcon, PhoneIcon } from '../ui/icons';

/** The keypad of « Appels »: a colleague by extension, or by the letters of their name. */
export function Keypad() {
  const { t } = useI18n();
  const { engine, state } = useCallEngine();
  const user = useUser();
  const [typed, setTyped] = useState('');
  const people = (usePeople().data ?? []).filter((p) => p.active && p.id !== user.personId);
  const found = padMatches(people, typed);
  // The green key calls only when there is no doubt about who answers.
  const sure = found.length === 1 || found[0]?.extension?.replace(/\D/g, '') === typed ? found[0] : undefined;
  const call = (p?: Person) => p && !state && void engine.start(p.id, p.fullName);
  const type = (d: string) => setTyped((x) => (x.length < 12 ? x + d : x));
  const erase = () => setTyped((x) => x.slice(0, -1));
  const root = useRef<HTMLDivElement>(null);
  useEffect(() => root.current?.focus({ preventScroll: true }), []);
  const onKey = (e: KeyboardEvent) => {
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    if (/^\d$/.test(e.key)) type(e.key);
    else if (e.key === 'Backspace') erase();
    else if (e.key === 'Enter' && e.target === root.current) call(sure);
    else return;
    e.preventDefault();
  };
  const shown = found.slice(0, sure ? 1 : 3);
  return (
    <div className="keypad" ref={root} tabIndex={-1} role="group" aria-label={t('callKeypad')} onKeyDown={onKey}>
      <div className="pad-who">
        <output className={typed ? 'pad-number' : 'pad-number hint'} dir={typed ? 'ltr' : undefined}>
          {typed || t('callKeypadHint')}
        </output>
        <div className="pad-found" aria-live="polite">
          {typed && !shown.length && <p className="muted">{t('callKeypadNone')}</p>}
          {shown.map((p) => (
            <button key={p.id} type="button" className="link" onClick={() => call(p)}>
              <bdi>{p.fullName}</bdi>
              {p.extension && ` · ${p.extension}`}
            </button>
          ))}
        </div>
      </div>
      {/* Digits keep their phone order in Arabic too. */}
      <div className="pad-keys" dir="ltr">
        {[...'1234567890'].map((d) => (
          <button key={d} type="button" className="pad-key" aria-label={d} onClick={() => type(d)}>
            <b>{d}</b>
            <small>{keyLetters[d] ?? ''}</small>
          </button>
        ))}
        <button
          type="button"
          className="pad-key pad-call"
          aria-label={sure ? `${t('callAction')} · ${sure.fullName}` : t('callAction')}
          aria-disabled={!sure || !!state}
          onClick={() => call(sure)}
        >
          <PhoneIcon size={30} weight="fill" aria-hidden />
        </button>
        {typed && (
          <button type="button" className="pad-erase" aria-label={t('deletePinDigit')} onClick={erase}>
            <BackspaceIcon size={28} aria-hidden />
          </button>
        )}
      </div>
    </div>
  );
}
