import { WarningIcon } from "../../ui/icons";
import { useState } from "react";
import { useNow } from "../../app/clock";
import {
  useAppointments,
  useModules,
  useSettings,
  useVisitorCategories,
} from "../../app/data";
import { useUpcoming } from "../../app/entrusted";
import { useSession } from "../../app/session";
import {
  type Appointment,
  endOf,
  type EventKind,
  eventKinds,
  type OfficeId,
} from "../../data/models";
import { useI18n } from "../../i18n";
import {
  addMinutes,
  dateValue,
  fromValues,
  nextSlot,
  prayerClash,
  repeatDates,
  timeValue,
} from "../../lib/time";
import {
  Button,
  Chips,
  Dialog,
  Field,
  FieldGroup,
  SwitchRow,
  categoryIcon,
  useSubmit,
} from "../../ui/kit";
import { CategoryDetail, kinds, SpeechSwitch, UrgencyChoice } from "../events";
import { HolidayNote } from "../protocol";
import { MomentField } from "../../ui/moment";

const durations = [15, 30, 45, 60, 90];
type Every = "none" | "daily" | "weekly";

export interface AppointmentPreset {
  visitorName: string;
  organisation: string;
  categoryId: string;
  subject: string;
  categoryDetail?: string;
  urgent?: boolean;
}

