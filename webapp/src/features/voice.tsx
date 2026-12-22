import {
  MicrophoneIcon,
  PauseIcon,
  PlayIcon,
  StopIcon,
  TrashIcon,
} from "../ui/icons";
import { useCallback, useEffect, useRef, useState } from "react";
import { useSession } from "../app/session";
import type { VoiceNote } from "../data/api";
import { type Instruction, recordingsOf } from "../data/models";
import { useI18n } from "../i18n";
import {
  maxRecordings,
  maxVoiceSeconds,
  record,
  type Recording,
} from "../lib/recorder";
import { Button } from "../ui/kit";
import { clockOf } from "./calls";

/** Bars across the live drawing: the last four seconds. */
const liveBars = 40;

/** The bar that is heard; it pauses when another starts or the microphone opens. */
let heard: { pause: () => void } | null = null;
const take = (next: typeof heard) => {
  if (heard !== next) heard?.pause();
  heard = next;
};

/**
 * Records a spoken instruction, in one or several parts: the microphone, the
 * voice drawn live, then every recording to hear again or delete before it
 * leaves.
 */
export function VoiceBox({
  notes,
  onChange,
  onRecording,
  large,
}: {
  notes: VoiceNote[];
  onChange: (notes: VoiceNote[]) => void;
  /** True while the microphone is open: the form cannot be sent then. */
  onRecording: (on: boolean) => void;
  /** A big microphone in the centre (« Instruction vocale »), else a row. */
  large?: boolean;
}) {
  const { t } = useI18n();
  const [state, setState] = useState<"idle" | "opening" | "on" | "refused">(
    "idle",
  );
  const [levels, setLevels] = useState<number[]>([]);
  const [ms, setMs] = useState(0);
  const live = useRef<Recording | null>(null);
  const timer = useRef<ReturnType<typeof setInterval>>(undefined);
  /** Opened, or being opened, for this box; a closed box takes nothing. */
  const turn = useRef(0);
  /** The recording deleted last, and its place: one touch brings it back. */
  const [deleted, setDeleted] = useState<[number, VoiceNote] | null>(null);

  const stop = useCallback(async () => {
    const r = live.current;
    if (!r) return;
    live.current = null;
    clearInterval(timer.current);
    let taken: VoiceNote | null = null;
    try {
      taken = await r.stop();
    } catch (e) {
      console.warn("voice", e);
    }
    setState("idle");
    onRecording(false);
    if (taken) onChange([...notes, taken]);
  }, [notes, onChange, onRecording]);
  const latestStop = useRef(stop);
  useEffect(() => {
    latestStop.current = stop;
  }, [stop]);

  const start = async () => {
    if (live.current || state === "opening") return;
    const mine = ++turn.current;
    // The microphone must not hear what is being played.
    take(null);
    setDeleted(null);
    setState("opening");
    let r: Recording;
    try {
      r = await record();
    } catch (e) {
      console.warn("voice", e);
      if (mine === turn.current) setState("refused");
      return;
    }
    if (mine !== turn.current) return r.cancel();
    live.current = r;
    const since = Date.now();
    setLevels([]);
    setMs(0);
    setState("on");
    onRecording(true);
    timer.current = setInterval(() => {
      setLevels((all) => [...all.slice(1 - liveBars), r.level()]);
      const elapsed = Date.now() - since;
      setMs(elapsed);
      if (elapsed >= maxVoiceSeconds * 1000) void latestStop.current();
    }, 100);
  };

  useEffect(
    () => () => {
      clearInterval(timer.current);
      turn.current++;
      live.current?.cancel();
      live.current = null;
    },
    [],
  );

  const on = state === "on";
  const opening = state === "opening";
  const remove = (i: number) => {
    setDeleted([i, notes[i]]);
    onChange(notes.filter((_, n) => n !== i));
  };
  const restore = () => {
    if (!deleted) return;
    setDeleted(null);
    const [at, note] = deleted;
    onChange([...notes.slice(0, at), note, ...notes.slice(at)]);
  };
  const dot = (size: number) => (
    <i className="voice-dot">
      {on ? (
        <StopIcon size={size} weight="fill" aria-hidden />
      ) : (
        <MicrophoneIcon size={size} weight="fill" aria-hidden />
      )}
    </i>
  );
  const wave = (
    <span className="bars live" aria-hidden>
      {levels.map((v, i) => (
        <i key={i} style={{ height: `${10 + v * 90}%` }} />
      ))}
    </span>
  );
  const time = <time dir="ltr">{clockOf(ms)}</time>;
  const words = (
    <span>
      <b>{t("voiceStart")}</b>
      <small>{t("voiceStartHint")}</small>
    </span>
  );
  const big = large && !notes.length;
  return (
    <div className="voice-box">
      {notes.length > 0 && (
        <ul className="box voice-list">
          {notes.map((n, i) => (
            <li key={ids(n)}>
              <VoiceBar
                number={notes.length > 1 ? i + 1 : undefined}
                seconds={n.seconds}
                load={async () =>
                  new Blob([n.data as BlobPart], { type: n.mime })
                }
              />
              <button
                type="button"
                className="dots"
                aria-label={
                  notes.length > 1
                    ? `${t("voiceDiscard")} (${i + 1})`
                    : t("voiceDiscard")
                }
                title={t("voiceDiscard")}
                disabled={on || opening}
                onClick={() => remove(i)}
              >
                <TrashIcon size={20} aria-hidden />
              </button>
            </li>
          ))}
        </ul>
      )}
      {deleted && (
        <p className="voice-undo" role="status">
          {t("voiceDeleted")}{" "}
          <button
            key={ids(deleted[1])}
            type="button"
            className="link"
            autoFocus
            onClick={restore}
          >
            {t("undo")}
          </button>
        </p>
      )}
      {on || !notes.length ? (
        <button
          type="button"
          className={`voice ${big ? "big" : "inner"} ${on ? "on" : ""}`}
          aria-label={on ? t("voiceStop") : undefined}
          aria-busy={opening || undefined}
          onClick={() => void (on ? stop() : start())}
        >
          {dot(big ? 40 : 22)}
          {on ? (
            <>
              {wave}
              {time}
            </>
          ) : (
            words
          )}
        </button>
      ) : (
        notes.length < maxRecordings && (
          <Button
            kind="ghost"
            wide
            icon={MicrophoneIcon}
            busy={opening}
            onClick={() => void start()}
          >
            {t("voiceAdd")}
          </Button>
        )
      )}
      {state === "refused" && (
        <p className="err" role="alert">
          {t("webMicRefused")}
        </p>
      )}
    </div>
  );
}

