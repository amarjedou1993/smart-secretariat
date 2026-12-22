import {
  CheckIcon,
  ClockCounterClockwiseIcon,
  PencilSimpleIcon,
  RepeatIcon,
  XIcon,
} from "../../ui/icons";
import { HolidayNote } from "../protocol";
import { useState } from "react";
import { useNow } from "../../app/clock";
import { useSettings, useVisitorCategories } from "../../app/data";
import { useSession } from "../../app/session";
import { useHead } from "../../app/words";
import { isVisit, sharedAppointment } from "../../data/events";
import { type Appointment, endOf } from "../../data/models";
import { useI18n } from "../../i18n";
import { dateValue, fromValues, prayerClash, timeValue } from "../../lib/time";
import { Button, Dialog, Pill, useAct, useSubmit, FactBox } from "../../ui/kit";
import { AppointmentPill } from "../events";
import { SpeechBox } from "../speeches/speech";
import { AppointmentEditor } from "./AppointmentEditor";
import { MomentField } from "../../ui/moment";

export function AppointmentDetail({
  appointment: a,
  onClose,
}: {
  appointment: Appointment;
  onClose: () => void;
}) {
  const { t, longDay, range, duration, dayTime } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const now = useNow();
  const head = useHead();
  const category = useVisitorCategories().byId.get(a.categoryId);
  const [step, setStep] = useState<"edit" | "move" | "cancel" | null>(null);
  const live = a.status === "scheduled";
  const running = live && a.start <= now && now < endOf(a);

  if (step === "edit")
    return <AppointmentEditor existing={a} onClose={onClose} />;
  if (step === "move") return <MoveDialog appointment={a} onClose={onClose} />;
  if (step === "cancel")
    return (
      <CancelDialog
        appointment={a}
        onBack={() => setStep(null)}
        onClose={onClose}
      />
    );

  return (
    <Dialog
      narrow
      title={t(
        running
          ? "statusNow"
          : live
            ? "statusUpcoming"
            : a.status === "done"
              ? "statusDone"
              : "statusCancelled",
      )}
      onClose={onClose}
    >
      <div className="detail">
        <p className="chips">
          <AppointmentPill appointment={a} category={category} />
          {a.seriesId && <Pill icon={RepeatIcon}>{t("seriesBadge")}</Pill>}
        </p>
        <h3 dir="auto">{a.visitorName}</h3>
        {a.organisation && (
          <p className="muted" dir="auto">
            {a.organisation}
          </p>
        )}
        <FactBox>
          <p className="detail-time">
            <small>{longDay(a.start)}</small>
            {range(a.start, endOf(a))}
          </p>
        </FactBox>
        <FactBox
          facts={[
            [
              t(isVisit(a) ? "subjectLabel" : "eventNotes"),
              isVisit(a) ? a.subject : a.notes,
            ],
            [
              t("locationLabel"),
              a.location ||
                (!isVisit(a)
                  ? ""
                  : a.hostId === "minister"
                    ? t("defaultLocation")
                    : head),
            ],
            [t("durationLabel"), duration(a.minutes)],
            [
              t("reschedule"),
              a.rescheduledFrom &&
                t("rescheduledFrom", { time: dayTime(a.rescheduledFrom) }),
            ],
          ]}
        />
        <SpeechBox event={sharedAppointment(a)} />
        {live && (
          <div className="detail-acts">
            {a.start <= now && (
              <Button
                icon={CheckIcon}
                wide
                onClick={() =>
                  void act(
                    () => api.completeAppointment(a),
                    t("statusDone"),
                  ).then((ok) => ok && onClose())
                }
              >
                {t("markDone")}
              </Button>
            )}
            <Button
              kind={a.start <= now ? "outline" : "primary"}
              icon={ClockCounterClockwiseIcon}
              wide
              onClick={() => setStep("move")}
            >
              {t("reschedule")}
            </Button>
            <Button
              kind="ghost"
              icon={PencilSimpleIcon}
              wide
              onClick={() => setStep("edit")}
            >
              {t("edit")}
            </Button>
            <Button
              kind="danger"
              icon={XIcon}
              wide
              onClick={() => setStep("cancel")}
            >
              {t("cancelAppointment")}
            </Button>
          </div>
        )}
      </div>
    </Dialog>
  );
}

function MoveDialog({
  appointment: a,
  onClose,
}: {
  appointment: Appointment;
  onClose: () => void;
}) {
  const { t, dayTime, hm } = useI18n();
  const { api } = useSession();
  const settings = useSettings();
  const [date, setDate] = useState(dateValue(a.start));
  const [time, setTime] = useState(timeValue(a.start));
  const { busy, submit } = useSubmit(onClose);
  const start = fromValues(date, time);
  const clash = start && prayerClash(start, a.minutes, settings);
  const error = !start
    ? t("webErrTime")
    : clash
      ? t("errPrayerClash", { start: hm(clash.start), end: hm(clash.end) })
      : undefined;
  return (
    <Dialog
      narrow
      title={t("rescheduleTitle")}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() =>
            start &&
            !error &&
            void submit(
              () => api.reschedule(a, start),
              t("appointmentMovedTo", { time: dayTime(start) }),
            )
          }
        >
          {t("save")}
        </Button>
      }
    >
      <div className="form">
        <p>
          <b style={{ fontWeight: 600 }}>{a.visitorName}</b> ·{" "}
          <span className="muted">{dayTime(a.start)}</span>
        </p>
        <MomentField
          label={t("meetingWhen")}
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
      </div>
    </Dialog>
  );
}

function CancelDialog({
  appointment: a,
  onBack,
  onClose,
}: {
  appointment: Appointment;
  onBack: () => void;
  onClose: () => void;
}) {
  const { t, dayTime } = useI18n();
  const { api } = useSession();
  const { busy, submit } = useSubmit(onClose);
  const cancel = (series: boolean) =>
    void submit(
      () => api.cancelAppointment(a, series),
      t("appointmentCancelledTitle"),
    );
  return (
    <Dialog
      narrow
      title={t("cancelAppointment")}
      onClose={onBack}
      foot={
        <>
          <Button kind="ghost" onClick={onBack}>
            {t("back")}
          </Button>
          {a.seriesId && (
            <Button kind="ghost" busy={busy} onClick={() => cancel(true)}>
              {t("seriesCancelAll")}
            </Button>
          )}
          <Button
            kind="danger"
            icon={XIcon}
            busy={busy}
            onClick={() => cancel(false)}
          >
            {t(a.seriesId ? "seriesCancelOne" : "cancelAppointment")}
          </Button>
        </>
      }
    >
      <p>{t("cancelAppointmentConfirm", { name: a.visitorName })}</p>
      <p className="muted">{dayTime(a.start)}</p>
    </Dialog>
  );
}
