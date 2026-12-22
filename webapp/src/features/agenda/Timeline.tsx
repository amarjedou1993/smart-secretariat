import { MosqueIcon, WarningCircleIcon } from "../../ui/icons";
import { useLayoutEffect, useRef, useState } from "react";
import { useNow } from "../../app/clock";
import { useSettings, useVisitorCategories } from "../../app/data";
import { useSession } from "../../app/session";
import { type Appointment, endOf } from "../../data/models";
import { useI18n } from "../../i18n";
import { useMedia } from "../../lib/media";
import { lanes } from "../../lib/lanes";
import {
  addDays,
  addMinutes,
  atMinute,
  fridayPrayer,
  minuteOfDay,
  prayerClash,
  sameDay,
} from "../../lib/time";
import { useAct } from "../../ui/kit";
import { AppointmentPill, lookOf } from "../events";

const snap = 15;
const gutter = 64;

interface Moving {
  id: string;
  start: Date;
  minutes: number;
}

/** One day or a week, hour by hour. Drag to move, pull the bottom to resize. */
export function Timeline({
  days,
  items,
  onOpen,
  onAdd,
  onDay,
}: {
  days: Date[];
  items: Appointment[];
  onOpen: (a: Appointment) => void;
  onAdd: (start: Date) => void;
  onDay: (d: Date) => void;
}) {
  const i18n = useI18n();
  const { t, weekday, longDay, range, hm, dayTime, duration, ar } = i18n;
  const { api } = useSession();
  const settings = useSettings();
  const cats = useVisitorCategories().byId;
  const act = useAct();
  const now = useNow();
  /** Pixels: one day alone has room for its names. */
  const phone = useMedia("(max-width: 767px)");
  const hour = days.length > 1 ? 64 : phone ? 76 : 96;
  const scroll = useRef<HTMLDivElement>(null);
  const [moving, setMoving] = useState<Moving | null>(null);
  const [slot, setSlot] = useState<Date | null>(null);
  /** A drag ends with a click on the same block: that one opens nothing. */
  const dragged = useRef(false);

  const shown = items.map((a) =>
    moving?.id === a.id ? { ...a, ...moving } : a,
  );
  const first = Math.min(7, ...shown.map((a) => a.start.getHours()));
  const last = Math.max(
    20,
    ...shown.map((a) =>
      sameDay(a.start, endOf(a)) ? Math.ceil(minuteOfDay(endOf(a)) / 60) : 24,
    ),
  );
  const top = (d: Date) => ((minuteOfDay(d) - first * 60) / 60) * hour;
  const week = days.length > 1;
  const columns = `${gutter}px repeat(${days.length}, minmax(${week ? 104 : 0}px, 1fr))`;

  const firstDay = days[0].getTime();
  const lead = shown.length
    ? Math.min(...shown.map((a) => minuteOfDay(a.start)))
    : 9 * 60;
  const aim = useRef(0);
  aim.current = Math.max(0, ((lead - 60 - first * 60) / 60) * hour);
  useLayoutEffect(() => {
    // Opens on the first appointment rather than on an empty dawn.
    scroll.current?.scrollTo({ top: aim.current });
  }, [firstDay, days.length]);

  function drag(e: React.PointerEvent<HTMLElement>, a: Appointment) {
    dragged.current = false;
    if (e.button !== 0 || e.pointerType === "touch" || a.status !== "scheduled")
      return;
    const block = e.currentTarget;
    const resize = !!(e.target as HTMLElement).closest(".grip");
    const col = block.parentElement!.getBoundingClientRect().width;
    const box = scroll.current!;
    const from = { x: e.clientX, y: e.clientY, scroll: box.scrollTop };
    const at = days.findIndex((d) => sameDay(d, a.start));
    let next: Moving = { id: a.id, start: a.start, minutes: a.minutes };
    const onMove = (m: PointerEvent) => {
      const dx = (m.clientX - from.x) * (ar ? -1 : 1);
      const dy = m.clientY - from.y + box.scrollTop - from.scroll;
      if (!dragged.current && Math.hypot(dx, dy) < 5) return;
      dragged.current = true;
      const delta = Math.round(((dy / hour) * 60) / snap) * snap;
      if (resize) {
        next = {
          ...next,
          minutes: Math.max(
            snap,
            Math.min(a.minutes + delta, 24 * 60 - minuteOfDay(a.start)),
          ),
        };
      } else {
        const to = Math.max(
          0,
          Math.min(days.length - 1, at + Math.round(dx / col)),
        );
        const minute = Math.max(
          first * 60,
          Math.min(minuteOfDay(a.start) + delta, last * 60 - a.minutes),
        );
        next = { ...next, start: atMinute(days[to], minute) };
      }
      setMoving(next);
    };
    const stop = () => {
      removeEventListener("pointermove", onMove);
      removeEventListener("pointerup", drop);
      removeEventListener("pointercancel", cancel);
      // After the click that ends this drag.
      setTimeout(() => (dragged.current = false));
    };
    const cancel = () => {
      stop();
      setMoving(null);
    };
    const drop = async () => {
      const moved = dragged.current;
      stop();
      if (!moved) return;
      const clash = prayerClash(next.start, next.minutes, settings);
      if (clash) {
        await act(
          async () => {},
          t("errPrayerClash", { start: hm(clash.start), end: hm(clash.end) }),
        );
      } else if (
        next.start.getTime() !== a.start.getTime() ||
        next.minutes !== a.minutes
      ) {
        await act(
          () => api.reschedule(a, next.start, next.minutes),
          resize
            ? t("appointmentResized", { duration: duration(next.minutes) })
            : t("appointmentMovedTo", { time: dayTime(next.start) }),
          () =>
            api.reschedule(
              { ...a, start: next.start, minutes: next.minutes },
              a.start,
              a.minutes,
            ),
        );
      }
      setMoving(null);
    };
    // On the window: the block itself is redrawn when it changes day.
    addEventListener("pointermove", onMove);
    addEventListener("pointerup", drop);
    addEventListener("pointercancel", cancel);
  }

  const slotAt = (e: React.MouseEvent<HTMLElement>, day: Date) => {
    const y = e.clientY - e.currentTarget.getBoundingClientRect().top;
    return atMinute(day, first * 60 + Math.floor(y / (hour / 2)) * 30);
  };

  return (
    <div className="box cal">
      <div
        className="cal-scroll"
        ref={scroll}
        tabIndex={0}
        role="region"
        aria-label={t("navAgenda")}
      >
        {week && (
          <div className="cal-days" style={{ gridTemplateColumns: columns }}>
            <span />
            {days.map((d) => (
              <button
                key={d.getTime()}
                type="button"
                className={sameDay(d, now) ? "today" : ""}
                aria-label={longDay(d)}
                onClick={() => onDay(d)}
              >
                {weekday(d)}
                <b>{d.getDate()}</b>
              </button>
            ))}
          </div>
        )}
        <div
          className="cal-grid"
          style={{
            gridTemplateColumns: columns,
            height: (last - first) * hour + 24,
            paddingBlockStart: 12,
            ["--hour" as string]: `${hour}px`,
          }}
        >
          <div className="cal-hours" aria-hidden>
            {Array.from({ length: last - first }, (_, i) => (
              <span key={i} style={{ insetBlockStart: i * hour }}>
                {hm(atMinute(days[0], (first + i) * 60))}
              </span>
            ))}
          </div>
          {days.map((d) => {
            const today = sameDay(d, now);
            const prayer = fridayPrayer(d, settings);
            const placed = lanes(
              shown
                .filter((a) => sameDay(a.start, d))
                .map((a) => ({ a, start: a.start, end: endOf(a) })),
            );
            return (
              <div
                key={d.getTime()}
                className={`cal-col ${today && week ? "today" : ""}`}
                onPointerMove={(e) =>
                  setSlot(
                    e.target === e.currentTarget &&
                      e.pointerType === "mouse" &&
                      !moving
                      ? slotAt(e, d)
                      : null,
                  )
                }
                onPointerLeave={() => setSlot(null)}
                onClick={(e) =>
                  e.target === e.currentTarget &&
                  !dragged.current &&
                  onAdd(slotAt(e, d))
                }
              >
                {prayer && (
                  <div
                    className="prayer"
                    style={{
                      insetBlockStart: top(prayer.start),
                      height: top(prayer.end) - top(prayer.start),
                    }}
                    title={t("fridayPrayer")}
                  >
                    <MosqueIcon size={17} aria-hidden />
                    <span className={week ? "sr" : ""}>
                      {t("fridayPrayer")}
                    </span>
                  </div>
                )}
                {slot && sameDay(slot, d) && (
                  <div
                    className="cal-add"
                    style={{ insetBlockStart: top(slot) + 1 }}
                    aria-hidden
                  >
                    + {hm(slot)}
                  </div>
                )}
                {placed.map(({ item: { a }, lane, of }) => {
                  const height = Math.max(24, (a.minutes / 60) * hour - 3);
                  const c = cats.get(a.categoryId);
                  const look = lookOf(a, c, i18n);
                  const tiny = height < (week ? 40 : 50);
                  return (
                    <button
                      key={a.id}
                      type="button"
                      className={`event tone-${look.tone} ${tiny ? "tiny" : ""} ${a.status === "done" ? "done" : ""} ${
                        moving?.id === a.id ? "moving" : ""
                      }`}
                      style={{
                        insetBlockStart: top(a.start) + 1,
                        height,
                        insetInlineStart: `calc(${(lane / of) * 100}% + 4px)`,
                        width: `calc(${100 / of}% - ${week ? 8 : 16}px)`,
                      }}
                      onPointerDown={(e) => drag(e, a)}
                      onClick={() => !dragged.current && onOpen(a)}
                    >
                      <b className="clip" dir="auto">
                        {a.urgent && (
                          <WarningCircleIcon
                            size={14}
                            weight="fill"
                            className="urgent-mark"
                            aria-label={t("urgentPill")}
                          />
                        )}
                        {a.visitorName}
                      </b>
                      {!(week && tiny) && (
                        <time>
                          {week || tiny
                            ? hm(a.start)
                            : range(a.start, endOf(a))}
                        </time>
                      )}
                      {!week && !phone && height >= 60 && of === 1 && (
                        <span className="ev-pills">
                          <AppointmentPill appointment={a} category={c} />
                        </span>
                      )}
                      {a.status === "scheduled" && (
                        <span className="grip" aria-hidden />
                      )}
                    </button>
                  );
                })}
                {today &&
                  minuteOfDay(now) >= first * 60 &&
                  minuteOfDay(now) < last * 60 && (
                    <div
                      className={`nowline ${week ? "" : "timed"}`}
                      data-time={hm(now)}
                      style={{ insetBlockStart: top(now) }}
                      aria-hidden
                    />
                  )}
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}

export const weekOf = (monday: Date) =>
  Array.from({ length: 7 }, (_, i) => addDays(monday, i));
export const freeBetween = (a: Appointment, b: Appointment) =>
  Math.round(
    (b.start.getTime() - addMinutes(a.start, a.minutes).getTime()) / 60_000,
  );
