import { type CSSProperties, type ReactNode, useEffect, useRef, useState } from 'react';
import { useSettings } from '../../app/data';
import { useLook } from '../../app/look';
import { useMayOrder, useWorld } from '../../app/spoken';
import { useI18n } from '../../i18n';
import { play } from '../../lib/sounds';
import { canHear, type Deaf, type Ear, listen } from '../../lib/spoken/ear';
import {
  careOf,
  examples,
  type Heard,
  isDeskTarget,
  type List,
  type Nobody,
  type Order,
  understand,
} from '../../lib/spoken/orders';
import { prayerClash } from '../../lib/time';
import type { Icon } from '../../ui/glyph';
import {
  CaretRightIcon,
  CheckIcon,
  MicrophoneIcon,
  MicrophoneSlashIcon,
  PaperPlaneTiltIcon,
  QuestionIcon,
  WarningIcon,
  XIcon,
} from '../../ui/icons';
import { Button, Dialog, Tile, type Tone } from '../../ui/kit';
import { hoursOf, useCarryOut } from './act';
import { rowsShown, useAnswer } from './answers';
import { useFace } from './face';

type Stage =
  | { at: 'listening' }
  | { at: 'order'; order: Order; care: 'pause' | 'confirm'; check?: boolean }
  | { at: 'choose'; options: Order[] }
  | { at: 'answer'; list: List; day?: Date }
  | { at: 'help' }
  | { at: 'note'; icon: Icon; tone: Tone; title: string; hint: string; near?: string[]; typing?: boolean }
  | { at: 'done'; words: string };

/** Left to change one's mind before a simple order starts. */
const pause = 3;
const farewell = 2200;

const deaf: Record<Deaf | 'none', [string, Icon]> = {
  refused: ['spokenRefused', MicrophoneSlashIcon],
  offline: ['spokenOffline', MicrophoneSlashIcon],
  silence: ['spokenSilence', MicrophoneIcon],
  failed: ['spokenOffline', MicrophoneSlashIcon],
  none: ['spokenNone', MicrophoneSlashIcon],
};
const absent: Record<Nobody, [string, string?]> = {
  person: ['spokenNoPerson'],
  waiting: ['spokenNoWaiting', ''],
  visit: ['spokenNoVisit', ''],
  appointment: ['spokenNoAppointment'],
  request: ['spokenNoRequest'],
  folder: ['spokenNoFolder'],
  summon: ['spokenNoSummon', ''],
  time: ['spokenNoTime', 'spokenNoTimeHint'],
  what: ['spokenNoWhat', 'spokenNoWhatHint'],
};

