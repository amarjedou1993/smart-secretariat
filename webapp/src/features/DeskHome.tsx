import {
  ArrowRightIcon,
  CalendarBlankIcon,
  CaretRightIcon,
  ClipboardTextIcon,
  ArmchairIcon,
  HandWavingIcon,
  MegaphoneSimpleIcon,
  SignatureIcon,
  SquaresFourIcon,
  SunHorizonIcon,
} from "../ui/icons";
import { Link } from "react-router";
import { useNow } from "../app/clock";
import {
  useAudiences,
  useInstructions,
  useModules,
  useSummons,
  useVisitorCategories,
  useVisits,
  useWaitingFolders,
} from "../app/data";
import { type Page, usePages } from "../app/pages";
import { useSession, useUser } from "../app/session";
import {
  type Instruction,
  isInstructionLate,
  isInstructionOpen,
  isSummonOpen,
} from "../data/models";
import { useI18n } from "../i18n";
import { useMedia } from "../lib/media";
import { initialsOf } from "../lib/names";
import { addDays, mondayOf, sameDay } from "../lib/time";
import { FigureTile, Ring, StatTile, WeekBars } from "../ui/figures";
import { BoxTitle, Empty, Loaded, Pill, Tile } from "../ui/kit";
import { lookOf } from "./events";
import { Hello, useProgramme } from "./home";

const quick: Record<string, string> = {
  "/agenda": "quickAgendaBody",
  "/visitors": "quickVisitorsBody",
  "/audiences": "quickAudiencesBody",
  "/folders": "foldersSubtitle",
  "/summons": "quickSummonsBody",
  "/instructions": "quickInstructionsBody",
  "/meetings": "meetingsSubtitle",
  "/directory": "quickDirectoryBody",
};

/** The secretariat's day: the programme, then one box for each subject. */
export function DeskHome() {
  const { t } = useI18n();
  const user = useUser();
  const on = useModules();
  const phone = useMedia("(max-width: 599px)");
  const pages = usePages().filter((p) => quick[p.path]);
  const requests = (useAudiences().data ?? []).filter(
    (r) => r.status === "pending",
  );
  const calls = (useSummons().data ?? []).filter(isSummonOpen).length;
  const urgent = requests.filter((r) => r.urgent).length;
  return (
    <>
      <Hello name={user.displayName} />
      {phone ? (
        <div className="desk">
          <Programme />
          <div className="tiles two">
            <Waiting />
            {on("folders") && <ToSign />}
            {on("instructions") && <Orders />}
            {on("audiences") && (
              <FigureTile
                icon={HandWavingIcon}
                tone="people"
                label={t("navAudiences")}
                value={requests.length}
                to="/audiences"
              >
                <small>
                  {urgent
                    ? t("webUrgentOf", { count: urgent })
                    : t("statPendingAudiences")}
                </small>
              </FigureTile>
            )}
            <FigureTile
              icon={MegaphoneSimpleIcon}
              tone="progress"
              label={t("navSummons")}
              value={calls}
              to="/summons"
            >
              <small>{t("openSummons")}</small>
            </FigureTile>
          </div>
        </div>
      ) : (
        <>
          <Figures />
          <NextCards />
        </>
      )}
      <section className="box open quick-box">
        <div className="box-head">
          <BoxTitle icon={SquaresFourIcon} tone="muted">
            {t("quickAccess")}
          </BoxTitle>
        </div>
        <div className="quick">
          {pages.map((p) => (
            <Quick key={p.path} page={p} />
          ))}
        </div>
      </section>
    </>
  );
}

