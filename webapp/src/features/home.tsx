import {
  CheckCircleIcon,
  CheckIcon,
  CoffeeIcon,
  ProhibitIcon,
  SignInIcon,
} from "../ui/icons";
import type { ReactNode } from "react";
import { Link } from "react-router";
import { useNow } from "../app/clock";
import {
  useAvailable,
  useTodayAppointments,
  useVisits,
  useVisitorCategories,
} from "../app/data";
import { useSession, useUser } from "../app/session";
import { type Appointment, endOf, type Visit } from "../data/models";
import { canManageAgenda, isPrincipal } from "../data/roles";
import { type I18n, useI18n } from "../i18n";
import { useMedia } from "../lib/media";
import { minuteOfDay } from "../lib/time";
import { Button, categoryIcon, Tile, type Tone, useAct } from "../ui/kit";
import { Bell, LookButton, useHijri, usePageTitle } from "../ui/tools";
import { lookOf } from "./events";
import { UserMenu } from "./UserMenu";

export const greeting = ({ t }: I18n, now: Date) =>
  t(now.getHours() < 18 ? "goodMorning" : "goodEvening");

/** The date, who is greeted, the live clock and the tools. */
export function Hello({
  principal,
  name,
}: {
  principal?: boolean;
  name: string;
}) {
  const i18n = useI18n();
  const { t, ar, dayWords, fullDay, hm } = i18n;
  const phone = useMedia("(max-width: 599px)");
  const now = useNow();
  const hijri = useHijri()(now);
  const hi = greeting(i18n, now);
  usePageTitle(t(principal ? "navNow" : "navHome"));
  return (
    <header className={`head hello ${principal ? "principal" : ""}`}>
      <div className="head-text">
        <p className="date">
          <span>{phone || principal ? dayWords(now) : fullDay(now)}</span>
          {hijri && (
            <>
              <i aria-hidden> · </i>
              <span>{hijri}</span>
            </>
          )}
        </p>
        <h1>
          {principal && !phone ? (
            <>
              <span className="soft">{hi}</span> {name}
            </>
          ) : (
            `${hi}${ar ? "،" : ","} ${name}`
          )}
        </h1>
        <Availability />
      </div>
      <div className="side-tools">
        <div className="tools">
          <div className="capsule">
            <LookButton />
            <Bell />
          </div>
          <UserMenu />
        </div>
        <p className="clock" aria-hidden>
          {principal && <SunArc now={now} />}
          <time>{hm(now)}</time>
        </p>
      </div>
    </header>
  );
}

/** Where the sun stands between six and seven in the evening. */
function SunArc({ now }: { now: Date }) {
  const part = Math.min(
    1,
    Math.max(0, (minuteOfDay(now) - 6 * 60) / (13 * 60)),
  );
  const x = 4 + part * 72;
  const y = 26 - Math.sin(part * Math.PI) * 18;
  return (
    <svg className="sun-arc" viewBox="0 0 80 30">
      <path d="M4 26 Q40 -10 76 26" />
      <circle cx={x} cy={y} r="4" />
    </svg>
  );
}

/** Only the head of the office changes it; the others read it. */
export function Availability() {
  const { t } = useI18n();
  const { api, office } = useSession();
  const user = useUser();
  const act = useAct();
  const on = useAvailable();
  const word = t(on ? "ministerAvailable" : "ministerUnavailable");
  const I = on ? CheckIcon : ProhibitIcon;
  const cls = `avail ${on ? "" : "off"}`;
  if (!isPrincipal(user.role)) {
    return (
      <span className={cls}>
        <i aria-hidden>
          <I />
        </i>
        {word}
      </span>
    );
  }
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      aria-label={t("ministerAvailable")}
      title={t("availabilityHint")}
      className={cls}
      onClick={() => void act(() => api.setAvailable(office, !on))}
    >
      <i aria-hidden>
        <I />
      </i>
      {word}
      <span className="switch" />
    </button>
  );
}

/** Today's appointments that still count, in order. */
export function useProgramme() {
  const live = useTodayAppointments();
  const now = useNow();
  const all = (live.data ?? []).filter((a) => a.status !== "cancelled");
  return {
    live,
    all,
    ahead: all.filter((a) => a.status === "scheduled" && endOf(a) > now),
    isNow: (a: Appointment) =>
      a.status === "scheduled" && a.start <= now && now < endOf(a),
  };
}

/** The one thing that matters this minute. */
export function NowCard() {
  const i18n = useI18n();
  const { t, pick, duration, waited, hm } = i18n;
  const { api } = useSession();
  const user = useUser();
  const act = useAct();
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const visits = useVisits().data ?? [];
  const { ahead } = useProgramme();
  const inside = visits.filter((v) => v.status === "withHost");
  const waiting = visits.filter((v) => v.status === "waiting");
  const next = ahead[0];

  const card = (
    kicker: string,
    since: string | null,
    title: string,
    detail: string,
    icon: Parameters<typeof Tile>[0]["icon"],
    tone: Tone,
    action?: ReactNode,
  ) => (
    <section className="box pad now" aria-label={t("now")}>
      <Tile icon={icon} tone={tone} big />
      <div className="now-text">
        <p className={`kicker tone-${tone}`}>
          {kicker}
          {since && <span className="muted"> · {since}</span>}
        </p>
        <h2 dir="auto">{title}</h2>
        <p>{detail}</p>
      </div>
      {action}
    </section>
  );
  const about = (
    v: Pick<Visit, "categoryId" | "categoryDetail" | "organisation">,
  ) => {
    const c = cats.get(v.categoryId);
    return [v.categoryDetail || (c && pick(c.nameFr, c.nameAr)), v.organisation]
      .filter(Boolean)
      .join(" · ");
  };

  if (inside.length) {
    return card(
      t("homeInAudience"),
      waited(inside[0].admittedAt ?? now, now),
      inside.map((v) => v.visitorName).join(" · "),
      about(inside[0]),
      categoryIcon(cats.get(inside[0].categoryId)),
      "accent",
      <Button
        kind="outline"
        icon={CheckCircleIcon}
        onClick={() =>
          void act(async () => {
            for (const v of inside) await api.finish(v);
          })
        }
      >
        {t("finishVisit")}
      </Button>,
    );
  }
  if (waiting.length) {
    const v = waiting[0];
    return card(
      t("homeNextVisitor"),
      waited(v.arrivedAt, now),
      v.visitorName,
      about(v),
      categoryIcon(cats.get(v.categoryId)),
      "accent",
      <Button
        icon={SignInIcon}
        flip
        onClick={() => void act(() => api.admit(v))}
      >
        {t("admit")}
      </Button>,
    );
  }
  if (next && next.start.getTime() - now.getTime() <= 90 * 60_000) {
    const look = lookOf(next, cats.get(next.categoryId), i18n);
    return card(
      t("homeNextAppointment"),
      next.start > now
        ? t("homeNextIn", {
            time: duration((next.start.getTime() - now.getTime()) / 60_000),
          })
        : t("statusNow"),
      next.visitorName,
      [look.name, next.organisation || next.location]
        .filter(Boolean)
        .join(" · "),
      look.icon,
      look.tone,
      canManageAgenda(user.role) && (
        <Link className="btn outline" to={`/agenda?id=${next.id}`}>
          {t("notifOpen")}
        </Link>
      ),
    );
  }
  return card(
    t("now"),
    null,
    t("homeCalmTitle"),
    next
      ? t("homeCalmNext", { what: next.visitorName, time: hm(next.start) })
      : t("homeCalmFree"),
    CoffeeIcon,
    "muted",
  );
}
