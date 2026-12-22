import {
  CalendarBlankIcon,
  CheckIcon,
  ClockCounterClockwiseIcon,
  PlusIcon,
  XIcon,
} from "../ui/icons";
import { HolidayNote } from "./protocol";
import { useState } from "react";
import { useNow } from "../app/clock";
import { useModules, useOrgans, useSettings } from "../app/data";
import { useSession } from "../app/session";
import type { AudienceRequest, OfficeId, Person } from "../data/models";
import { useI18n } from "../i18n";
import {
  addDays,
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
  Field,
  SwitchRow,
  useAct,
  useSubmit,
} from "../ui/kit";
import { PeoplePicker } from "../ui/PeoplePicker";
import { MeetingWith, RequestFacts } from "./audience";
import { MomentField } from "../ui/moment";

/** A date and a time, refused during the Friday prayer. */
function useMoment(first: Date, minutes: number) {
  const { t, hm } = useI18n();
  const settings = useSettings();
  const [date, setDate] = useState(dateValue(first));
  const [time, setTime] = useState(timeValue(first));
  const start = fromValues(date, time);
  const clash = start && prayerClash(start, minutes, settings);
  const error = !start
    ? t("webErrTime")
    : clash
      ? t("errPrayerClash", { start: hm(clash.start), end: hm(clash.end) })
      : undefined;
  const fields = (
    <>
      <MomentField
        label={t("meetingWhen")}
        min={dateValue(new Date())}
        date={date}
        onDate={setDate}
        time={time}
        onTime={setTime}
      />
      {error && (
        <p className="err" role="alert">
          {error}
        </p>
      )}
      <HolidayNote start={start} />
    </>
  );
  return { start: error ? null : start, fields };
}

/** A member of staff asks the Minister or the SG for an audience, or a meeting. */
export function RequestForm({
  me,
  kind,
  onClose,
}: {
  me: Person;
  kind: AudienceRequest["kind"];
  onClose: () => void;
}) {
  const { t, pick, dayTime, duration } = useI18n();
  const { api } = useSession();
  const on = useModules();
  const now = useNow();
  const meeting = kind === "meeting";
  const organs = useOrgans().data ?? [];
  const [host, setHost] = useState<OfficeId>("minister");
  const [subject, setSubject] = useState("");
  const [urgent, setUrgent] = useState(false);
  const [minutes, setMinutes] = useState(meeting ? 60 : 30);
  const [preferred, setPreferred] = useState<Date[]>([]);
  const [adding, setAdding] = useState(false);
  const [organIds, setOrganIds] = useState<string[]>([]);
  const [attendeeIds, setAttendeeIds] = useState<string[]>([]);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  const send = () => {
    setTried(true);
    if (!subject.trim()) return;
    void submit(
      () =>
        api.requestAudience(me, {
          kind,
          host,
          subject,
          urgent,
          minutes,
          preferred,
          organIds,
          attendeeIds,
        }),
      t("requestSent", { head: t(host === "sg" ? "headSg" : "headMinister") }),
    );
  };
  return (
    <Dialog
      title={t(meeting ? "requestMeeting" : "requestAudience")}
      onClose={onClose}
      foot={
        <Button busy={busy} onClick={send}>
          {t("sendRequest")}
        </Button>
      }
    >
      <div className="form">
        {on("sgOffice") && me.role !== "secretaryGeneral" && (
          <Chips
            label={t("requestWithWhom")}
            value={host}
            onChange={setHost}
            options={[
              { value: "minister", label: t("officeMinister") },
              { value: "sg", label: t("officeSg") },
            ]}
          />
        )}
        <Field
          multiline
          label={t(meeting ? "meetingTitleLabel" : "audienceSubject")}
          placeholder={t(
            meeting ? "meetingRequestSubjectHint" : "audienceSubjectHint",
          )}
          maxLength={300}
          value={subject}
          onChange={setSubject}
          error={
            tried && !subject.trim()
              ? t(meeting ? "errMeetingSubject" : "webErrSubject")
              : undefined
          }
        />
        {meeting && on("organs") && organs.length > 0 && (
          <fieldset className="field">
            <legend>{t("bodiesLabel")}</legend>
            <div className="chips">
              {organs.map((o) => (
                <button
                  key={o.id}
                  type="button"
                  className="chip"
                  aria-pressed={organIds.includes(o.id)}
                  onClick={() =>
                    setOrganIds(
                      organIds.includes(o.id)
                        ? organIds.filter((x) => x !== o.id)
                        : [...organIds, o.id],
                    )
                  }
                >
                  {pick(o.nameFr, o.nameAr)}
                </button>
              ))}
            </div>
          </fieldset>
        )}
        {meeting && (
          <PeoplePicker
            label={t("attendeesWanted")}
            except={me.id}
            value={attendeeIds}
            onChange={setAttendeeIds}
          />
        )}
        <SwitchRow
          label={t("audienceUrgent")}
          on={urgent}
          onChange={setUrgent}
        />
        <Chips
          label={t("audienceDuration")}
          value={minutes}
          onChange={setMinutes}
          options={(meeting ? [30, 60, 90, 120] : [15, 30, 45, 60]).map(
            (n) => ({ value: n, label: duration(n) }),
          )}
        />
        <fieldset className="field">
          <legend>{t("preferredTimes")}</legend>
          <div className="chips">
            {preferred.map((d) => (
              <button
                key={d.getTime()}
                type="button"
                className="chip"
                aria-label={t("webRemove", { name: dayTime(d) })}
                onClick={() => setPreferred(preferred.filter((x) => x !== d))}
              >
                <CalendarBlankIcon size={15} aria-hidden />
                {dayTime(d)}
                <XIcon size={14} aria-hidden />
              </button>
            ))}
            {preferred.length < 2 && !adding && (
              <button
                type="button"
                className="chip"
                onClick={() => setAdding(true)}
              >
                <PlusIcon size={15} aria-hidden />
                {t("addTime")}
              </button>
            )}
          </div>
          {adding && (
            <AddTime
              first={
                preferred.length
                  ? addDays(preferred[0], 1)
                  : nextSlot(addDays(now, 1))
              }
              minutes={minutes}
              onAdd={(d) => {
                if (!preferred.some((x) => x.getTime() === d.getTime()))
                  setPreferred([...preferred, d]);
                setAdding(false);
              }}
            />
          )}
        </fieldset>
      </div>
    </Dialog>
  );
}

