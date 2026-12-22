import {
  CaretRightIcon,
  CoffeeIcon,
  MosqueIcon,
  SunHorizonIcon,
} from "../../ui/icons";
import { Fragment, type ReactNode } from "react";
import { useNow } from "../../app/clock";
import { useSettings, useVisitorCategories } from "../../app/data";
import { type Appointment, endOf } from "../../data/models";
import { useI18n } from "../../i18n";
import { fridayPrayer, mondayOf, sameDay } from "../../lib/time";
import { Empty } from "../../ui/kit";
import { AppointmentPill, lookOf } from "../events";
import { HijriLine, useHijri } from "../../ui/tools";
import { ProtocolLine } from "../protocol";
import { freeBetween, weekOf } from "./Timeline";

/** The week as seven days: today in red, the chosen day in a disc. */
export function WeekStrip({
  day,
  on,
  onDay,
}: {
  day: Date;
  on: (d: Date) => Appointment[];
  onDay: (d: Date) => void;
}) {
  const { t, dayMark, longDay } = useI18n();
  const now = useNow();
  return (
    <div className="week-strip">
      {weekOf(mondayOf(day)).map((d) => {
        const n = on(d).length;
        return (
          <button
            key={d.getTime()}
            type="button"
            className={sameDay(d, now) ? "today" : undefined}
            aria-pressed={sameDay(d, day)}
            aria-label={`${longDay(d)} · ${t("appointmentsCount", { count: n })}`}
            onClick={() => onDay(d)}
          >
            <span>{dayMark(d)}</span>
            <b>{d.getDate()}</b>
            <i>{n > 0 && "•"}</i>
          </button>
        );
      })}
    </div>
  );
}

/** One day on a phone: its title, then its hours or its list. */
export function PhoneDay({
  day,
  items,
  onOpen,
  filter,
  hijriShown,
  children,
}: {
  day: Date;
  items: Appointment[];
  onOpen: (a: Appointment) => void;
  filter: ReactNode;
  hijriShown: boolean;
  /** The day hour by hour, in place of the list. */
  children?: ReactNode;
}) {
  const { t, longDay, hm, duration, range } = useI18n();
  const now = useNow();
  const i18n = useI18n();
  const cats = useVisitorCategories().byId;
  const hijri = useHijri()(day);
  const prayer = fridayPrayer(day, useSettings());
  return (
    <>
      {hijriShown && hijri && <HijriLine date={hijri} />}
      <div className="day-title">
        <h2 className="group-title">{longDay(day)}</h2>
        <span className="muted">
          {t("appointmentsCount", { count: items.length })}
        </span>
        {filter}
      </div>
      <ProtocolLine day={day} />
      {!children && prayer && (
        <p className="note tone-muted" style={{ marginBlockEnd: 10 }}>
          <MosqueIcon size={18} aria-hidden />
          {t("fridayPrayer")} · {range(prayer.start, prayer.end)}
        </p>
      )}
      {children ||
        (items.length ? (
          <div className="phone-day">
            {items.map((a, i) => {
              const live =
                a.status === "scheduled" && a.start <= now && now < endOf(a);
              const free = i > 0 ? freeBetween(items[i - 1], a) : 0;
              return (
                <Fragment key={a.id}>
                  {free >= 30 && (
                    <p className="free">
                      <CoffeeIcon size={16} aria-hidden />
                      {t("agendaFree", { duration: duration(free) })}
                    </p>
                  )}
                  <button
                    type="button"
                    className={`phone-ev ${live ? "live" : ""}`}
                    onClick={() => onOpen(a)}
                  >
                    <span>
                      <time>{hm(a.start)}</time>
                      <small>{hm(endOf(a))}</small>
                    </span>
                    <i
                      className={`tone-${lookOf(a, cats.get(a.categoryId), i18n).tone}`}
                      aria-hidden
                    />
                    <span style={{ minWidth: 0 }}>
                      <b dir="auto">{a.visitorName}</b>
                      <small dir="auto">{a.organisation || a.location}</small>
                      <span className="chips">
                        <AppointmentPill
                          appointment={a}
                          category={cats.get(a.categoryId)}
                        />
                        {live && <em>{t("statusNow")}</em>}
                      </span>
                    </span>
                    <CaretRightIcon
                      size={18}
                      className="flip muted"
                      aria-hidden
                    />
                  </button>
                </Fragment>
              );
            })}
          </div>
        ) : (
          <div className="box">
            <Empty icon={SunHorizonIcon}>{t("noAppointments")}</Empty>
          </div>
        ))}
    </>
  );
}
