import { MicrophoneIcon, PauseIcon, PlayIcon, StopIcon, TrashIcon } from '@phosphor-icons/react';
import { useCallback, useEffect, useRef, useState } from 'react';
import { useSession } from '../app/session';
import type { VoiceNote } from '../data/api';
import type { Instruction } from '../data/models';
import { useI18n } from '../i18n';
import { maxVoiceSeconds, record, type Recording } from '../lib/recorder';
import { clockOf } from './calls';

/** Bars across the live drawing: the last four seconds. */
const liveBars = 40;

/**
 * Records a spoken instruction: one big button, the voice drawn live, then
 * the recording to listen to again before it leaves.
 */
export function VoiceBox({
  note,
  onChange,
  onRecording,
  autoStart,
}: {
  note: VoiceNote | null;
  onChange: (note: VoiceNote | null) => void;
  /** True while the microphone is open: the form cannot be sent then. */
  onRecording: (on: boolean) => void;
  /** Starts at once (« Instruction vocale »). */
  autoStart?: boolean;
}) {
  const { t } = useI18n();
  const [state, setState] = useState<'idle' | 'opening' | 'on' | 'refused'>('idle');
  const [levels, setLevels] = useState<number[]>([]);
  const [ms, setMs] = useState(0);
  const live = useRef<Recording | null>(null);
  const timer = useRef<ReturnType<typeof setInterval>>(undefined);
  /** Opened, or being opened, for this box; a closed box takes nothing. */
  const turn = useRef(0);

  const stop = useCallback(async () => {
    const r = live.current;
    if (!r) return;
    live.current = null;
    clearInterval(timer.current);
    let taken: VoiceNote | null = null;
    try {
      taken = await r.stop();
    } catch (e) {
      console.warn('voice', e);
    }
    setState('idle');
    onRecording(false);
    onChange(taken);
  }, [onChange, onRecording]);
  const latestStop = useRef(stop);
  useEffect(() => {
    latestStop.current = stop;
  }, [stop]);

  const start = async () => {
    if (live.current || state === 'opening') return;
    const mine = ++turn.current;
    setState('opening');
    let r: Recording;
    try {
      r = await record();
    } catch (e) {
      console.warn('voice', e);
      if (mine === turn.current) setState('refused');
      return;
    }
    if (mine !== turn.current) return r.cancel();
    live.current = r;
    const since = Date.now();
    setLevels([]);
    setMs(0);
    setState('on');
    onRecording(true);
    timer.current = setInterval(() => {
      setLevels((all) => [...all.slice(1 - liveBars), r.level()]);
      const elapsed = Date.now() - since;
      setMs(elapsed);
      if (elapsed >= maxVoiceSeconds * 1000) void latestStop.current();
    }, 100);
  };

  const first = useRef(start);
  useEffect(() => {
    // After the window has opened; a box closed at once never asks.
    const wait = autoStart ? setTimeout(() => void first.current(), 250) : undefined;
    return () => {
      clearTimeout(wait);
      clearInterval(timer.current);
      // eslint-disable-next-line react-hooks/exhaustive-deps
      turn.current++;
      live.current?.cancel();
      live.current = null;
    };
  }, [autoStart]);

  if (note && state !== 'on') {
    return (
      <div className="voice-done">
        <VoiceBar key={note.seconds + note.data.length} seconds={note.seconds} load={async () => new Blob([note.data as BlobPart], { type: note.mime })} />
        <button type="button" className="dots" aria-label={t('voiceDiscard')} title={t('voiceDiscard')} onClick={() => onChange(null)}>
          <TrashIcon size={20} weight="bold" aria-hidden />
        </button>
      </div>
    );
  }
  const on = state === 'on';
  return (
    <div>
      <button
        type="button"
        className={`voice inner ${on ? 'on' : ''}`}
        aria-label={on ? t('voiceStop') : undefined}
        aria-busy={state === 'opening' || undefined}
        onClick={() => void (on ? stop() : start())}
      >
        <i className="voice-dot">{on ? <StopIcon size={22} weight="fill" aria-hidden /> : <MicrophoneIcon size={22} weight="fill" aria-hidden />}</i>
        {on ? (
          <>
            <span className="bars live" aria-hidden>
              {levels.map((v, i) => (
                <i key={i} style={{ height: `${10 + v * 90}%` }} />
              ))}
            </span>
            <time dir="ltr">{clockOf(ms)}</time>
          </>
        ) : (
          <span>
            <b>{t('voiceStart')}</b>
            <small>{t('voiceStartHint')}</small>
          </span>
        )}
      </button>
      {state === 'refused' && (
        <p className="err" role="alert">
          {t('webMicRefused')}
        </p>
      )}
    </div>
  );
}

