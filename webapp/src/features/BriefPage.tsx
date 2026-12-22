import type { Icon } from "../ui/glyph";
import {
  ArrowRightIcon,
  CheckCircleIcon,
  ClipboardTextIcon,
  FlagBannerIcon,
  FileTextIcon,
  HandWavingIcon,
  SealCheckIcon,
  SignatureIcon,
  SunHorizonIcon,
  UsersFourIcon,
  CalendarBlankIcon,
  CrownIcon,
  CaretRightIcon,
  HourglassMediumIcon,
  LightningIcon,
  NewspaperIcon,
  ScalesIcon,
} from "../ui/icons";
import { type ReactNode, useState } from "react";
import { Link } from "react-router";
import { useNow } from "../app/clock";
import {
  useAudiences,
  useFolders,
  useInstructions,
  useMeetings,
  useModules,
  useSettings,
  useTodayAppointments,
  useVisitorCategories,
} from "../app/data";
import { useSession, useUser } from "../app/session";
import { type Brief, buildBrief, type ProgrammeItem } from "../data/brief";
import { protocolBetween } from "../data/protocol";
import { useI18n } from "../i18n";
import { useMedia } from "../lib/media";
import { minuteOfDay, startOfDay } from "../lib/time";
import { BoxTitle, Empty, Pill, Tile, type Tone } from "../ui/kit";
import { PageHeader, useHijri } from "../ui/tools";
import { priorityTone } from "./folders/folder";
import { greeting } from "./home";
import { protocolIcon, protocolTone, useProtocolTitle } from "./protocol";
import { useDaysAway } from "./ProtocolPage";
import { ReportDialog } from "./WeeklyReport";
import { instructionName } from "../app/words";
import { lookOf } from "./events";

const usePhone = () => useMedia("(max-width: 599px)");

function useBrief(): Brief {
  const { office } = useSession();
  const now = useNow();
  const categories = useVisitorCategories().byId;
  const agenda = useTodayAppointments().data ?? [];
  const meetings = useMeetings().data ?? [];
  const audiences = useAudiences().data ?? [];
  const instructions = useInstructions().data ?? [];
  const folders = (useFolders().data ?? []).filter((f) => f.hostId === office);
  return buildBrief({
    now,
    agenda,
    categories,
    meetings,
    audiences,
    instructions,
    folders,
  });
}

/** The day at a glance, and the report of the week. */
export function BriefPage() {
  const { t } = useI18n();
  const now = useNow();
  const on = useModules();
  const brief = useBrief();
  const narrow = useMedia(
    "(max-width: 899px), (max-width: 1099px) and (pointer: coarse)",
  );
  const [report, setReport] = useState(false);
  // The week ends on Thursday at noon: the report is worth reading then.
  const ready =
    now.getDay() === 5 || (now.getDay() === 4 && now.getHours() >= 12);
  return (
    <>
      <PageHeader
        title={t("navBrief")}
        subtitle={t("briefSubtitle")}
        action={{
          icon: NewspaperIcon,
          label: t("reportButton"),
          onClick: () => setReport(true),
          quiet: true,
        }}
      />
      <Hero brief={brief} />
      {ready && (
        <p className="note tone-accent report-ready">
          <FileTextIcon size={18} aria-hidden />
          <span>{t("reportReady")}</span>
          <button
            type="button"
            className="text-link"
            onClick={() => setReport(true)}
          >
            {t("reportOpen")}
          </button>
        </p>
      )}
      <Figures brief={brief} />
      {narrow ? (
        // One column: what waits for an answer comes before the hours.
        <div className="stack brief-cols">
          {on("folders") && <Folders brief={brief} />}
          <ToDecide brief={brief} />
          <Programme items={brief.programme} />
          {on("instructions") && <FollowUp brief={brief} />}
          <Coming />
        </div>
      ) : (
        <div className="cols brief-cols">
          <Programme items={brief.programme} />
          <div className="stack">
            {on("folders") && <Folders brief={brief} />}
            <ToDecide brief={brief} />
            {on("instructions") && <FollowUp brief={brief} />}
            <Coming />
          </div>
        </div>
      )}
      {report && <ReportDialog onClose={() => setReport(false)} />}
    </>
  );
}

const from = 8 * 60;
const to = 19 * 60;
const place = (d: Date) =>
  `${(Math.min(Math.max(minuteOfDay(d) - from, 0), to - from) / (to - from)) * 100}%`;

