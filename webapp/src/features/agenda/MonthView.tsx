import { CaretLeftIcon, CaretRightIcon } from "../../ui/icons";
import { useState } from "react";
import { useNow } from "../../app/clock";
import { useVisitorCategories } from "../../app/data";
import { type Appointment, endOf } from "../../data/models";
import { useI18n } from "../../i18n";
import { addDays, monthGridStart, sameDay, mondayOf } from "../../lib/time";
import { categoryTone } from "../../ui/kit";
import { lookOf } from "../events";

/** The weeks of a month: four, five or six of them. */
const cells = (month: Date) => {
  const start = monthGridStart(month);
  const all = Array.from({ length: 42 }, (_, i) => addDays(start, i));
  return all.filter(
    (_, i) => i < 7 || all[i - (i % 7)].getMonth() === month.getMonth(),
  );
};
const shownPerDay = 3;

export function MonthView({
  month,
  items,
  onDay,
  onOpen,
}: {
  month: Date;
  items: Appointment[];
  onDay: (d: Date) => void;
  onOpen: (a: Appointment) => void;
}) {
  const i18n = useI18n();
  const { t, weekday, longDay, hm } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const days = cells(month);
  return (
    <div className="box cal">
      <div className="month">
        {days.slice(0, 7).map((d) => (
          <span key={d.getTime()} className="kicker">
            {weekday(d)}
          </span>
        ))}
        {days.map((d) => {
          const day = items.filter((a) => sameDay(a.start, d));
          const cls = [
            "month-day",
            d.getMonth() !== month.getMonth() && "out",
            sameDay(d, now) && "today",
          ];
          return (
            <div
              key={d.getTime()}
              className={cls.filter(Boolean).join(" ")}
              onClick={(e) => e.target === e.currentTarget && onDay(d)}
            >
              <button
                type="button"
                aria-label={`${longDay(d)} · ${t("appointmentsCount", { count: day.length })}`}
                onClick={() => onDay(d)}
              >
                {d.getDate()}
              </button>
              {day.slice(0, shownPerDay).map((a) => (
                <span
                  key={a.id}
                  className={`month-ev tone-${lookOf(a, cats.get(a.categoryId), i18n).tone}`}
                  onClick={() => onOpen(a)}
                >
                  <time>{hm(a.start)}</time>
                  <span className="clip">{a.visitorName}</span>
                </span>
              ))}
              {day.length > shownPerDay && (
                <small className="muted">+ {day.length - shownPerDay}</small>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
}

/** The month on a phone: a short bar for each kind of the day, the day itself below. */
export function PhoneMonth({
  day,
  items,
  onDay,
}: {
  day: Date;
  items: Appointment[];
  onDay: (d: Date) => void;
}) {
  const i18n = useI18n();
  const { t, dayMark, longDay } = i18n;
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const days = cells(day);
  return (
    <div className="box phone-month">
      {days.slice(0, 7).map((d) => (
        <span key={d.getTime()} aria-hidden>
          {dayMark(d)}
        </span>
      ))}
      {days.map((d) => {
        const its = items.filter((a) => sameDay(a.start, d));
        return (
          <button
            key={d.getTime()}
            type="button"
            className={`${d.getMonth() !== day.getMonth() ? "out" : ""} ${sameDay(d, now) ? "today" : ""}`}
            aria-label={`${longDay(d)} · ${t("appointmentsCount", { count: its.length })}`}
            aria-pressed={sameDay(d, day)}
            onClick={() => onDay(d)}
          >
            <b>{d.getDate()}</b>
            <span>
              {its.slice(0, shownPerDay).map((a) => (
                <i
                  key={a.id}
                  className={`tone-${lookOf(a, cats.get(a.categoryId), i18n).tone}`}
                />
              ))}
            </span>
          </button>
        );
      })}
    </div>
  );
}

/** Twelve small months; one opens the month. */
export function YearView({
  year,
  onMonth,
}: {
  year: number;
  onMonth: (d: Date) => void;
}) {
  const { month } = useI18n();
  const now = useNow();
  return (
    <div className="year">
      {Array.from({ length: 12 }, (_, m) => {
        const first = new Date(year, m, 1);
        const name = month(first);
        const current = m === now.getMonth() && year === now.getFullYear();
        return (
          <button
            key={m}
            type="button"
            className={`box ${current ? "now" : ""}`}
            aria-label={name}
            onClick={() => onMonth(first)}
          >
            <b>{name.replace(/[\s\d\u0660-\u0669]+$/, "")}</b>
            <span aria-hidden>
              {cells(first).map((d) => (
                <i
                  key={d.getTime()}
                  className={
                    sameDay(d, now) ? "today" : d.getDay() % 6 ? "" : "rest"
                  }
                >
                  {d.getMonth() === m && d.getDate()}
                </i>
              ))}
            </span>
          </button>
        );
      })}
    </div>
  );
}

export function MiniMonth({
  day,
  items,
  onPick,
}: {
  day: Date;
  items: Appointment[];
  onPick: (d: Date) => void;
}) {
  const { t, month, weekday, longDay } = useI18n();
  const now = useNow();
  const [browsed, setBrowsed] = useState<Date | null>(null);
  const shown = browsed ?? day;
  const go = (n: number) =>
    setBrowsed(new Date(shown.getFullYear(), shown.getMonth() + n, 1));
  const days = cells(shown);
  const monday = mondayOf(day);
  return (
    <section className="box pad mini-box">
      <div style={{ display: "flex", alignItems: "center", marginBlockEnd: 8 }}>
        <h3 style={{ flex: 1, fontSize: "1rem" }}>{month(shown)}</h3>
        <button
          type="button"
          className="fold"
          aria-label={t("previousMonth")}
          onClick={() => go(-1)}
        >
          <CaretLeftIcon size={16} className="flip" aria-hidden />
        </button>
        <button
          type="button"
          className="fold"
          aria-label={t("nextMonth")}
          onClick={() => go(1)}
        >
          <CaretRightIcon size={16} className="flip" aria-hidden />
        </button>
      </div>
      <div className="mini">
        {days.slice(0, 7).map((d) => (
          <span key={d.getTime()} aria-hidden>
            {weekday(d).charAt(0).toUpperCase()}
          </span>
        ))}
        {days.map((d) => (
          <button
            key={d.getTime()}
            type="button"
            className={`${d.getMonth() !== shown.getMonth() ? "out" : ""} ${sameDay(d, now) ? "today" : ""} ${
              items.some((a) => sameDay(a.start, d)) ? "busy" : ""
            }`}
            aria-label={longDay(d)}
            aria-pressed={sameDay(d, day)}
            data-week={(d >= monday && d < addDays(monday, 7)) || undefined}
            onClick={() => {
              setBrowsed(null);
              onPick(d);
            }}
          >
            {d.getDate()}
          </button>
        ))}
      </div>
    </section>
  );
}

export function DaySummary({
  day,
  items,
  onOpen,
}: {
  day: Date;
  items: Appointment[];
  onOpen: (a: Appointment) => void;
}) {
  const { t, pick, longDay, hm } = useI18n();
  const now = useNow();
  const { list } = useVisitorCategories();
  const next = items.find((a) => a.status === "scheduled" && endOf(a) > now);
  return (
    <section className="box pad day-sum">
      <p>{longDay(day)}</p>
      <h3>{t("appointmentsCount", { count: items.length })}</h3>
      {next && (
        <>
          <p className="kicker" style={{ marginBlockEnd: 8 }}>
            {t("nextAppointment")}
          </p>
          <button
            type="button"
            className="focus-card slot"
            style={{ width: "100%", padding: 14 }}
            onClick={() => onOpen(next)}
          >
            <span className="when" style={{ marginBlockEnd: 2 }}>
              <time style={{ fontSize: "1.25rem" }}>{hm(next.start)}</time>
              {next.start <= now && <small>{t("statusNow")}</small>}
            </span>
            <b>{next.visitorName}</b>
            <span className="muted" style={{ fontSize: "0.875rem" }}>
              {next.organisation}
            </span>
          </button>
        </>
      )}
      <ul style={{ marginBlockStart: 14, display: "grid", gap: 8 }}>
        {list
          .map((c) => ({
            c,
            n: items.filter((a) => a.categoryId === c.id).length,
          }))
          .filter((x) => x.n)
          .map(({ c, n }) => (
            <li key={c.id} className={`legend tone-${categoryTone(c)}`}>
              <i aria-hidden />
              {pick(c.nameFr, c.nameAr)}
              <b>{n}</b>
            </li>
          ))}
      </ul>
    </section>
  );
}
