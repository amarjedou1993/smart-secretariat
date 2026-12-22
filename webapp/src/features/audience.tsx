import {
  CalendarBlankIcon,
  CalendarCheckIcon,
  CheckIcon,
  ClockClockwiseIcon,
  LightningIcon,
  TimerIcon,
  UsersFourIcon,
  XIcon,
} from "../ui/icons";
import { HolidayNote } from "./protocol";
import { useState } from "react";
import { useNow } from "../app/clock";
import { useOrgans, usePeople, usePresence, useSettings } from "../app/data";
import { useSession } from "../app/session";
import type { AudienceRequest, AudienceStatus } from "../data/models";
import { useI18n } from "../i18n";
import {
  addMinutes,
  dateValue,
  fromValues,
  nextSlot,
  prayerClash,
  timeValue,
} from "../lib/time";
import {
  Button,
  Chips,
  Dialog,
  Fact,
  Field,
  Pill,
  Portrait,
  type Tone,
  useSubmit,
  FactBox,
} from "../ui/kit";
import { NoteDialog } from "../ui/NoteDialog";
import { monogram } from "./meetings/meeting";
import { MomentField } from "../ui/moment";

const statusKey: Record<AudienceStatus, [string, Tone]> = {
  pending: ["audiencePending", "muted"],
  accepted: ["audienceAccepted", "ok"],
  proposed: ["audienceProposed", "accent"],
  declined: ["audienceDeclined", "urgent"],
  cancelled: ["audienceCancelled", "muted"],
};

export function Requester({ request: r }: { request: AudienceRequest }) {
  const { pick } = useI18n();
  const person = usePeople().data?.find((p) => p.id === r.fromPersonId);
  const presence = usePresence()[r.fromPersonId];
  return (
    <div className="person-line">
      <Portrait person={person} name={r.fromName} presence={presence} />
      <div>
        <b dir="auto">{r.fromName}</b>
        <small>{pick(r.fromTitleFr, r.fromTitleAr)}</small>
      </div>
    </div>
  );
}

/** Above its subject, for a meeting asked for. */
export function MeetingKicker({ request: r }: { request: AudienceRequest }) {
  const { t } = useI18n();
  if (r.kind !== "meeting") return null;
  return (
    <p className="kicker with-icon tone-accent">
      <UsersFourIcon size={15} aria-hidden />
      {t("meetingRequestBadge")}
    </p>
  );
}

export function RequestFacts({
  request: r,
  all,
}: {
  request: AudienceRequest;
  all?: boolean;
}) {
  const { t, duration, dayTime } = useI18n();
  const [word, tone] = statusKey[r.status];
  return (
    <>
      <p
        className="facts"
        style={{ alignItems: "center", marginBlockStart: 10 }}
      >
        {r.status !== "pending" && <Pill tone={tone}>{t(word)}</Pill>}
        {r.urgent && (
          <Fact icon={LightningIcon} tone="urgent" filled>
            {t("audienceUrgent")}
          </Fact>
        )}
        <Fact icon={TimerIcon} dark>
          {duration(r.minutes)}
        </Fact>
        {r.status === "accepted" && r.scheduledStart && (
          <Fact icon={CalendarCheckIcon} tone="ok">
            {t("acceptedFor", { when: dayTime(r.scheduledStart) })}
          </Fact>
        )}
        {r.status === "proposed" && r.scheduledStart && (
          <Fact icon={CalendarBlankIcon}>
            {t("proposedFor", { when: dayTime(r.scheduledStart) })}
          </Fact>
        )}
      </p>
      {!all && r.status === "pending" && r.preferred.length > 0 && (
        <p className="facts" style={{ marginBlockStart: 12 }}>
          {r.preferred.slice(0, 1).map((d) => (
            <Fact key={d.getTime()} icon={CalendarBlankIcon} dark>
              {dayTime(d)}
            </Fact>
          ))}
        </p>
      )}
    </>
  );
}

export function MeetingWith({ request: r }: { request: AudienceRequest }) {
  const { pick } = useI18n();
  const organs = useOrgans().data ?? [];
  const people = usePeople().data ?? [];
  if (r.kind !== "meeting") return null;
  const asked = organs.filter((o) => r.organIds.includes(o.id));
  const guests = people.filter((p) => r.attendeeIds.includes(p.id));
  if (!asked.length && !guests.length) return null;
  return (
    <ul className="with-list">
      {asked.map((o) => (
        <li key={o.id} className="organ-chip">
          <i aria-hidden>{monogram(o)}</i>
          <span className="clip">{pick(o.nameFr, o.nameAr)}</span>
        </li>
      ))}
      {guests.map((p) => (
        <li key={p.id} title={p.fullName}>
          <Portrait person={p} name={p.fullName} />
          <span className="sr">{p.fullName}</span>
        </li>
      ))}
    </ul>
  );
}

