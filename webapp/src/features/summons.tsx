import type { Icon } from "../ui/glyph";
import {
  ArrowCounterClockwiseIcon,
  BellIcon,
  BellRingingIcon,
  ClockCountdownIcon,
  HourglassMediumIcon,
  MegaphoneSimpleIcon,
  PersonSimpleWalkIcon,
  ProhibitIcon,
  UserCheckIcon,
  WarningCircleIcon,
  WarningIcon,
} from "../ui/icons";
import { useEffect, useRef, useState } from "react";
import { useMySummons, usePresence } from "../app/data";
import { useRing } from "../app/entrusted";
import { useSession, useUser } from "../app/session";
import { useOfficeName } from "../app/words";
import type {
  Person,
  Summon,
  SummonStatus,
  SummonUrgency,
} from "../data/models";
import { canSummon } from "../data/roles";
import { useI18n } from "../i18n";
import { hush } from "../lib/sounds";
import {
  Button,
  Chips,
  Dialog,
  Field,
  Pill,
  Portrait,
  type Tone,
  useAct,
  useSubmit,
} from "../ui/kit";

const urgencies: Record<SummonUrgency, [string, Tone, Icon]> = {
  normal: ["urgencyNormal", "muted", BellIcon],
  urgent: ["urgencyUrgent", "accent", BellRingingIcon],
  immediate: ["urgencyImmediate", "urgent", WarningCircleIcon],
};
const statuses: Record<SummonStatus, [string, Tone, Icon]> = {
  sent: ["summonStatusSent", "muted", ClockCountdownIcon],
  coming: ["summonStatusComing", "ok", PersonSimpleWalkIcon],
  delayed: ["summonStatusDelayed", "accent", HourglassMediumIcon],
  unavailable: ["summonStatusUnavailable", "urgent", ProhibitIcon],
  arrived: ["summonStatusArrived", "ok", UserCheckIcon],
  cancelled: ["summonStatusCancelled", "muted", ArrowCounterClockwiseIcon],
};

export const summonState = (s: Summon) => statuses[s.status];
export function SummonStatusPill({ summon: s }: { summon: Summon }) {
  const { t } = useI18n();
  const [word, tone, icon] = statuses[s.status];
  return (
    <Pill tone={tone} icon={icon}>
      {t(word, { minutes: s.etaMinutes ?? 10 })}
    </Pill>
  );
}
export function UrgencyPill({ urgency }: { urgency: SummonUrgency }) {
  const { t } = useI18n();
  const [word, tone, icon] = urgencies[urgency];
  return (
    <Pill tone={tone} icon={icon}>
      {t(word)}
    </Pill>
  );
}

/** Whether the signed-in account may call [person]. */
export function useMaySummon() {
  const user = useUser();
  return (p: Person) =>
    canSummon(user.role) && p.canBeSummoned !== false && p.id !== user.personId;
}

export function SummonDialog({
  person: p,
  onClose,
}: {
  person: Person;
  onClose: () => void;
}) {
  const { t, pick } = useI18n();
  const { api, office } = useSession();
  const presence = usePresence()[p.id];
  const [urgency, setUrgency] = useState<SummonUrgency>("normal");
  const [note, setNote] = useState("");
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      narrow
      title={t("summon")}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() =>
            void submit(
              () => api.summon(office, p, urgency, note),
              t("summonSent"),
            )
          }
        >
          {t("send")}
        </Button>
      }
    >
      <div className="form">
        <div className="person-line">
          <Portrait person={p} name={p.fullName} presence={presence} />
          <div>
            <b dir="auto">{p.fullName}</b>
            <small>{pick(p.titleFr, p.titleAr)}</small>
          </div>
        </div>
        {(presence === "away" || presence === "meeting") && (
          <p
            className={`note tone-${presence === "away" ? "urgent" : "accent"}`}
          >
            <WarningIcon size={18} aria-hidden />
            {t(presence === "away" ? "currentlyAway" : "currentlyInMeeting", {
              name: p.fullName,
            })}
          </p>
        )}
        <Chips
          label={t("urgencyLabel")}
          value={urgency}
          onChange={setUrgency}
          options={(Object.keys(urgencies) as SummonUrgency[]).map((u) => ({
            value: u,
            label: t(urgencies[u][0]),
            icon: urgencies[u][2],
          }))}
        />
        <Field
          multiline
          label={t("summonNote")}
          maxLength={300}
          value={note}
          onChange={setNote}
        />
      </div>
    </Dialog>
  );
}

/** Someone is waiting for me: it covers the page until it is answered. */
export function SummonAlert() {
  const { t, hm } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const officeName = useOfficeName();
  const [later, setLater] = useState<string[]>([]);
  const s = useMySummons().find(
    (x) => x.status === "sent" && !later.includes(x.id),
  );
  const id = s?.id;
  const ring = useRing();
  const latest = useRef(ring);
  useEffect(() => {
    latest.current = ring;
  });
  useEffect(() => {
    if (!id) return;
    latest.current("summons");
    return hush;
  }, [id]);
  if (!s) return null;
  const head = t(s.hostId === "sg" ? "headSg" : "headMinister");
  const reply = (status: "coming" | "delayed" | "unavailable", eta?: number) =>
    void act(() => api.answerSummon(s, status, eta));
  return (
    <Dialog
      bare
      narrow
      title={t("summonAlertTitle", { head })}
      onClose={() => setLater([...later, s.id])}
    >
      <div className="call-in" role="alert">
        <span className={`ring tone-${urgencies[s.urgency][1]}`} aria-hidden>
          <MegaphoneSimpleIcon size={34} />
        </span>
        <p className={`kicker tone-${urgencies[s.urgency][1]}`}>
          {t("summonAlertTitle", { head })} · {t(urgencies[s.urgency][0])}
        </p>
        <h2>{t("summonAlertBody", { head })}</h2>
        <p className="muted">
          {[
            s.fromName && t("summonFrom", { name: officeName(s.fromName) }),
            t("sentAt", { time: hm(s.createdAt) }),
          ]
            .filter(Boolean)
            .join(" · ")}
        </p>
        {s.note && (
          <p className="quote" dir="auto">
            {s.note}
          </p>
        )}
        <div className="detail-acts">
          <Button
            tall
            wide
            icon={PersonSimpleWalkIcon}
            onClick={() => reply("coming")}
          >
            {t("replyComing")}
          </Button>
          <Button tall wide kind="outline" onClick={() => reply("delayed", 10)}>
            {t("replyDelayed")}
          </Button>
          <Button tall wide kind="ghost" onClick={() => reply("unavailable")}>
            {t("replyUnavailable")}
          </Button>
        </div>
      </div>
    </Dialog>
  );
}