function Hero({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, ar, pick, dayWords, hm } = i18n;
  const { office } = useSession();
  const now = useNow();
  const s = useSettings();
  const hijri = useHijri()(now);
  const phone = usePhone();
  const next = b.programme.find((p) => p.start > now);
  // Whoever opens it: the page is written for the head of the office.
  const name = t(office === "sg" ? "sgAddress" : "ministerAddress");
  const summary = b.calm
    ? t("briefCalm")
    : [
        b.toDecide > 0 && t("briefDecideCount", { count: b.toDecide }),
        b.folders.length > 0 &&
          t("briefSignCount", { count: b.folders.length }),
        b.late.length > 0 && t("briefLateCount", { count: b.late.length }),
      ]
        .filter(Boolean)
        .join(" · ");
  return (
    <section className="hero" aria-label={t("briefOpen")}>
      {!phone && (
        <p className="kicker">
          {t("navBrief")} · {pick(s.ministryFr, s.ministryAr)}
        </p>
      )}
      <h2>
        {greeting(i18n, now)}
        {ar ? "،" : ","} {name}
      </h2>
      <p className="soft">
        {[dayWords(now), hijri].filter(Boolean).join(" · ")}
      </p>
      {/* The day from 8 to 19: the programme below says the same in words. */}
      <div className="ribbon" aria-hidden>
        <div className="ribbon-line">
          <em style={{ width: place(now) }} />
          {b.programme.map((p) => (
            <i
              key={p.id}
              className={`${p.kind} ${p.vip ? "vip" : ""} ${p.end <= now ? "past" : ""}`}
              style={{ insetInlineStart: place(p.start) }}
            />
          ))}
          {minuteOfDay(now) >= from && minuteOfDay(now) <= to && (
            <span className="mark" style={{ insetInlineStart: place(now) }} />
          )}
        </div>
        <div className="ribbon-hours">
          {[8, 10, 12, 14, 16, 18].map((h) => (
            <span
              key={h}
              style={{
                insetInlineStart: `${((h * 60 - from) / (to - from)) * 100}%`,
              }}
            >
              {String(h).padStart(2, "0")}
            </span>
          ))}
        </div>
      </div>
      {next && (
        <p className="hero-next">
          <span className="soft">
            {t(next.kind === "meeting" ? "briefMeetingTag" : "nextAppointment")}
          </span>
          <b>
            <span>{hm(next.start)}</span>{" "}
            <bdi>
              {next.kind === "meeting"
                ? next.item.title
                : next.item.visitorName}
            </bdi>
          </b>
        </p>
      )}
      {(!phone || b.calm) && <p className="hero-sum">{summary}</p>}
    </section>
  );
}

function Figures({ brief: b }: { brief: Brief }) {
  const { t } = useI18n();
  const on = useModules();
  const all: [string, number, string, Icon, Tone, boolean][] = [
    [
      "briefFactAppointments",
      b.appointments,
      "/agenda",
      CalendarBlankIcon,
      "muted",
      true,
    ],
    ["briefFactVip", b.vip, "/agenda", CrownIcon, "muted", true],
    [
      "briefFactMeetings",
      b.meetings,
      "/meetings",
      UsersFourIcon,
      "info",
      on("meetings"),
    ],
    [
      "briefFactDecide",
      b.toDecide,
      "/audiences",
      ScalesIcon,
      b.toDecide ? "accent" : "muted",
      on("audiences"),
    ],
    [
      "briefFactSign",
      b.folders.length,
      "/folders",
      SignatureIcon,
      b.folders.length ? "urgent" : "muted",
      on("folders"),
    ],
    [
      "briefFactLate",
      b.late.length,
      "/instructions",
      HourglassMediumIcon,
      b.late.length ? "urgent" : "muted",
      on("instructions"),
    ],
  ];
  return (
    <section className="box open brief-facts" aria-label={t("briefSubtitle")}>
      {all
        .filter((f) => f[5])
        .map(([label, n, path, icon, tone]) => (
          <Link key={label} to={path} className="inner">
            <span>
              <strong>{n}</strong>
              <Tile icon={icon} tone={tone} />
            </span>
            {t(label)}
          </Link>
        ))}
    </section>
  );
}