export function AppointmentEditor({
  existing: a,
  preset,
  start: suggested,
  eventsFor,
  onClose,
}: {
  existing?: Appointment;
  preset?: AppointmentPreset;
  start?: Date;
  /** The office whose events these are, for staff entrusted with them: no visits. */
  eventsFor?: OfficeId;
  onClose: () => void;
}) {
  const { t, pick, duration, hm, range } = useI18n();
  const { api, office } = useSession();
  const settings = useSettings();
  const on = useModules();
  const wall = on("wall");
  const now = useNow();
  const { list } = useVisitorCategories();
  const initial = a?.start ?? suggested ?? nextSlot(now);
  const [name, setName] = useState(a?.visitorName ?? preset?.visitorName ?? "");
  const [organisation, setOrganisation] = useState(
    a?.organisation ?? preset?.organisation ?? "",
  );
  const [categoryId, setCategory] = useState<string | null>(
    a?.categoryId ?? preset?.categoryId ?? null,
  );
  const [kind, setKind] = useState<EventKind>(
    a?.kind ?? (eventsFor ? "mission" : "visit"),
  );
  const [detail, setDetail] = useState(
    a?.categoryDetail ?? preset?.categoryDetail ?? "",
  );
  const [urgent, setUrgent] = useState(!!(a?.urgent ?? preset?.urgent));
  const [speechWanted, setSpeechWanted] = useState(!!a?.speechWanted);
  const [notes, setNotes] = useState(a?.notes ?? "");
  const visit = kind === "visit";
  const needsDetail =
    visit && !!list.find((c) => c.id === categoryId)?.needsDetail;
  const [subject, setSubject] = useState(a?.subject ?? preset?.subject ?? "");
  const [place, setPlace] = useState(a?.location ?? "");
  const [date, setDate] = useState(dateValue(initial));
  const [time, setTime] = useState(timeValue(initial));
  const [minutes, setMinutes] = useState(a?.minutes ?? 30);
  const [onWall, setOnWall] = useState(a?.onWall ?? false);
  const [every, setEvery] = useState<Every>("none");
  const [times, setTimes] = useState(4);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);

  const start = fromValues(date, time);
  const starts = start ? repeatDates(start, every, times) : [];
  const clash = starts
    .map((s) => prayerClash(s, minutes, settings))
    .find(Boolean);
  const own = useAppointments(start ?? now, 1, !eventsFor).data ?? [];
  const shared = useUpcoming(eventsFor ?? office).data ?? [];
  const taken = eventsFor
    ? shared
    : own
        .filter((o) => o.status === "scheduled")
        .map((o) => ({ ...o, title: o.visitorName }));
  const other =
    start &&
    taken.find(
      (o) =>
        o.id !== a?.id &&
        o.start < addMinutes(start, minutes) &&
        endOf(o) > start,
    );
  const whenError = !start
    ? t("webErrTime")
    : clash
      ? t("errPrayerClash", { start: hm(clash.start), end: hm(clash.end) })
      : undefined;

  const speeches = on("speeches");
  const title = visit
    ? a
      ? "editAppointment"
      : preset
        ? "giveAppointment"
        : "newAppointment"
    : a
      ? "eventEdit"
      : "eventNew";

  const save = () => {
    setTried(true);
    if (!name.trim() || (visit && !categoryId) || !start || whenError) return;
    const draft = {
      hostId: a?.hostId ?? eventsFor ?? office,
      visitorName: name,
      location: place,
      start,
      minutes,
      kind,
      urgent,
      speechWanted: speeches && speechWanted,
      // What belongs to the other kind is not kept by mistake.
      organisation: visit ? organisation : "",
      categoryId: (visit && categoryId) || "",
      categoryDetail: needsDetail ? detail : "",
      subject: visit ? subject : "",
      notes: visit ? "" : notes,
      onWall: visit && onWall,
    };
    void submit(
      () =>
        a
          ? api.editAppointment(a, draft)
          : api.createAppointments(draft, starts),
      starts.length > 1 ? t("repeatCreated", { n: starts.length }) : t("saved"),
    );
  };

  return (
    <Dialog
      title={t(title)}
      onClose={onClose}
      foot={
        <Button busy={busy} onClick={save}>
          {t("save")}
        </Button>
      }
    >
      <div className="form">
        {!preset && (
          <Chips
            label={t("kindLabel")}
            value={kind}
            onChange={(k) => {
              setKind(k);
              if (k !== "visit") setEvery("none");
            }}
            options={eventKinds
              .filter((k) => k !== "visit" || !eventsFor)
              .map((k) => ({
                value: k,
                label: t(kinds[k][0]),
                icon: kinds[k][1],
              }))}
          />
        )}
        <Field
          label={t(visit ? "visitorNameLabel" : "eventTitleLabel")}
          maxLength={120}
          autoComplete="off"
          value={name}
          onChange={setName}
          error={
            tried && !name.trim()
              ? t(visit ? "errVisitorName" : "errEventTitle")
              : undefined
          }
        />
        <MomentField
          label={t("meetingWhen")}
          date={date}
          onDate={setDate}
          time={time}
          onTime={setTime}
        />
        <Chips
          label={t("durationLabel")}
          value={minutes}
          onChange={setMinutes}
          options={[...new Set([...durations, minutes])]
            .sort((x, y) => x - y)
            .map((m) => ({ value: m, label: duration(m) }))}
        />
        {whenError && (tried || clash) && (
          <p className="note tone-urgent" role="alert">
            <WarningIcon size={18} aria-hidden />
            {whenError}
          </p>
        )}
        <HolidayNote start={start} />
        {other && !whenError && (
          <p className="note tone-accent" role="status">
            <WarningIcon size={18} aria-hidden />
            {other.title === undefined
              ? t("agendaConflictBusy", {
                  time: range(other.start, endOf(other)),
                })
              : t("agendaConflict", {
                  name: other.title,
                  time: range(other.start, endOf(other)),
                })}
          </p>
        )}
        <UrgencyChoice urgent={urgent} onChange={setUrgent} />
        {visit && (
          <>
            <Chips
              label={t("visitorCategoryLabel")}
              value={categoryId}
              onChange={setCategory}
              error={tried && !categoryId ? t("chooseCategory") : undefined}
              options={list.map((c) => ({
                value: c.id,
                label: pick(c.nameFr, c.nameAr),
                icon: categoryIcon(c),
              }))}
            />
            {needsDetail && (
              <CategoryDetail value={detail} onChange={setDetail} />
            )}
          </>
        )}
        <FieldGroup>
          {visit && (
            <>
              <Field
                label={t("organisationLabel")}
                maxLength={120}
                autoComplete="off"
                value={organisation}
                onChange={setOrganisation}
              />
              <Field
                label={t("subjectLabel")}
                maxLength={200}
                autoComplete="off"
                value={subject}
                onChange={setSubject}
              />
            </>
          )}
          <Field
            label={t("locationLabel")}
            maxLength={120}
            autoComplete="off"
            value={place}
            onChange={setPlace}
          />
        </FieldGroup>
        {!visit && (
          <Field
            multiline
            label={t("eventNotesLabel")}
            maxLength={1000}
            value={notes}
            onChange={setNotes}
          />
        )}
        {speeches && (
          <SpeechSwitch on={speechWanted} onChange={setSpeechWanted} />
        )}
        {!a && visit && (
          <Chips
            label={t("repeatLabel")}
            value={every}
            onChange={setEvery}
            options={[
              { value: "none", label: t("repeatNone") },
              { value: "daily", label: t("repeatDaily") },
              { value: "weekly", label: t("repeatWeekly") },
            ]}
          />
        )}
        {every !== "none" && (
          <Chips
            hideLabel
            label={t("repeatLabel")}
            value={times}
            onChange={setTimes}
            options={[2, 4, 8, 12].map((n) => ({
              value: n,
              label: t("repeatTimes", { n }),
            }))}
          />
        )}
        {wall && visit && (
          <SwitchRow
            label={t("wallShow")}
            hint={t("wallShowHint")}
            on={onWall}
            onChange={setOnWall}
          />
        )}
      </div>
    </Dialog>
  );
}
