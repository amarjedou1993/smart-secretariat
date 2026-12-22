import type { Icon } from "../ui/glyph";
import {
  BellRingingIcon,
  CalendarBlankIcon,
  ArmchairIcon,
  SignOutIcon,
  TicketIcon,
  XIcon,
} from "../ui/icons";
import { useEffect, useRef, useState } from "react";
import { useNavigate } from "react-router";
import { useNow } from "../app/clock";
import { useModules, useOfficeDay, usePeople, useSettings } from "../app/data";
import { useSession, useUser } from "../app/session";
import type { OfficeId, Person } from "../data/models";
import { protocolOn } from "../data/protocol";
import { wallBoard } from "../data/wall";
import { translate, useI18n } from "../i18n";
import { play } from "../lib/sounds";
import { hijriLabel, timeValue } from "../lib/time";
import { Button, Dialog, Portrait, Square, type Tone } from "../ui/kit";
import { usePageTitle } from "../ui/tools";
import { protocolIcon } from "./protocol";

const officeKey: Record<OfficeId, string> = {
  minister: "wallOfficeMinister",
  sg: "wallOfficeSg",
};

/** The hall speaks both languages at once, French first. */
function Both({
  k,
  args,
  as: Tag = "p",
  className = "",
}: {
  k: string;
  args?: Record<string, string>;
  as?: "p" | "h1" | "h2";
  className?: string;
}) {
  return (
    <Tag className={`both ${className}`}>
      <span lang="fr">{translate("fr", k, args)}</span>
      <span lang="ar" dir="rtl">
        {translate("ar", k, args)}
      </span>
    </Tag>
  );
}
const longDate = (d: Date, locale: string) => {
  const s = new Intl.DateTimeFormat(locale, {
    weekday: "long",
    day: "numeric",
    month: "long",
    year: "numeric",
  }).format(d);
  return s.charAt(0).toUpperCase() + s.slice(1);
};

/** The hall's television: read from afar, touched by nobody. */
export function WallPage() {
  const { t } = useI18n();
  const now = useNow();
  const on = useModules();
  const s = useSettings();
  const sg = on("sgOffice");
  const minister = useOfficeDay("minister");
  const second = useOfficeDay("sg", sg);
  const board = wallBoard(now, [
    { office: "minister", ...minister },
    ...(sg ? [{ office: "sg" as const, ...second }] : []),
  ]);
  const people = usePeople().data ?? [];
  const heads: Record<OfficeId, Person | undefined> = {
    minister: people.find((p) => p.role === "minister"),
    sg: sg ? people.find((p) => p.role === "secretaryGeneral") : undefined,
  };
  usePageTitle(t("navWall"));
  useWakeLock();

  // A new number: one chime, as in a bank. Not for one called long ago.
  const { call } = board;
  const last = useRef<string | null>(null);
  useEffect(() => {
    if (!call || call.id === last.current) return;
    last.current = call.id;
    if (Date.now() - call.at.getTime() < 60_000) play("call");
  }, [call]);

  const event = protocolOn(now, s).at(0)?.day;
  const EventIcon = event && protocolIcon[event.kind];
  const hijri = on("protocol");
  return (
    <main className="wall" dir="ltr">
      <div className="wall-side">
        <div className="wall-brand">
          <span className="mono" aria-hidden>
            S
          </span>
          <p className="both">
            <span lang="fr">{s.ministryFr}</span>
            <span lang="ar" dir="rtl">
              {s.ministryAr}
            </span>
          </p>
        </div>
        <div>
          <time className="wall-clock">{timeValue(now)}</time>
          <p className="both wall-date">
            <span lang="fr">{longDate(now, "fr-FR")}</span>
            <span lang="ar" dir="rtl">
              {longDate(now, "ar-u-nu-latn-ca-gregory")}
            </span>
          </p>
          {hijri && (
            <p className="both wall-hijri">
              <span lang="fr">{hijriLabel(now, "fr", s.hijriAdjust)}</span>
              <span lang="ar" dir="rtl">
                {hijriLabel(now, "ar", s.hijriAdjust)}
              </span>
            </p>
          )}
          {event && EventIcon && (
            <div className="wall-event">
              <EventIcon size="1.5em" aria-hidden />
              {event.kind === "nationalDay" ? (
                <p className="both">
                  <span lang="fr">
                    {translate("fr", "protocolNationalDay", {
                      country: event.nameFr,
                    })}
                  </span>
                  <span lang="ar" dir="rtl">
                    {translate("ar", "protocolNationalDay", {
                      country: event.nameAr,
                    })}
                  </span>
                </p>
              ) : (
                <p className="both">
                  <span lang="fr">{event.nameFr}</span>
                  <span lang="ar" dir="rtl">
                    {event.nameAr}
                  </span>
                </p>
              )}
            </div>
          )}
        </div>
        <Both as="h1" k="wallWelcome" className="wall-welcome" />
      </div>

      <div className="wall-main">
        <section
          key={call?.id ?? "none"}
          className={`wall-call ${call ? "on" : ""}`}
          aria-live="polite"
        >
          {call ? (
            <>
              {heads[call.office] && (
                <WallPortrait person={heads[call.office]!} />
              )}
              <div>
                <div className="wall-now">
                  <BellRingingIcon size="1.4em" aria-hidden />
                  <Both k="wallCalling" />
                </div>
                <Both k={officeKey[call.office]} as="h2" />
                <Both k="wallProceed" className="wall-proceed" />
              </div>
              <strong className="wall-ticket">
                <small>N°</small>
                {call.ticket}
              </strong>
            </>
          ) : (
            <>
              <div>
                <span className="wall-badge" aria-hidden>
                  <TicketIcon size="2em" />
                </span>
                <Both k="wallPatience" className="wall-patience" />
              </div>
              {(["minister", "sg"] as const).map(
                (o) =>
                  heads[o] && (
                    <figure key={o}>
                      <WallPortrait person={heads[o]} />
                      <figcaption className="both">
                        <span lang="fr">{heads[o].titleFr}</span>
                        <span lang="ar" dir="rtl">
                          {heads[o].titleAr}
                        </span>
                      </figcaption>
                    </figure>
                  ),
              )}
            </>
          )}
        </section>

        <section className="wall-box">
          <WallTitle icon={CalendarBlankIcon} tone="agenda" k="wallProgramme" />
          {board.programme.length ? (
            <ul className="wall-list">
              {board.programme.map((a) => (
                <li key={a.id}>
                  <time>{timeValue(a.start)}</time>
                  <div>
                    <b dir="auto">{a.visitorName}</b>
                    {(a.subject ?? a.organisation) && (
                      <span dir="auto">{a.subject ?? a.organisation}</span>
                    )}
                  </div>
                </li>
              ))}
            </ul>
          ) : (
            <Both k="wallNoProgramme" className="wall-none" />
          )}
        </section>

        <section className="wall-box">
          <WallTitle icon={ArmchairIcon} tone="waiting" k="wallNext" />
          {board.next.map(({ office, tickets }) => (
            <div key={office} className="wall-queue">
              <div className="wall-office">
                {heads[office] && <WallPortrait person={heads[office]} />}
                <Both k={officeKey[office]} />
              </div>
              {tickets.length ? (
                <ol>
                  {tickets.map((n) => (
                    <li key={n}>{n}</li>
                  ))}
                </ol>
              ) : (
                <Both k="wallNobodyWaiting" className="wall-none" />
              )}
            </div>
          ))}
        </section>
      </div>
      <Corner />
    </main>
  );
}