/** One key per recording, whatever its place. */
const keys = new WeakMap<VoiceNote, number>();
let lastKey = 0;
const ids = (n: VoiceNote) => {
  if (!keys.has(n)) keys.set(n, ++lastKey);
  return keys.get(n)!;
};

/** A calm drawing of a voice: decorative, the real levels are not stored. */
const shape = (seed: number, n = 48) =>
  Array.from({ length: n }, (_, i) => {
    const noise =
      Math.abs(Math.sin((i + 1) * 12.9898 + seed * 78.233) * 43758.5453) % 1;
    return 0.2 + 0.35 * Math.abs(Math.sin(i * 0.55 + seed)) + 0.45 * noise;
  });

/** A recording to listen to: play, how far it is, how long it lasts. */
export function VoiceBar({
  number,
  seconds,
  load,
}: {
  /** Its place, when there are several. */
  number?: number;
  seconds: number;
  load: () => Promise<Blob>;
}) {
  const { t } = useI18n();
  const [state, setState] = useState<
    "idle" | "loading" | "playing" | "paused" | "failed"
  >("idle");
  const [at, setAt] = useState(0);
  const player = useRef<HTMLAudioElement | null>(null);
  const gone = useRef(false);
  const turn = useRef({
    pause: () => {
      player.current?.pause();
      setState((s) => (s === "playing" ? "paused" : s));
    },
  });
  useEffect(() => {
    gone.current = false;
    const mine = turn.current;
    return () => {
      gone.current = true;
      if (heard === mine) heard = null;
      const p = player.current;
      if (!p) return;
      p.pause();
      URL.revokeObjectURL(p.src);
      player.current = null;
    };
  }, []);

  const tap = async () => {
    if (state === "loading") return;
    if (state === "playing") {
      player.current?.pause();
      return setState("paused");
    }
    take(turn.current);
    try {
      if (!player.current) {
        setState("loading");
        const blob = await load();
        if (gone.current) return;
        // Something else was started while it loaded.
        if (heard !== turn.current) return setState("idle");
        const p = new Audio(URL.createObjectURL(blob));
        p.addEventListener("timeupdate", () => setAt(p.currentTime));
        p.addEventListener("ended", () => {
          setAt(0);
          setState("idle");
        });
        player.current = p;
      }
      await player.current.play();
      if (!gone.current) setState("playing");
    } catch (e) {
      console.warn("voice", e);
      if (gone.current) return;
      if (player.current) URL.revokeObjectURL(player.current.src);
      player.current = null;
      setState("failed");
    }
  };
  const playing = state === "playing";
  const bars = shape(seconds + (number ?? 0));
  const reached = (at / Math.max(1, seconds)) * bars.length;
  return (
    <button
      type="button"
      className="voice-bar"
      aria-label={`${number ? `${t("voiceNumber", { n: number })}, ` : ""}${t(playing ? "voicePause" : "voiceListen")}, ${clockOf(seconds * 1000)}`}
      aria-busy={state === "loading" || undefined}
      onClick={() => void tap()}
    >
      <i className="voice-dot small">
        {playing ? (
          <PauseIcon size={18} weight="fill" aria-hidden />
        ) : (
          <PlayIcon size={18} weight="fill" aria-hidden />
        )}
      </i>
      {state === "failed" ? (
        <span className="err" role="alert">
          {t("voiceFailed")}
        </span>
      ) : (
        <span className="bars" aria-hidden>
          {bars.map((v, i) => (
            <i
              key={i}
              className={i < reached ? "heard" : ""}
              style={{ height: `${v * 100}%` }}
            />
          ))}
        </span>
      )}
      <time dir="ltr">
        {clockOf((playing || state === "paused" ? at : seconds) * 1000)}
      </time>
    </button>
  );
}

/** The recordings of an instruction that was sent. */
export function InstructionVoice({
  instruction,
}: {
  instruction: Instruction;
}) {
  const { api } = useSession();
  const all = recordingsOf(instruction);
  if (!all.length) return null;
  return (
    <ul className="box voice-list sent">
      {all.map((r, i) => (
        <li key={r.file}>
          <VoiceBar
            number={all.length > 1 ? i + 1 : undefined}
            seconds={r.seconds}
            load={() => api.readFile(r.file)}
          />
        </li>
      ))}
    </ul>
  );
}
