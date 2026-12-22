import {
  CalendarBlankIcon,
  CaretRightIcon,
  CheckCircleIcon,
  LockSimpleIcon,
  MicrophoneStageIcon,
  PencilSimpleIcon,
  PlusIcon,
} from "../../ui/icons";
import { useState } from "react";
import { useNow } from "../../app/clock";
import { useRights, useSpeechEvents, useUpcoming } from "../../app/entrusted";
import {
  type Appointment,
  endOf,
  type OfficeId,
  type SharedEvent,
  type Speech,
} from "../../data/models";
import { useI18n } from "../../i18n";
import { atMinute, addDays, sameDay } from "../../lib/time";
import {
  Button,
  Dialog,
  Empty,
  Loaded,
  Segmented,
  BoxTitle,
  FactBox,
} from "../../ui/kit";
import { PageHeader } from "../../ui/tools";
import { AppointmentEditor } from "../agenda/AppointmentEditor";
import { KindPill, UrgentPill } from "../events";
import { SpeechBox, SpeechPill } from "./speech";

const headKey = (o: OfficeId) => (o === "sg" ? "headSg" : "headMinister");

/** « Discours »: what is still to write first, then what is ready to read. */
export function SpeechesPage() {
  const { t } = useI18n();
  const { reads } = useRights();
  return (
    <>
      <PageHeader
        title={t("navSpeeches")}
        subtitle={
          reads.length === 1
            ? t("speechesSubtitle", { head: t(headKey(reads[0])) })
            : undefined
        }
      />
      {reads.map((o) => (
        <OfficeSpeeches key={o} office={o} named={reads.length > 1} />
      ))}
    </>
  );
}

function OfficeSpeeches({
  office,
  named,
}: {
  office: OfficeId;
  named: boolean;
}) {
  const { t } = useI18n();
  const live = useSpeechEvents(office);
  return (
    <section
      className="speech-office"
      aria-label={named ? t(headKey(office)) : t("navSpeeches")}
    >
      {named && <h2>{t(headKey(office))}</h2>}
      <Loaded live={live}>
        {(all) => {
          const parts = [
            {
              label: "speechesToCome",
              icon: MicrophoneStageIcon,
              tone: "instructions" as const,
              items: all.filter((x) => !x.speech),
            },
            {
              label: "speechesReady",
              icon: CheckCircleIcon,
              tone: "ok" as const,
              items: all.filter((x) => x.speech),
            },
          ].filter((p) => p.items.length);
          return parts.length ? (
            <div className={parts.length > 1 ? "cols even" : ""}>
              {parts.map((p) => (
                <section key={p.label} className="box open">
                  <div className="box-head">
                    <BoxTitle icon={p.icon} tone={p.tone}>
                      {t(p.label)}
                    </BoxTitle>
                    <span className="count">{p.items.length}</span>
                  </div>
                  <Days
                    events={p.items.map((x) => x.event)}
                    speechOf={(id) =>
                      p.items.find((x) => x.event.id === id)?.speech
                    }
                    office={office}
                  />
                </section>
              ))}
            </div>
          ) : (
            <div className="box">
              <Empty icon={MicrophoneStageIcon}>{t("speechesNone")}</Empty>
            </div>
          );
        }}
      </Loaded>
    </section>
  );
}

/**
 * « Programme »: the calendar of an office for the people entrusted with its
 * missions and protocol. They add events; the rest is « Occupé ».
 */
export function ProgrammePage() {
  const { t } = useI18n();
  const { adds, reads } = useRights();
  const [picked, setPicked] = useState<OfficeId | null>(null);
  const office = adds.includes(picked!) ? picked! : adds[0];
  const now = useNow();
  const live = useUpcoming(office);
  const speeches = useSpeechEvents(office).data;
  const [adding, setAdding] = useState(false);
  return (
    <>
      <PageHeader
        title={t("programmeOf", { head: t(headKey(office)) })}
        action={{
          icon: PlusIcon,
          label: t("programmeAdd"),
          onClick: () => setAdding(true),
        }}
      />
      {adds.length > 1 && (
        <div className="toolbar">
          <Segmented
            label={t("officeSwitch")}
            value={office}
            onChange={setPicked}
            options={adds.map((o) => ({ value: o, label: t(headKey(o)) }))}
          />
        </div>
      )}
      <Loaded live={live}>
        {(all) => {
          const ahead = all.filter((e) => endOf(e) > now);
          return (
            <section className="box open readable">
              <div className="box-head">
                <BoxTitle icon={CalendarBlankIcon} tone="agenda">
                  {t("navAgenda")}
                </BoxTitle>
                <span className="count">
                  {ahead.filter((e) => e.title !== undefined).length}
                </span>
              </div>
              {ahead.length ? (
                <Days
                  events={ahead}
                  speechOf={(id) =>
                    speeches?.find((x) => x.event.id === id)?.speech
                  }
                  speechKnown={reads.includes(office)}
                  office={office}
                />
              ) : (
                <Empty icon={CalendarBlankIcon}>{t("programmeEmpty")}</Empty>
              )}
            </section>
          );
        }}
      </Loaded>
      {adding && (
        <AppointmentEditor
          eventsFor={office}
          start={atMinute(addDays(now, 1), 10 * 60)}
          onClose={() => setAdding(false)}
        />
      )}
    </>
  );
}