function Waiting() {
  const { t } = useI18n();
  const waiting = (useVisits().data ?? []).filter(
    (v) => v.status === "waiting",
  );
  return (
    <FigureTile
      icon={ArmchairIcon}
      tone="waiting"
      label={t("navVisitorsShort")}
      value={waiting.length}
      unit={t("webVisitorsWord", { count: waiting.length })}
      to="/visitors"
    >
      {waiting.length > 0 && (
        <span className="initials" aria-hidden>
          {waiting.slice(0, 4).map((v) => (
            <span key={v.id} className="avatar">
              {initialsOf(v.visitorName)}
            </span>
          ))}
        </span>
      )}
    </FigureTile>
  );
}

function ToSign() {
  const { t } = useI18n();
  const folders = useWaitingFolders();
  const urgent = folders.filter((f) => f.priority !== "normal").length;
  return (
    <FigureTile
      icon={SignatureIcon}
      tone="folders"
      label={t("navFoldersShort")}
      value={folders.length}
      side={
        <Ring
          part={folders.length ? urgent / folders.length : 0}
          tone="folders"
        />
      }
      to="/folders"
    >
      <small>{t("webUrgentOf", { count: urgent })}</small>
    </FigureTile>
  );
}

/** Wide screens: one figure a subject, each on its own tile. */
function Figures() {
  const { t } = useI18n();
  const on = useModules();
  const { all } = useProgramme();
  const waiting = (useVisits().data ?? []).filter(
    (v) => v.status === "waiting",
  ).length;
  const audiences = (useAudiences().data ?? []).filter(
    (r) => r.status === "pending",
  ).length;
  const orders = (useInstructions().data ?? []).filter(
    isInstructionOpen,
  ).length;
  const folders = useWaitingFolders().length;
  return (
    <div className="tiles stats">
      <StatTile
        icon={CalendarBlankIcon}
        tone="agenda"
        label={t("statAppointmentsToday")}
        value={all.length}
        to="/agenda"
      />
      <StatTile
        icon={ArmchairIcon}
        tone="waiting"
        label={t("statWaiting")}
        value={waiting}
        to="/visitors"
      />
      {on("audiences") && (
        <StatTile
          icon={HandWavingIcon}
          tone="people"
          label={t("statPendingAudiences")}
          value={audiences}
          to="/audiences"
        />
      )}
      {on("folders") && (
        <StatTile
          icon={SignatureIcon}
          tone="folders"
          label={t("homeToSign")}
          value={folders}
          to="/folders"
        />
      )}
      {on("instructions") && (
        <StatTile
          icon={ClipboardTextIcon}
          tone="instructions"
          label={t("statOpenInstructions")}
          value={orders}
          to="/instructions"
        />
      )}
    </div>
  );
}

/** Wide screens: the next visits side by side, the others a swipe away. */
function NextCards() {
  const i18n = useI18n();
  const { t, hm, duration } = i18n;
  const cats = useVisitorCategories().byId;
  const { live, ahead, isNow } = useProgramme();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {t("upNext")}
        </BoxTitle>
        <Link className="link end" to="/agenda">
          {t("seeAll")}
          <ArrowRightIcon size={16} className="flip" aria-hidden />
        </Link>
      </div>
      <Loaded live={live}>
        {() =>
          ahead.length ? (
            <ul className="next-cards">
              {ahead.map((a) => {
                const look = lookOf(a, cats.get(a.categoryId), i18n);
                return (
                  <li key={a.id}>
                    <Link
                      to={`/agenda?id=${a.id}`}
                      className={`box ${isNow(a) ? "now-card" : ""}`}
                    >
                      <span className="when">
                        <time dateTime={a.start.toISOString()}>
                          {hm(a.start)}
                        </time>
                        {isNow(a) ? (
                          <Pill tone="urgent">{t("now")}</Pill>
                        ) : (
                          <small>{duration(a.minutes)}</small>
                        )}
                      </span>
                      <b className="clip" dir="auto">
                        {a.visitorName}
                      </b>
                      <small className="clip" dir="auto">
                        {a.organisation ?? a.subject ?? "\u00a0"}
                      </small>
                      <span className="pills">
                        <Pill tone={look.tone} icon={look.icon}>
                          {look.name}
                        </Pill>
                        {a.urgent && (
                          <Pill tone="urgent">{t("urgentPill")}</Pill>
                        )}
                      </span>
                    </Link>
                  </li>
                );
              })}
            </ul>
          ) : (
            <div className="box">
              <Empty icon={SunHorizonIcon}>{t("noMoreToday")}</Empty>
            </div>
          )
        }
      </Loaded>
    </section>
  );
}