function AddTime({
  first,
  minutes,
  onAdd,
}: {
  first: Date;
  minutes: number;
  onAdd: (d: Date) => void;
}) {
  const { t } = useI18n();
  const { start, fields } = useMoment(first, minutes);
  return (
    <div className="inner add-time">
      {fields}
      <Button
        kind="outline"
        icon={CheckIcon}
        onClick={() => start && onAdd(start)}
      >
        {t("webAdd")}
      </Button>
    </div>
  );
}

/** « Not then: rather on Tuesday at ten. » */
function OtherTime({
  request: r,
  onClose,
}: {
  request: AudienceRequest;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api } = useSession();
  const [note, setNote] = useState("");
  const { start, fields } = useMoment(
    r.scheduledStart ? addDays(r.scheduledStart, 1) : nextSlot(new Date()),
    r.minutes,
  );
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      narrow
      title={t("askAnotherTime")}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() =>
            start &&
            void submit(
              () => api.askAnotherTime(r, start, note),
              t("audiencePending"),
            )
          }
        >
          {t("send")}
        </Button>
      }
    >
      <div className="form">
        {fields}
        <Field
          multiline
          label={t("optionalNote")}
          maxLength={500}
          value={note}
          onChange={setNote}
        />
      </div>
    </Dialog>
  );
}

/** One's own request, with what is left to answer. */
export function MyRequest({ request: r }: { request: AudienceRequest }) {
  const { t, dayTime } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const [asking, setAsking] = useState(false);
  const confirm = () =>
    void (r.kind === "meeting" && r.scheduledStart
      ? // Only the office convenes a meeting: it gets the agreed time back.
        act(
          () => api.askAnotherTime(r, r.scheduledStart!, ""),
          t("audiencePending"),
        )
      : act(() => api.confirmAudience(r), t("audienceAccepted")));
  return (
    <article className="item-card">
      <h3 dir="auto">{r.subject}</h3>
      <MeetingWith request={r} />
      <RequestFacts request={r} />
      <p className="facts">
        {t(r.hostId === "sg" ? "officeSg" : "officeMinister")} ·{" "}
        {t("requestedAt", { when: dayTime(r.createdAt) })}
      </p>
      {r.note && (
        <p className="quote" dir="auto">
          {r.note}
        </p>
      )}
      {r.status === "proposed" && (
        <div className="acts">
          <Button icon={CheckIcon} onClick={confirm}>
            {t("confirmTime")}
          </Button>
          <Button
            kind="ghost"
            icon={ClockCounterClockwiseIcon}
            onClick={() => setAsking(true)}
          >
            {t("askAnotherTime")}
          </Button>
        </div>
      )}
      {r.status === "pending" && (
        <div className="acts">
          <Button
            kind="ghost"
            onClick={() =>
              void act(() => api.cancelAudience(r), t("audienceCancelled"))
            }
          >
            {t("cancelRequest")}
          </Button>
        </div>
      )}
      {asking && <OtherTime request={r} onClose={() => setAsking(false)} />}
    </article>
  );
}