export function SpokenPanel({
  onClose,
  onGo,
  onForm,
}: {
  onClose: () => void;
  onGo: (path: string) => void;
  /** Goes on in a form: some words were missing, or the person wants to change them. */
  onForm: (o: Order) => void;
}) {
  const { t } = useI18n();
  const world = useWorld();
  const may = useMayOrder();
  const settings = useSettings();
  const { setMode } = useLook();
  const carryOut = useCarryOut();
  const [stage, setStage] = useState<Stage>({ at: 'listening' });
  const [words, setWords] = useState('');
  const [voice, setVoice] = useState(false);
  const ear = useRef<Ear | null>(null);

  const note = (icon: Icon, tone: Tone, title: string, hint = '', more: { near?: string[]; typing?: boolean } = {}) =>
    setStage({ at: 'note', icon, tone, title, hint, ...more });

  const run = async (o: Order) => {
    const { ok, words: said } = await carryOut(o);
    // A refusal is already said by the message at the foot of the page.
    if (!ok || !said) return onClose();
    play('soft');
    setStage({ at: 'done', words: said });
  };

  const take = (o: Order, sure: boolean) => {
    switch (o.do) {
      case 'help':
        return setStage({ at: 'help' });
      case 'list':
        return setStage({ at: 'answer', list: o.list, day: o.day });
      case 'open':
        return onGo(o.path);
      case 'look':
        setMode(o.night ? 'night' : 'light');
        return onClose();
      case 'find':
      case 'dictate':
      case 'accept':
        return onForm(o);
      case 'summon':
        if (!isDeskTarget(o.to) && o.to.canBeSummoned === false) {
          return note(WarningIcon, 'urgent', t('spokenCannotSummon', { name: o.to.fullName }));
        }
    }
    // Anything the ear was not sure of is shown and waits for a yes.
    const care = careOf(o) === 'pause' && sure ? 'pause' : 'confirm';
    setStage({ at: 'order', order: o, care, check: !sure });
  };

  const answer = (h: Heard) => {
    if (!may(h)) return note(WarningIcon, 'muted', t('spokenOff'));
    switch (h.kind) {
      case 'order':
        return take(h.order, h.sure);
      case 'choose':
        return setStage({ at: 'choose', options: h.options });
      case 'missing': {
        const [title, hint = 'spokenNoHint'] = absent[h.what];
        return note(QuestionIcon, 'accent', t(title), hint && t(hint));
      }
      case 'unknown':
        return note(QuestionIcon, 'accent', t('spokenUnknown'), t('spokenUnknownHint'), { near: h.near });
    }
  };
  const say = (text: string) => {
    ear.current?.cancel();
    setWords(text);
    answer(understand(text, world));
  };

  // The microphone outlives a render: it always speaks to the latest one.
  const latest = useRef({ answer, world });
  useEffect(() => {
    latest.current = { answer, world };
  });
  const open = () => {
    if (!canHear()) return note(deaf.none[1], 'muted', t('spokenNone'), t('spokenNoneHint'), { typing: true });
    setWords('');
    setVoice(false);
    setStage({ at: 'listening' });
    ear.current = listen({
      onWords: setWords,
      onVoice: setVoice,
      onEnd: (heard) => {
        const all = heard.map((text) => understand(text, latest.current.world));
        // The likeliest hearing that makes sense, not the likeliest sound.
        const clear = all.findIndex((h) => h.kind === 'order' && h.sure);
        const some = all.findIndex((h) => h.kind !== 'unknown');
        const best = Math.max(0, clear >= 0 ? clear : some);
        setWords(heard[best]);
        latest.current.answer(all[best]);
      },
      onFail: (why) => {
        const [title, icon] = deaf[why];
        note(icon, why === 'silence' ? 'progress' : 'muted', t(title), t(`${title}Hint`), { typing: why !== 'silence' });
      },
    });
  };
  const start = useRef(open);
  useEffect(() => {
    // After the button's own press, so the browser asks for the microphone once.
    const soon = setTimeout(() => start.current());
    return () => {
      clearTimeout(soon);
      ear.current?.cancel();
    };
  }, []);

  const hours = stage.at === 'order' ? hoursOf(stage.order) : null;
  const clash = hours && prayerClash(hours.start, (hours.end.getTime() - hours.start.getTime()) / 60_000, settings);
  return (
    <Dialog bare narrow title={t('spokenName')} onClose={onClose}>
      <div className="spoken" data-at={stage.at}>
        <div className="spoken-top">
          {stage.at === 'listening' ? (
            <p className="spoken-state" role="status">
              {t('spokenListening')}
            </p>
          ) : (
            <p className="spoken-said" dir={words ? 'ltr' : undefined} lang={words ? 'fr' : undefined}>
              {words && t('spokenHeard', { text: words })}
            </p>
          )}
          <button type="button" className="round" aria-label={t('close')} onClick={onClose}>
            <XIcon size={18} aria-hidden />
          </button>
        </div>
        {stage.at === 'listening' && <Listening words={words} voice={voice} onSay={say} onStop={() => ear.current?.stop()} />}
        {stage.at === 'order' && (
          <Asked
            key={keyOf(stage.order)}
            order={stage.order}
            pausing={stage.care === 'pause'}
            check={stage.check}
            clash={!!clash}
            onRun={() => run(stage.order)}
            onForm={() => onForm(stage.order)}
            onClose={onClose}
          />
        )}
        {stage.at === 'choose' && <Choices options={stage.options} onPick={(o) => take(o, true)} />}
        {stage.at === 'answer' && <Answered list={stage.list} day={stage.day} onGo={onGo} onAgain={open} />}
        {stage.at === 'help' && <Help onSay={say} onAgain={open} />}
        {stage.at === 'note' && (
          <Message icon={stage.icon} tone={stage.tone} title={stage.title} hint={stage.hint}>
            {stage.near && <Sentences list={stage.near} onSay={say} />}
            {stage.typing && <Typed onSay={say} />}
            {canHear() && (
              <Button tall wide icon={MicrophoneIcon} data-first onClick={open}>
                {t('spokenAgain')}
              </Button>
            )}
          </Message>
        )}
        {stage.at === 'done' && <Done words={stage.words} onClose={onClose} />}
      </div>
    </Dialog>
  );
}

const keyOf = (o: Order) => `${o.do}${'to' in o && !Array.isArray(o.to) && !isDeskTarget(o.to) ? o.to.id : ''}`;