const WallTitle = ({
  icon,
  tone,
  k,
}: {
  icon: Icon;
  tone: Tone;
  k: string;
}) => (
  <div className={`wall-title tone-${tone}`}>
    <Square icon={icon} tone={tone} />
    <Both k={k} as="h2" />
  </div>
);

const WallPortrait = ({ person }: { person: Person }) => (
  <span className="wall-portrait">
    <Portrait person={person} name={person.fullName} />
  </span>
);

/** The screen's own account only signs out, and never by a stray touch. */
function Corner() {
  const { t } = useI18n();
  const go = useNavigate();
  const { auth } = useSession();
  const alone = useUser().role === "wallScreen";
  const [asking, setAsking] = useState(false);
  const label = t(alone ? "wallSignOut" : "wallExit");
  const I = alone ? SignOutIcon : XIcon;
  return (
    <div className="wall-corner" dir={document.documentElement.dir}>
      <button
        type="button"
        className="round"
        aria-label={label}
        title={label}
        onClick={() => (alone ? setAsking(true) : void go("/"))}
      >
        <I size={15} aria-hidden />
      </button>
      {asking && (
        <Dialog
          narrow
          title={t("wallSignOutTitle")}
          onClose={() => setAsking(false)}
          foot={
            <Button onClick={() => void auth.signOut()}>{t("signOut")}</Button>
          }
        >
          <p>{t("wallSignOutBody")}</p>
        </Dialog>
      )}
    </div>
  );
}

/** Keeps the television awake where the browser knows how. */
function useWakeLock() {
  useEffect(() => {
    let lock: WakeLockSentinel | undefined;
    let left = false;
    const ask = async () => {
      if (document.visibilityState !== "visible" || !("wakeLock" in navigator))
        return;
      try {
        lock = await navigator.wakeLock.request("screen");
        if (left) await lock.release();
      } catch {
        // Refused, on a low battery for example.
      }
    };
    void ask();
    document.addEventListener("visibilitychange", ask);
    return () => {
      left = true;
      document.removeEventListener("visibilitychange", ask);
      void lock?.release().catch(() => {});
    };
  }, []);
}