/** A calm drawing of a voice: decorative, the real levels are not stored. */
const shape = (seed: number, n = 48) =>
  Array.from({ length: n }, (_, i) => {
    const noise = Math.abs(Math.sin((i + 1) * 12.9898 + seed * 78.233) * 43758.5453) % 1;
    return 0.2 + 0.35 * Math.abs(Math.sin(i * 0.55 + seed)) + 0.45 * noise;
  });

/** A recording to listen to: play, how far it is, how long it lasts. */
export function VoiceBar({ seconds, load }: { seconds: number; load: () => Promise<Blob> }) {
  const { t } = useI18n();
  const [state, setState] = useState<'idle' | 'loading' | 'playing' | 'paused' | 'failed'>('idle');
  const [at, setAt] = useState(0);
  const player = useRef<HTMLAudioElement | null>(null);
  const gone = useRef(false);
  useEffect(() => {
    gone.current = false;
    return () => {
      gone.current = true;
      const p = player.current;
      if (!p) return;
      p.pause();
      URL.revokeObjectURL(p.src);
      player.current = null;
    };
  }, []);

  const tap = async () => {
    if (state === 'loading') return;
    if (state === 'playing') {
      player.current?.pause();
      return setState('paused');
    }
    try {
      if (!player.current) {
        setState('loading');
        const blob = await load();
        if (gone.current) return;
        const p = new Audio(URL.createObjectURL(blob));
        p.addEventListener('timeupdate', () => setAt(p.currentTime));
        p.addEventListener('ended', () => {
          setAt(0);
          setState('idle');
        });
        player.current = p;
      }
      await player.current.play();
      if (!gone.current) setState('playing');
    } catch (e) {
      console.warn('voice', e);
      if (gone.current) return;
      if (player.current) URL.revokeObjectURL(player.current.src);
      player.current = null;
      setState('failed');
    }
  };
  const playing = state === 'playing';
  const bars = shape(seconds);
  const heard = (at / Math.max(1, seconds)) * bars.length;
  return (
    <button
      type="button"
      className="voice-bar inner"
      aria-label={`${t(playing ? 'voicePause' : 'voiceListen')}, ${clockOf(seconds * 1000)}`}
      aria-busy={state === 'loading' || undefined}
      onClick={() => void tap()}
    >
      <i className="voice-dot small">
        {playing ? <PauseIcon size={18} weight="fill" aria-hidden /> : <PlayIcon size={18} weight="fill" aria-hidden />}
      </i>
      {state === 'failed' ? (
        <span className="err" role="alert">
          {t('voiceFailed')}
        </span>
      ) : (
        <span className="bars" aria-hidden>
          {bars.map((v, i) => (
            <i key={i} className={i < heard ? 'heard' : ''} style={{ height: `${v * 100}%` }} />
          ))}
        </span>
      )}
      <time dir="ltr">{clockOf((playing || state === 'paused' ? at : seconds) * 1000)}</time>
    </button>
  );
}

/** The recording of an instruction that was sent. */
export function InstructionVoice({ instruction: i }: { instruction: Instruction }) {
  const { api } = useSession();
  if (!i.voice) return null;
  const { voice } = i;
  return <VoiceBar key={voice} seconds={i.voiceSeconds ?? 0} load={() => api.readFile(voice)} />;
}