/** The voice, drawn; it wakes when someone speaks. */
const bars = [10, 18, 30, 44, 26, 52, 36, 60, 42, 56, 32, 48, 24, 38, 20, 12];
function Listening({
  words,
  voice,
  onSay,
  onStop,
}: {
  words: string;
  voice: boolean;
  onSay: (text: string) => void;
  onStop: () => void;
}) {
  const { t } = useI18n();
  return (
    <>
      <div className="spoken-words" aria-live="polite">
        {words ? (
          <p dir="ltr" lang="fr">
            {words}
          </p>
        ) : (
          <h2>{t('spokenAsk')}</h2>
        )}
      </div>
      {!words && (
        <Sentences title={t('spokenHint')} list={[examples.people[0], examples.people[3], examples.agenda[0]]} onSay={onSay} />
      )}
      <div className={`spoken-wave ${voice || words ? 'on' : ''}`} aria-hidden>
        {bars.map((h, i) => (
          <i key={i} style={{ '--h': `${h}px`, '--i': i } as CSSProperties} />
        ))}
      </div>
      <button type="button" className="spoken-mic" data-first aria-label={t('spokenStop')} onClick={onStop}>
        <MicrophoneIcon size={30} weight="fill" aria-hidden />
      </button>
    </>
  );
}

/** Sentences one can also touch. */
function Sentences({ title, list, onSay }: { title?: string; list: string[]; onSay: (text: string) => void }) {
  return (
    <div className="spoken-group">
      {title && <h3>{title}</h3>}
      <ul className="spoken-list box">
        {list.map((text) => (
          <li key={text}>
            <button type="button" dir="ltr" lang="fr" onClick={() => onSay(text)}>
              <span>{text}</span>
              <CaretRightIcon size={16} aria-hidden />
            </button>
          </li>
        ))}
      </ul>
    </div>
  );
}

function Typed({ onSay }: { onSay: (text: string) => void }) {
  const { t } = useI18n();
  const [text, setText] = useState('');
  return (
    <form
      className="spoken-typed"
      onSubmit={(e) => {
        e.preventDefault();
        if (text.trim()) onSay(text);
      }}
    >
      <input
        data-first
        dir="auto"
        enterKeyHint="send"
        aria-label={t('spokenTyped')}
        placeholder={t('spokenTyped')}
        maxLength={300}
        value={text}
        onChange={(e) => setText(e.target.value)}
      />
      <button type="submit" className="round solid" aria-label={t('send')} disabled={!text.trim()}>
        <PaperPlaneTiltIcon size={20} className="flip" aria-hidden />
      </button>
    </form>
  );
}

function Message({
  icon,
  tone,
  title,
  hint,
  children,
}: {
  icon: Icon;
  tone: Tone;
  title: string;
  hint: string;
  children: ReactNode;
}) {
  return (
    <>
      <div className="spoken-message" role="status">
        <Tile icon={icon} tone={tone} big />
        <h2>{title}</h2>
        {hint && <p>{hint}</p>}
      </div>
      {children}
    </>
  );
}