function Programme({ items }: { items: ProgrammeItem[] }) {
  const i18n = useI18n();
  const { t, hm } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const phone = usePhone();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {t("briefProgramme")}
        </BoxTitle>
        <Link className="link end" to="/agenda">
          {t("seeAll")}
          <ArrowRightIcon size={16} className="flip" aria-hidden />
        </Link>
      </div>
      <div className="box">
        {items.length ? (
          <ol className="line">
            {items.map((p) => {
              const past = p.end <= now;
              const live = p.start <= now && !past;
              const meeting = p.kind === "meeting";
              const cat = meeting ? undefined : cats.get(p.item.categoryId);
              const look = meeting
                ? {
                    name: t("briefMeetingTag"),
                    icon: UsersFourIcon,
                    tone: "info" as const,
                  }
                : lookOf(p.item, cat, i18n);
              const about = meeting
                ? p.item.location
                : p.item.subject || p.item.organisation || p.item.location;
              return (
                <li
                  key={p.id}
                  className={`${live ? "live" : past ? "past" : ""} `}
                >
                  <time dateTime={p.start.toISOString()}>{hm(p.start)}</time>
                  <i aria-hidden />
                  <Link
                    to={meeting ? `/meetings?id=${p.id}` : `/agenda?id=${p.id}`}
                    className="inner"
                  >
                    <span>
                      <b>
                        {(p.vip || meeting) && (
                          <look.icon size={16} aria-hidden />
                        )}
                        <bdi>{meeting ? p.item.title : p.item.visitorName}</bdi>
                      </b>
                      <small dir="auto">
                        {phone && p.item.urgent && (
                          <em className="tone-urgent">{t("urgentPill")} · </em>
                        )}
                        {[phone && live && t("briefNow"), look.name, about]
                          .filter(Boolean)
                          .join(" · ")}
                      </small>
                    </span>
                    {!phone && p.item.urgent && (
                      <Pill tone="urgent">{t("urgentPill")}</Pill>
                    )}
                    {!phone && (live || past) && (
                      <Pill>{t(live ? "briefNow" : "briefDone")}</Pill>
                    )}
                  </Link>
                </li>
              );
            })}
          </ol>
        ) : (
          <Empty icon={SunHorizonIcon}>{t("briefNoProgramme")}</Empty>
        )}
      </div>
    </section>
  );
}

interface Row {
  id: string;
  to: string;
  icon: Icon;
  tone: Tone;
  kind?: string;
  /** « Très urgent », at the end of the row. */
  pill?: string;
  fill?: boolean;
  title: string;
  meta: string;
}
/** A short list; the page behind it holds the rest. */
function Panel({
  icon,
  tone,
  title,
  count,
  more,
  rows,
  empty,
  hint,
}: {
  icon: Icon;
  tone: Tone;
  title: string;
  count?: number;
  more?: string;
  rows: Row[];
  empty?: ReactNode;
  hint?: string;
}) {
  const { t } = useI18n();
  const phone = usePhone();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={icon} tone={tone}>
          {title}
        </BoxTitle>
        {!!count && !(more && rows.length > 0) && (
          <span className="count">{count}</span>
        )}
        {more && rows.length > 0 && (
          <Link
            className="link end"
            to={more}
            aria-label={`${t("seeAll")} · ${title}`}
          >
            {t("seeAll")}
            <ArrowRightIcon size={16} className="flip" aria-hidden />
          </Link>
        )}
      </div>
      <div className="box">
        {hint && <p className="muted panel-hint">{hint}</p>}
        {rows.length ? (
          <ul className="inner rows">
            {rows.map((r) => (
              <li key={r.id}>
                <Link to={r.to} className="brief-row">
                  <span className={`tile tone-${r.tone}`} aria-hidden>
                    <r.icon size={20} weight={r.fill ? "fill" : undefined} />
                  </span>
                  <span>
                    {r.kind && (
                      <small className={`kicker tone-${r.tone}`}>
                        {r.kind}
                      </small>
                    )}
                    <b dir="auto">{r.title}</b>
                    <small>
                      {phone && r.pill && (
                        <em className={`tone-${r.tone}`}>{r.pill} · </em>
                      )}
                      {r.meta}
                    </small>
                  </span>
                  {!phone && r.pill && <Pill tone={r.tone}>{r.pill}</Pill>}
                  <CaretRightIcon
                    size={18}
                    className="flip muted"
                    aria-hidden
                  />
                </Link>
              </li>
            ))}
          </ul>
        ) : (
          <p className="panel-empty">
            <CheckCircleIcon size={18} aria-hidden />
            {empty}
          </p>
        )}
      </div>
    </section>
  );
}

