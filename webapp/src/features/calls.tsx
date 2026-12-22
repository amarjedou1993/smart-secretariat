import {
  ArrowsInSimpleIcon,
  MicrophoneIcon,
  MicrophoneSlashIcon,
  PhoneDisconnectIcon,
  PhoneIcon,
} from "../ui/icons";
import { useEffect, useState } from "react";
import { type CallState, useCallEngine } from "../app/calls";
import { useModules, usePeople } from "../app/data";
import { useUser } from "../app/session";
import { canPlaceCalls, deskLine } from "../data/lines";
import type { CallStatus, Person } from "../data/models";
import { useI18n } from "../i18n";
import { Button, Dialog, Portrait } from "../ui/kit";

/** « 4:07 »: how long they have been talking. */
export const clockOf = (ms: number) => {
  const s = Math.max(0, Math.floor(ms / 1000));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
};

/** A line's name and portrait, in the reader's language. */
export function useLines() {
  const { t, pick } = useI18n();
  const people = usePeople().data ?? [];
  return (
    line: string,
    name: string,
  ): { name: string; title: string; person?: Person } => {
    if (line === deskLine("minister"))
      return { name: t("callDeskMinister"), title: "" };
    if (line === deskLine("sg")) return { name: t("callDeskSg"), title: "" };
    const person = people.find((p) => p.id === line);
    return {
      name: person?.fullName ?? name,
      title: person ? pick(person.titleFr, person.titleAr) : "",
      person,
    };
  };
}

/** Whether to offer a call to [person]: whoever can open the app has a line. */
export function useMayCall() {
  const user = useUser();
  const on = useModules()("calls");
  return (p: Person) => on && canPlaceCalls(user) && p.id !== user.personId;
}

const endWords: Partial<Record<CallStatus, string>> = {
  declined: "callDeclined",
  missed: "callNoAnswer",
  busy: "callBusy",
  cancelled: "callCancelled",
};

/** Over every page: the call in progress, or a pill once put aside. */
export function CallLayer() {
  const { state } = useCallEngine();
  if (!state) return null;
  return state.minimized ? (
    <CallPill state={state} />
  ) : (
    <CallWindow state={state} />
  );
}

function useTalkTime(state: CallState) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    if (state.phase !== "live") return;
    const id = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(id);
  }, [state.phase]);
  return state.liveSince ? clockOf(now - state.liveSince) : null;
}

function CallWindow({ state: s }: { state: CallState }) {
  const { t } = useI18n();
  const { engine } = useCallEngine();
  const other = useLines()(s.otherLine, s.otherName);
  const talk = useTalkTime(s);
  const over = s.phase === "ended";
  const kicker = over
    ? null
    : s.phase === "live"
      ? t("callLive")
      : t(s.outgoing ? "callOutgoing" : "callIncoming");
  const status = over
    ? t(s.failed ? "webCallNoMic" : (endWords[s.endedAs!] ?? "callEnded"))
    : s.phase === "live"
      ? talk
      : s.phase === "incoming"
        ? t("callFrom", { name: other.name })
        : t(s.phase === "connecting" ? "callConnecting" : "callDialing");
  const label = t(
    s.phase === "incoming"
      ? "callFrom"
      : s.phase === "live"
        ? "callLiveWith"
        : "callTo",
    {
      name: other.name,
    },
  );
  // Escape puts a call aside; it never refuses one by mistake.
  const aside = () => !over && s.phase !== "incoming" && engine.minimize(true);
  return (
    <Dialog bare narrow title={label} onClose={aside}>
      <div className="call-in calling">
        <span
          className={`halo ${s.phase === "incoming" || s.phase === "dialing" ? "ringing" : ""}`}
        >
          <Portrait person={other.person} name={other.name} />
        </span>
        {kicker && <p className="kicker tone-accent">{kicker}</p>}
        <h2 dir="auto">{other.name}</h2>
        {other.title && <p className="muted">{other.title}</p>}
        <p
          className={`call-status ${s.phase === "live" ? "talk" : ""}`}
          role={s.phase === "live" ? "timer" : "status"}
        >
          {status}
        </p>
        {s.phase === "incoming" ? (
          <div className="call-keys two-keys">
            <Button
              tall
              kind="danger"
              icon={PhoneDisconnectIcon}
              onClick={() => engine.hangUp()}
            >
              {t("callDecline")}
            </Button>
            <Button
              tall
              className="go-call"
              icon={PhoneIcon}
              onClick={() => void engine.answer()}
            >
              {t("callAnswer")}
            </Button>
          </div>
        ) : (
          !over && (
            <>
              <div className="call-keys two-keys">
                <Button
                  tall
                  kind="ghost"
                  icon={s.muted ? MicrophoneSlashIcon : MicrophoneIcon}
                  aria-pressed={s.muted}
                  onClick={() => engine.toggleMute()}
                >
                  {t("callMute")}
                </Button>
                <Button
                  tall
                  kind="ghost"
                  icon={ArrowsInSimpleIcon}
                  onClick={() => engine.minimize(true)}
                >
                  {t("callMinimize")}
                </Button>
              </div>
              <Button
                tall
                wide
                className="end-call"
                icon={PhoneDisconnectIcon}
                onClick={() => engine.hangUp()}
              >
                {t("callHangUp")}
              </Button>
            </>
          )
        )}
      </div>
    </Dialog>
  );
}

function CallPill({ state: s }: { state: CallState }) {
  const { t } = useI18n();
  const { engine } = useCallEngine();
  const other = useLines()(s.otherLine, s.otherName);
  const talk = useTalkTime(s);
  return (
    <div
      className="call-pill"
      role="region"
      aria-label={t("callLiveWith", { name: other.name })}
    >
      <button
        type="button"
        onClick={() => engine.minimize(false)}
        title={t("callOpen")}
      >
        <PhoneIcon size={18} weight="fill" aria-hidden />
        <b className="clip">{other.name}</b>
        <span>{talk ?? t("callConnecting")}</span>
        <span className="sr">{t("callOpen")}</span>
      </button>
      <button
        type="button"
        className="hang"
        aria-label={t("callHangUp")}
        title={t("callHangUp")}
        onClick={() => engine.hangUp()}
      >
        <PhoneDisconnectIcon size={18} weight="fill" aria-hidden />
      </button>
    </div>
  );
}