/** What was understood, before it happens. */
function Asked({
  order: o,
  pausing,
  check,
  clash,
  onRun,
  onForm,
  onClose,
}: {
  order: Order;
  pausing: boolean;
  check?: boolean;
  clash: boolean;
  onRun: () => Promise<void>;
  onForm: () => void;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const f = useFace()(o);
  const [left, setLeft] = useState(pause);
  const [busy, setBusy] = useState(false);
  const went = useRef(false);
  const go = () => {
    if (went.current) return;
    went.current = true;
    setBusy(true);
    void onRun();
  };
  const latest = useRef(go);
  useEffect(() => {
    latest.current = go;
  });
  useEffect(() => {
    if (!pausing) return;
    const from = performance.now();
    const tick = setInterval(() => {
      const passed = (performance.now() - from) / 1000;
      setLeft(Math.max(0, Math.ceil(pause - passed)));
      if (passed < pause) return;
      clearInterval(tick);
      latest.current();
    }, 100);
    return () => clearInterval(tick);
  }, [pausing]);
  const unfinished = o.do === 'add' && !o.start;
  const changes = o.do === 'add' || o.do === 'instruct';
  return (
    <>
      <div className={`spoken-card tone-${f.tone} ${f.text ? 'text' : ''}`} role="status">
        {f.verb && (
          <p className="spoken-verb">
            <f.icon size={18} weight="fill" aria-hidden />
            {f.verb}
          </p>
        )}
        <div className="spoken-who">
          {f.picture}
          <div>
            <h2 dir="auto">{f.title}</h2>
            {f.lines.map((l) => (
              <p key={l} dir="auto">
                {l}
              </p>
            ))}
          </div>
        </div>
      </div>
      {clash && <p className="err spoken-note">{t('spokenClash')}</p>}
      {check && !clash && <p className="spoken-note">{t('spokenCheck')}</p>}
      {pausing ? (
        <div className="spoken-acts">
          <Button tall wide kind="soft" onClick={onClose} disabled={busy} data-first>
            {t('cancel')}
          </Button>
          <Button tall wide onClick={go} busy={busy}>
            <span className="spoken-ring" aria-hidden>
              <svg viewBox="0 0 28 28">
                <circle cx="14" cy="14" r="12" />
                <circle cx="14" cy="14" r="12" pathLength="1" />
              </svg>
              <b>{left}</b>
            </span>
            {t('spokenNow')}
          </Button>
        </div>
      ) : (
        <div className="spoken-acts">
          <Button tall wide kind="soft" onClick={changes && !unfinished ? onForm : onClose} disabled={busy}>
            {t(changes && !unfinished ? 'edit' : 'cancel')}
          </Button>
          <Button tall wide data-first onClick={unfinished ? onForm : go} busy={busy} disabled={clash}>
            {t(unfinished ? 'spokenPickTime' : 'spokenConfirm')}
          </Button>
        </div>
      )}
    </>
  );
}

/** Two people of one name: their faces tell them apart. */
function Choices({ options, onPick }: { options: Order[]; onPick: (o: Order) => void }) {
  const { t } = useI18n();
  const face = useFace();
  const faces = options.map(face);
  return (
    <>
      <div className="spoken-words">
        <h2>{t('spokenWhich')}</h2>
        <p className={`spoken-verb tone-${faces[0].tone}`}>{faces[0].verb}</p>
      </div>
      <ul className="spoken-list box people">
        {options.map((o, i) => (
          <li key={i}>
            <button type="button" onClick={() => onPick(o)}>
              {faces[i].picture}
              <span className="words">
                <b dir="auto">{faces[i].title}</b>
                <small dir="auto">{faces[i].lines[0]}</small>
              </span>
              <CaretRightIcon size={18} className="flip" aria-hidden />
            </button>
          </li>
        ))}
      </ul>
    </>
  );
}

function Answered({ list, day, onGo, onAgain }: { list: List; day?: Date; onGo: (path: string) => void; onAgain: () => void }) {
  const { t } = useI18n();
  const a = useAnswer(list, day);
  const more = a.rows.length - rowsShown;
  return (
    <>
      <div className="spoken-words" role="status">
        <h2>{a.title}</h2>
        {a.sub && <p className="spoken-sub">{a.sub}</p>}
      </div>
      {a.rows.length > 0 && (
        <ul className="spoken-list box people">
          {a.rows.slice(0, rowsShown).map((r) => (
            <li key={r.id}>
              <div>
                {r.picture}
                <span className="words">
                  <b dir="auto">{r.title}</b>
                  <small dir="auto">{r.detail}</small>
                </span>
                {r.mark && <time className={r.late ? 'tone-urgent' : ''}>{r.mark}</time>}
              </div>
            </li>
          ))}
        </ul>
      )}
      {more > 0 && <p className="spoken-note">{t('spokenMore', { count: more })}</p>}
      <div className="spoken-acts">
        <Button tall wide kind="soft" icon={MicrophoneIcon} onClick={onAgain}>
          {t('spokenOpen')}
        </Button>
        <Button tall wide data-first onClick={() => onGo(a.to)}>
          {t('spokenSee')}
        </Button>
      </div>
    </>
  );
}

const groups: [keyof typeof examples, string][] = [
  ['people', 'spokenPeople'],
  ['agenda', 'spokenAgenda'],
  ['work', 'spokenWork'],
  ['move', 'spokenMoveAround'],
];
function Help({ onSay, onAgain }: { onSay: (text: string) => void; onAgain: () => void }) {
  const { t } = useI18n();
  return (
    <>
      <div className="spoken-words">
        <h2>{t('spokenAll')}</h2>
      </div>
      <div className="spoken-help" tabIndex={0} role="region" aria-label={t('spokenAll')}>
        {groups.map(([g, title]) => (
          <Sentences key={g} title={t(title)} list={examples[g]} onSay={onSay} />
        ))}
      </div>
      <Button tall wide icon={MicrophoneIcon} data-first onClick={onAgain}>
        {t('spokenOpen')}
      </Button>
    </>
  );
}

function Done({ words, onClose }: { words: string; onClose: () => void }) {
  const latest = useRef(onClose);
  useEffect(() => {
    latest.current = onClose;
  });
  useEffect(() => {
    const wait = setTimeout(() => latest.current(), farewell);
    return () => clearTimeout(wait);
  }, []);
  return (
    <div className="spoken-done" role="status">
      <span aria-hidden>
        <CheckIcon size={34} />
      </span>
      <h2>{words}</h2>
    </div>
  );
}
