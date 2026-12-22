import { HolidayNote } from "../protocol";
import { PlusIcon, XIcon } from "../../ui/icons";
import { useState } from "react";
import { useNow } from "../../app/clock";
import { useModules, useOrgans, useSettings } from "../../app/data";
import { useSession } from "../../app/session";
import type { Meeting, MeetingGuest, Organ } from "../../data/models";
import { useI18n } from "../../i18n";
import {
  addDays,
  dateValue,
  fromValues,
  prayerClash,
  timeValue,
} from "../../lib/time";
import {
  Button,
  Chips,
  Dialog,
  Field,
  FieldGroup,
  useSubmit,
} from "../../ui/kit";
import { SpeechSwitch, UrgencyChoice } from "../events";
import { PeoplePicker, useColleagues } from "../../ui/PeoplePicker";
import { MomentField } from "../../ui/moment";

export function MeetingEditor({
  existing: m,
  onClose,
}: {
  existing?: Meeting;
  onClose: () => void;
}) {
  const { t, pick, hm, duration } = useI18n();
  const { api, office } = useSession();
  const now = useNow();
  const settings = useSettings();
  const people = useColleagues();
  const organs = useOrgans().data ?? [];
  const withOrgans = useModules()("organs") && organs.length > 0;
  const [title, setTitle] = useState(m?.title ?? "");
  const [date, setDate] = useState(dateValue(m?.start ?? addDays(now, 1)));
  const [time, setTime] = useState(m ? timeValue(m.start) : "10:00");
  const [minutes, setMinutes] = useState(m?.minutes ?? 60);
  const [location, setLocation] = useState(m?.location ?? "");
  const [invitees, setInvitees] = useState(m?.inviteeIds ?? []);
  const [organIds, setOrganIds] = useState(m?.organIds ?? []);
  const [guests, setGuests] = useState<MeetingGuest[]>(m?.guests ?? []);
  const [guest, setGuest] = useState({ name: "", title: "" });
  const [agenda, setAgenda] = useState(m?.agenda ?? "");
  const [urgent, setUrgent] = useState(!!m?.urgent);
  const [speechWanted, setSpeechWanted] = useState(!!m?.speechWanted);
  const withSpeech = useModules()("speeches");
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  const rooms = settings.rooms.length
    ? settings.rooms
    : [t("webRoomMinister"), t("webRoomCabinet")];

  const start = fromValues(date, time);
  const clash = start && prayerClash(start, minutes, settings);
  const whenError = !start
    ? t("webErrTime")
    : clash
      ? t("errPrayerClash", { start: hm(clash.start), end: hm(clash.end) })
      : undefined;

  /** Choosing a body invites its head; leaving it out takes them off. */
  const toggle = (o: Organ) => {
    if (organIds.includes(o.id)) {
      setOrganIds(organIds.filter((x) => x !== o.id));
      setGuests(guests.filter((g) => g.organId !== o.id));
    } else {
      setOrganIds([...organIds, o.id]);
      const head = o.headName
        ? { name: o.headName, title: o.headTitle, phone: o.phone }
        : o.contacts?.[0];
      if (head) setGuests([...guests, { ...head, organId: o.id }]);
    }
  };
  const withTyped = () =>
    guest.name.trim() ? [...guests, { ...guest }] : guests;
  const add = () => {
    setGuests(withTyped());
    setGuest({ name: "", title: "" });
  };
  const save = () => {
    setTried(true);
    if (!title.trim() || !start || whenError || !invitees.length) return;
    void submit(
      () =>
        api.saveMeeting(
          m?.hostId ?? office,
          {
            title,
            agenda,
            location,
            start,
            minutes,
            urgent,
            speechWanted,
            invitees: people.filter((p) => invitees.includes(p.id)),
            organIds,
            // A name typed but not added yet is not lost.
            guests: withTyped(),
          },
          m,
        ),
      t("meetingSaved"),
    );
  };
  return (
    <Dialog
      title={t(m ? "editMeeting" : "newMeeting")}
      onClose={onClose}
      foot={
        <Button busy={busy} onClick={save}>
          {t(m ? "save" : "convene")}
        </Button>
      }
    >
      <div className="form">
        <Field
          label={t("meetingTitleLabel")}
          placeholder={t("meetingTitleHint")}
          maxLength={200}
          value={title}
          onChange={setTitle}
          error={tried && !title.trim() ? t("errMeetingTitle") : undefined}
        />
        <MomentField
          label={t("meetingWhen")}
          date={date}
          onDate={setDate}
          time={time}
          onTime={setTime}
        />
        {(tried || clash) && whenError && (
          <p className="err" role="alert">
            {whenError}
          </p>
        )}
        <HolidayNote start={start} />
        <Chips
          label={t("durationLabel")}
          value={minutes}
          onChange={setMinutes}
          options={[...new Set([30, 45, 60, 90, 120, minutes])]
            .sort((a, b) => a - b)
            .map((n) => ({ value: n, label: duration(n) }))}
        />
        <div className="field">
          <Field
            label={t("locationLabel")}
            maxLength={120}
            value={location}
            onChange={setLocation}
          />
          <div className="chips">
            {rooms.map((r) => (
              <button
                key={r}
                type="button"
                className="chip"
                aria-pressed={location === r}
                onClick={() => setLocation(r)}
              >
                {r}
              </button>
            ))}
          </div>
        </div>
        <UrgencyChoice urgent={urgent} onChange={setUrgent} />
        <PeoplePicker
          label={t("participants")}
          value={invitees}
          onChange={setInvitees}
          error={
            tried && !invitees.length ? t("errMeetingInvitees") : undefined
          }
        />
        {withOrgans && (
          <fieldset className="field">
            <legend>{t("bodiesLabel")}</legend>
            <div className="chips">
              {organs.map((o) => (
                <button
                  key={o.id}
                  type="button"
                  className="chip"
                  aria-pressed={organIds.includes(o.id)}
                  onClick={() => toggle(o)}
                >
                  {pick(o.nameFr, o.nameAr)}
                </button>
              ))}
            </div>
          </fieldset>
        )}
        <fieldset className="field">
          <legend>{t("outsideGuests")}</legend>
          <p className="muted" style={{ fontSize: "0.875rem" }}>
            {t("outsideHint")}
          </p>
          {guests.map((g, i) => (
            <div key={i} className="guest inner">
              <span dir="auto">
                <b>{g.name}</b>
                {g.title && <small>{g.title}</small>}
              </span>
              <button
                type="button"
                className="dots"
                aria-label={t("webRemove", { name: g.name })}
                onClick={() => setGuests(guests.filter((_, j) => j !== i))}
              >
                <XIcon size={18} aria-hidden />
              </button>
            </div>
          ))}
          <FieldGroup>
            <Field
              label={t("contactName")}
              maxLength={80}
              value={guest.name}
              onChange={(name) => setGuest({ ...guest, name })}
            />
            <Field
              label={t("contactTitle")}
              maxLength={120}
              value={guest.title}
              onChange={(v) => setGuest({ ...guest, title: v })}
            />
          </FieldGroup>
          {guest.name.trim() && (
            <Button kind="ghost" icon={PlusIcon} onClick={add}>
              {t("addGuest")}
            </Button>
          )}
        </fieldset>
        {withSpeech && (
          <SpeechSwitch on={speechWanted} onChange={setSpeechWanted} />
        )}
        <Field
          multiline
          label={t("meetingAgendaLabel")}
          maxLength={2000}
          value={agenda}
          onChange={setAgenda}
        />
      </div>
    </Dialog>
  );
}