export function RequestDetail({
  request: r,
  onDone,
}: {
  request: AudienceRequest;
  onDone?: () => void;
}) {
  const { t, dayTime } = useI18n();
  const { api } = useSession();
  const [asking, setAsking] = useState<"accept" | "propose" | "decline" | null>(
    null,
  );
  const close = () => setAsking(null);
  return (
    <div>
      <Requester request={r} />
      <MeetingKicker request={r} />
      <h3 dir="auto" className="detail-title">
        {r.subject}
      </h3>
      <RequestFacts request={r} all />
      <MeetingWith request={r} />
      <FactBox
        facts={[
          [
            t("webWishedTimes"),
            r.status === "pending" &&
              r.preferred.length > 0 &&
              r.preferred.map((d) => dayTime(d)).join("\n"),
          ],
          [t("noteFrom", { name: r.fromName }), r.requesterNote],
          [t("noteFrom", { name: r.decidedBy ?? "" }), r.note],
        ]}
      />
      {(r.status === "pending" || r.status === "proposed") && (
        <div className="detail-acts row">
          {r.status === "pending" && (
            <Button
              icon={r.kind === "meeting" ? UsersFourIcon : CheckIcon}
              className="alone"
              onClick={() => setAsking("accept")}
            >
              {t(r.kind === "meeting" ? "convokeAction" : "accept")}
            </Button>
          )}
          <Button
            kind="outline"
            icon={ClockClockwiseIcon}
            onClick={() => setAsking("propose")}
          >
            {t("proposeTime")}
          </Button>
          <Button kind="ghost" onClick={() => setAsking("decline")}>
            {t("decline")}
          </Button>
        </div>
      )}
      {(asking === "accept" || asking === "propose") && (
        <TimeDialog
          request={r}
          accept={asking === "accept"}
          onClose={close}
          onDone={onDone}
        />
      )}
      {asking === "decline" && (
        <NoteDialog
          title={t("declineAudienceTitle")}
          label={t("optionalNote")}
          hint={t("optionalNoteHint")}
          action={t("decline")}
          icon={XIcon}
          danger
          done={t("audienceDeclined")}
          onSend={(note) => api.declineAudience(r, note)}
          onClose={close}
        />
      )}
    </div>
  );
}

/** Accepts at one of the wished times, or answers with another one. */
export function TimeDialog({
  request: r,
  accept,
  onClose,
  onDone,
}: {
  request: AudienceRequest;
  accept: boolean;
  onClose: () => void;
  onDone?: () => void;
}) {
  const { t, dayTime, hm } = useI18n();
  const { api } = useSession();
  const settings = useSettings();
  const now = useNow();
  const wished = r.preferred.filter((d) => d > now);
  const [pick, setPick] = useState<number>(accept && wished.length ? 0 : -1);
  const first = nextSlot(now);
  const [date, setDate] = useState(dateValue(first));
  const [time, setTime] = useState(timeValue(first));
  const [note, setNote] = useState("");
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(() => {
    onClose();
    onDone?.();
  });
  const start = pick >= 0 ? wished[pick] : fromValues(date, time);
  const clash = start && prayerClash(start, r.minutes, settings);
  const error = !start
    ? t("webErrTime")
    : clash
      ? t("errPrayerClash", { start: hm(clash.start), end: hm(clash.end) })
      : undefined;
  const meeting = r.kind === "meeting";
  const title = accept
    ? meeting
      ? "acceptMeetingTitle"
      : "acceptAudienceTitle"
    : "proposeAudienceTitle";
  return (
    <Dialog
      narrow
      title={t(title)}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() => {
            setTried(true);
            if (error || !start) return;
            void submit(
              () =>
                accept
                  ? api.acceptAudience(r, start, note)
                  : api.proposeAudience(r, start, note),
              accept
                ? t("acceptedFor", { when: dayTime(start) })
                : t("proposedFor", { when: dayTime(start) }),
            );
          }}
        >
          {t(accept ? (meeting ? "convokeAction" : "accept") : "send")}
        </Button>
      }
    >
      <div className="form">
        <p>
          <b style={{ fontWeight: 600 }}>{r.fromName}</b>
          <br />
          <span className="muted">
            {r.subject} · {t("minutesShort", { count: r.minutes })}
          </span>
        </p>
        {wished.length > 0 && (
          <Chips
            label={t("chooseTime")}
            value={pick}
            onChange={setPick}
            options={[
              ...wished.map((d, i) => ({ value: i, label: dayTime(d) })),
              { value: -1, label: t("otherTime") },
            ]}
          />
        )}
        {pick < 0 && (
          <MomentField
            label={t("meetingWhen")}
            min={dateValue(now)}
            date={date}
            onDate={setDate}
            time={time}
            onTime={setTime}
          />
        )}
        {(tried || clash) && error && (
          <p className="err" role="alert">
            {error}
          </p>
        )}
        <HolidayNote start={start} />
        {start && !clash && (
          <p className="muted" style={{ fontSize: "0.875rem" }}>
            {hm(start)} – {hm(addMinutes(start, r.minutes))}
          </p>
        )}
        <Field
          multiline
          label={t("optionalNote")}
          placeholder={t("optionalNoteHint")}
          maxLength={500}
          value={note}
          onChange={setNote}
        />
      </div>
    </Dialog>
  );
}