/** The instructions that count: how many are done, and what this week expects. */
function Orders() {
  const { t, longDay, dayMark } = useI18n();
  const phone = useMedia("(max-width: 599px)");
  const now = useNow();
  const all = (useInstructions().data ?? []).filter(
    (i) => i.status !== "cancelled",
  );
  const isDone = (i: Instruction) => !isInstructionOpen(i);
  const monday = mondayOf(now);
  const days = Array.from({ length: 7 }, (_, n) => {
    const day = addDays(monday, n);
    const due = all.filter((i) => i.dueAt && sameDay(i.dueAt, day));
    const done = due.filter(isDone).length;
    return {
      letter: dayMark(day),
      label: t("webDueDay", { day: longDay(day), done, total: due.length }),
      done,
      total: due.length,
    };
  });
  return (
    <FigureTile
      icon={ClipboardTextIcon}
      tone="instructions"
      label={t("navInstructions")}
      value={all.filter(isDone).length}
      unit={t("webDoneOf", { total: all.length })}
      to="/instructions"
      corner={phone ? undefined : t("webDueWeek")}
      end={<WeekBars label={t("webDueWeek")} days={days} tone="instructions" />}
    >
      <small>
        {t("webInsDetail", {
          late: all.filter((i) => isInstructionLate(i, now)).length,
          validate: all.filter((i) => i.status === "done").length,
        })}
      </small>
    </FigureTile>
  );
}

function Programme() {
  const i18n = useI18n();
  const { t, hm } = i18n;
  const cats = useVisitorCategories().byId;
  const { live, ahead, isNow } = useProgramme();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {t("upNext")}
        </BoxTitle>
        <Link className="link quiet end" to="/agenda">
          {t("homeAppointments", { count: ahead.length })}
        </Link>
      </div>
      <div className="box">
        <Loaded live={live}>
          {() =>
            ahead.length ? (
              <ul className="inner rows day-list">
                {ahead.slice(0, 3).map((a) => {
                  const look = lookOf(a, cats.get(a.categoryId), i18n);
                  const on = isNow(a);
                  return (
                    <li key={a.id}>
                      <Link
                        to={`/agenda?id=${a.id}`}
                        className={`day-row tone-${look.tone} ${on ? "live" : ""}`}
                      >
                        <time dateTime={a.start.toISOString()}>
                          {hm(a.start)}
                        </time>
                        <span>
                          <b dir="auto">{a.visitorName}</b>
                          <small>
                            {[look.name, on && t("now").toLocaleLowerCase()]
                              .filter(Boolean)
                              .join(" · ")}
                            {a.urgent && (
                              <b className="tone-urgent">{t("urgentPill")}</b>
                            )}
                          </small>
                        </span>
                      </Link>
                    </li>
                  );
                })}
              </ul>
            ) : (
              <Empty icon={SunHorizonIcon}>{t("noMoreToday")}</Empty>
            )
          }
        </Loaded>
      </div>
    </section>
  );
}

function Quick({ page }: { page: Page }) {
  const { t } = useI18n();
  const { office } = useSession();
  const head = t(office === "sg" ? "headSg" : "headMinister");
  return (
    <Link className="inner" to={page.path}>
      <Tile icon={page.icon} tone={page.tone} filled />
      <div>
        <b>{t(page.label)}</b>
        <small>{t(quick[page.path], { head })}</small>
      </div>
      <CaretRightIcon size={18} className="flip" aria-hidden />
    </Link>
  );
}