/** Day by day; the hours taken one after the other are one line. */
function Days({
  events,
  speechOf,
  speechKnown = true,
  office,
}: {
  events: SharedEvent[];
  speechOf: (id: string) => Speech | undefined;
  /** False for who may not see speeches: one would look as if still missing. */
  speechKnown?: boolean;
  office: OfficeId;
}) {
  const { t, dayWords } = useI18n();
  const now = useNow();
  const [opened, open] = useState<string | null>(null);
  // Kept live: a new version or a new time shows at once.
  const current = useUpcoming(office).data?.find((e) => e.id === opened);
  const days: SharedEvent[][] = [];
  for (const e of events) {
    const last = days.at(-1);
    if (last && sameDay(last[0].start, e.start)) last.push(e);
    else days.push([e]);
  }
  return (
    <div className="event-days">
      {days.map((day) => {
        const runs: SharedEvent[][] = [];
        for (const e of day) {
          const last = runs.at(-1);
          if (e.title === undefined && last && last[0].title === undefined)
            last.push(e);
          else runs.push([e]);
        }
        return (
          <section key={day[0].start.getTime()}>
            <h3 className="group-title">
              {[
                sameDay(day[0].start, now) && t("today"),
                dayWords(day[0].start),
              ]
                .filter(Boolean)
                .join(" · ")}
            </h3>
            <ul>
              {runs.map((run) => (
                <li key={run[0].id}>
                  {run[0].title === undefined ? (
                    <Busy events={run} />
                  ) : (
                    <EventRow
                      event={run[0]}
                      speech={speechOf(run[0].id)}
                      speechKnown={speechKnown}
                      onOpen={() => open(run[0].id)}
                    />
                  )}
                </li>
              ))}
            </ul>
          </section>
        );
      })}
      {current && <EventSheet event={current} onClose={() => open(null)} />}
    </div>
  );
}

function Busy({ events }: { events: SharedEvent[] }) {
  const { t, range } = useI18n();
  return (
    <p className="busy-line">
      <span className="muted">
        <LockSimpleIcon size={16} aria-hidden />
        {t("programmeBusy")}
      </span>
      {events.map((e) => (
        <time key={e.id} className="pill grey">
          {range(e.start, endOf(e))}
        </time>
      ))}
    </p>
  );
}

function EventRow({
  event: e,
  speech,
  speechKnown,
  onOpen,
}: {
  event: SharedEvent;
  speech?: Speech;
  speechKnown: boolean;
  onOpen: () => void;
}) {
  const { hm, duration } = useI18n();
  return (
    <article className="event-row inner">
      <p className="when">
        <time dateTime={e.start.toISOString()}>{hm(e.start)}</time>
        <small>{duration(e.minutes)}</small>
      </p>
      <div>
        <h4 dir="auto">
          <button type="button" onClick={onOpen}>
            {e.title}
          </button>
        </h4>
        {e.location && (
          <p className="muted small" dir="auto">
            {e.location}
          </p>
        )}
        <p className="chips">
          <KindPill kind={e.meeting ? undefined : e.kind} />
          {speechKnown && (speech || e.speechWanted) && (
            <SpeechPill speech={speech} />
          )}
          {(e.urgent || speech?.urgent) && <UrgentPill />}
        </p>
      </div>
      <CaretRightIcon size={18} className="flip muted" aria-hidden />
    </article>
  );
}

/** The details of an event for the people entrusted with it. */
function EventSheet({
  event: e,
  onClose,
}: {
  event: SharedEvent;
  onClose: () => void;
}) {
  const { t, longDay, range } = useI18n();
  const { adds } = useRights();
  const [editing, setEditing] = useState(false);
  const edits =
    !e.meeting && e.editable && e.kind !== "visit" && adds.includes(e.hostId);
  if (editing)
    return (
      <AppointmentEditor
        eventsFor={e.hostId}
        existing={appointmentOf(e)}
        onClose={onClose}
      />
    );
  return (
    <Dialog
      title={e.title ?? t("programmeBusy")}
      onClose={onClose}
      foot={
        edits && (
          <Button
            kind="outline"
            icon={PencilSimpleIcon}
            onClick={() => setEditing(true)}
          >
            {t("edit")}
          </Button>
        )
      }
    >
      <p className="chips">
        <KindPill kind={e.meeting ? undefined : e.kind} />
        {e.urgent && <UrgentPill />}
      </p>
      <FactBox
        facts={[
          [
            t("meetingWhen"),
            `${longDay(e.start)} · ${range(e.start, endOf(e))}`,
          ],
          [t("locationLabel"), e.location],
          [t("eventNotes"), e.notes],
        ]}
      />
      <SpeechBox event={e} />
    </Dialog>
  );
}

/** The calendar entry behind an event this person added. */
const appointmentOf = (e: SharedEvent): Appointment => ({
  id: e.id,
  hostId: e.hostId,
  visitorName: e.title ?? "",
  categoryId: "",
  location: e.location,
  start: e.start,
  minutes: e.minutes,
  status: "scheduled",
  kind: e.kind,
  urgent: e.urgent,
  speechWanted: e.speechWanted,
  notes: e.notes,
  version: e.version,
});
