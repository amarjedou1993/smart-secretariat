import {
  ArrowRightIcon,
  SunHorizonIcon,
  UsersFourIcon,
  CheckCircleIcon,
  CalendarBlankIcon,
} from "../ui/icons";
import { Link } from "react-router";
import { useNow } from "../app/clock";
import { useMeetings, useVisitorCategories } from "../app/data";
import { useSession } from "../app/session";
import { endOf } from "../data/models";
import { useI18n } from "../i18n";
import { addMinutes, sameDay } from "../lib/time";
import { Empty, Loaded, BoxTitle } from "../ui/kit";
import { BringIn } from "./BringIn";
import { DecideList, DecideMore, useDecideItems } from "./Decide";
import { lookOf } from "./events";
import { Hello, NowCard, useProgramme } from "./home";
import { VoiceCard } from "./VoiceCard";

const shownItems = 5;

/** What is happening now, what waits for a decision, the day ahead. */
export function PrincipalHome() {
  const { t } = useI18n();
  const { office } = useSession();
  const items = useDecideItems();
  const more = items.length - shownItems;
  return (
    <>
      <Hello
        principal
        name={t(office === "sg" ? "sgAddress" : "ministerAddress")}
      />
      <NowCard />
      <VoiceCard />
      <BringIn />
      <div className="cols" style={{ marginBlockStart: "var(--gap)" }}>
        <section className="part">
          <div className="box-head">
            <BoxTitle icon={CheckCircleIcon} tone="instructions">
              {[t("homeDecide"), items.length].filter(Boolean).join(" · ")}
            </BoxTitle>
          </div>
          <div className="box">
            <DecideList items={items.slice(0, shownItems)} />
            {more > 0 && <DecideMore count={more} />}
          </div>
        </section>
        <Today />
      </div>
    </>
  );
}

function Today() {
  const i18n = useI18n();
  const { t, hm, range } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const { live, all, isNow } = useProgramme();
  const meetings = (useMeetings().data ?? []).filter(
    (m) => !m.cancelled && sameDay(m.start, now),
  );
  const rows = [
    ...all.map((a) => {
      const look = lookOf(a, cats.get(a.categoryId), i18n);
      return {
        id: a.id,
        to: `/agenda?id=${a.id}`,
        start: a.start,
        end: endOf(a),
        title: a.visitorName,
        icon: look.icon,
        kind: look.name,
        tone: look.tone,
        urgent: !!a.urgent,
        live: isNow(a),
        past: a.status === "done" || endOf(a) <= now,
      };
    }),
    ...meetings.map((m) => {
      const end = addMinutes(m.start, m.minutes);
      return {
        id: m.id,
        to: "/agenda",
        start: m.start,
        end,
        title: m.title,
        icon: UsersFourIcon,
        kind: t("homeMeeting"),
        tone: "info" as const,
        urgent: !!m.urgent,
        live: m.start <= now && now < end,
        past: end <= now,
      };
    }),
  ].sort((a, b) => a.start.getTime() - b.start.getTime());
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {[t("homeToday"), rows.length].filter(Boolean).join(" · ")}
        </BoxTitle>
        <Link className="link end" to="/agenda">
          {t("seeAll")}
          <ArrowRightIcon size={16} className="flip" aria-hidden />
        </Link>
      </div>
      <div className="box">
        <Loaded live={live}>
          {() =>
            rows.length ? (
              <ul className="inner rows day-list dots-line">
                {rows.map((r) => (
                  <li key={r.id}>
                    <Link
                      className={`day-row tone-${r.tone} ${r.live ? "live" : r.past ? "past" : ""}`}
                      to={r.to}
                    >
                      <time dateTime={r.start.toISOString()}>
                        {hm(r.start)}
                      </time>
                      <span>
                        <b dir="auto">{r.title}</b>
                        <small>
                          <r.icon size={14} aria-hidden />
                          {[range(r.start, r.end), r.kind].join(" · ")}
                          {r.urgent && (
                            <b className="tone-urgent">{t("urgentPill")}</b>
                          )}
                        </small>
                      </span>
                    </Link>
                  </li>
                ))}
              </ul>
            ) : (
              <Empty icon={SunHorizonIcon}>{t("homeTodayEmpty")}</Empty>
            )
          }
        </Loaded>
      </div>
    </section>
  );
}