function Folders({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, pick, waited } = i18n;
  const now = useNow();
  return (
    <Panel
      icon={SignatureIcon}
      tone="folders"
      title={t("briefFactSign")}
      count={b.folders.length}
      more="/folders"
      empty={t("briefNothingToSign")}
      rows={b.folders.slice(0, 4).map((f) => ({
        id: f.id,
        to: `/folders?id=${f.id}`,
        icon: f.priority === "normal" ? SignatureIcon : LightningIcon,
        fill: f.priority === "veryUrgent",
        tone: priorityTone[f.priority],
        pill:
          f.priority === "normal"
            ? undefined
            : t(
                f.priority === "urgent"
                  ? "folderPriorityUrgent"
                  : "folderPriorityVeryUrgent",
              ),
        title: f.subject,
        meta: `${waited(f.receivedAt, now)} · ${pick(f.fromNameFr, f.fromNameAr)}`,
      }))}
    />
  );
}

function ToDecide({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, waited } = i18n;
  const now = useNow();
  const rows: Row[] = [
    ...b.requests.slice(0, 4).map((r) => ({
      id: r.id,
      to: `/audiences?id=${r.id}`,
      icon: HandWavingIcon,
      tone: (r.urgent ? "urgent" : "info") as Tone,
      kind: t(
        r.kind === "meeting" ? "homeKindMeetingRequest" : "homeKindAudience",
      ),
      title: r.subject,
      meta: `${r.fromName} · ${waited(r.createdAt, now)}`,
    })),
    ...b.toValidate.slice(0, 3).map((i) => ({
      id: i.id,
      to: `/instructions?id=${i.id}`,
      icon: SealCheckIcon,
      tone: "ok" as const,
      kind: t("briefToValidate"),
      title: instructionName(i, i18n),
      meta: i.toName,
    })),
    ...b.decisions.slice(0, 3).map(({ meeting, decision }) => ({
      id: decision.id,
      to: `/meetings?id=${meeting.id}`,
      icon: UsersFourIcon,
      tone: "accent" as const,
      kind: t("briefDecisionToAssign"),
      title: decision.text,
      meta: [decision.personName, meeting.title].filter(Boolean).join(" · "),
    })),
  ];
  return (
    <Panel
      icon={ScalesIcon}
      tone="instructions"
      title={t("briefToDecide")}
      count={b.toDecide}
      rows={rows}
      empty={t("briefDecideCount", { count: 0 })}
    />
  );
}

function FollowUp({ brief: b }: { brief: Brief }) {
  const i18n = useI18n();
  const { t, hm } = i18n;
  const now = useNow();
  const days = (d: Date) =>
    Math.round(
      (startOfDay(now).getTime() - startOfDay(d).getTime()) / 86_400_000,
    );
  return (
    <Panel
      icon={ClipboardTextIcon}
      tone={b.late.length ? "agenda" : "ok"}
      title={t("briefFollowUp")}
      count={b.late.length + b.dueToday.length}
      more="/instructions"
      empty={t("briefNothingLate")}
      rows={[
        ...b.late.slice(0, 4).map((i) => ({
          id: i.id,
          to: `/instructions?id=${i.id}`,
          icon: ClipboardTextIcon,
          tone: "urgent" as const,
          kind: t("briefLateBy", { days: days(i.dueAt!) }),
          title: instructionName(i, i18n),
          meta: i.toName,
        })),
        ...b.dueToday.slice(0, 3).map((i) => ({
          id: i.id,
          to: `/instructions?id=${i.id}`,
          icon: ClipboardTextIcon,
          tone: "accent" as const,
          kind: t("briefDueAt", { time: hm(i.dueAt!) }),
          title: instructionName(i, i18n),
          meta: i.toName,
        })),
      ]}
    />
  );
}

/** Feasts and national days to prepare a message for. */
function Coming() {
  const { t, longDay } = useI18n();
  const user = useUser();
  const title = useProtocolTitle();
  const away = useDaysAway();
  const events = protocolBetween(startOfDay(useNow()), 8, useSettings());
  if (!events.length) return null;
  const page = user.role === "superAdmin" ? "/admin/protocol" : "/protocol";
  return (
    <Panel
      icon={FlagBannerIcon}
      tone="people"
      title={t("briefProtocol")}
      hint={t("briefProtocolHint")}
      more={page}
      rows={events.slice(0, 5).map(({ day, date }) => ({
        id: `${day.id}-${date.getTime()}`,
        to: page,
        icon: protocolIcon[day.kind],
        tone: protocolTone[day.kind],
        title: title(day),
        meta: `${away(date).label} · ${longDay(date)}`,
      }))}
    />
  );
}
