import {
  CalendarDotsIcon,
  CaretLeftIcon,
  CaretRightIcon,
  ColumnsIcon,
  FunnelSimpleIcon,
  GridNineIcon,
  ListBulletsIcon,
  PlusIcon,
  PrinterIcon,
  RowsIcon,
} from "../../ui/icons";
import { useState } from "react";
import { useSearchParams } from "react-router";
import {
  useAppointments,
  useToday,
  useVisitorCategories,
} from "../../app/data";
import { useHead } from "../../app/words";
import type { Appointment } from "../../data/models";
import { useI18n } from "../../i18n";
import { useMedia } from "../../lib/media";
import {
  addDays,
  dateValue,
  fromValues,
  mondayOf,
  monthGridStart,
  sameDay,
} from "../../lib/time";
import type { Icon } from "../../ui/glyph";
import {
  Button,
  categoryTone,
  Loaded,
  Menu,
  RoundButton,
  Segmented,
} from "../../ui/kit";
import { HijriLine, PageHeader, useHijri } from "../../ui/tools";
import { AppointmentDetail } from "./AppointmentDetail";
import { AppointmentEditor } from "./AppointmentEditor";
import { ProtocolLine } from "../protocol";
import { DaySheet } from "./DaySheet";
import {
  DaySummary,
  MiniMonth,
  MonthView,
  PhoneMonth,
  YearView,
} from "./MonthView";
import { PhoneDay, WeekStrip } from "./PhoneDay";
import { Timeline, weekOf } from "./Timeline";

type View = "day" | "list" | "week" | "month" | "year";
const views: Record<View, [word: string, icon: Icon]> = {
  day: ["agendaViewDay", RowsIcon],
  list: ["agendaViewList", ListBulletsIcon],
  week: ["agendaViewWeek", ColumnsIcon],
  month: ["agendaViewMonth", CalendarDotsIcon],
  year: ["agendaViewYear", GridNineIcon],
};

/** The view, the day and the opened appointment live in the address. */
export function AgendaPage() {
  const { t, pick, fullDay, shortDay, month } = useI18n();
  const head = useHead();
  const today = useToday();
  const hijri = useHijri();
  const phone = useMedia("(max-width: 767px)");
  const [params, setParams] = useSearchParams();
  const [adding, setAdding] = useState<Date | true | null>(null);
  const [hidden, setHidden] = useState<ReadonlySet<string>>(new Set());
  const { list } = useVisitorCategories();

  const asked = params.get("v") as View | null;
  const wanted: View = asked && asked in views ? asked : "day";
  const view = wanted === (phone ? "week" : "list") ? "day" : wanted;
  const day = fromValues(params.get("d") ?? "", "00:00") ?? today;
  const opened = params.get("id");
  const set = (next: { v?: View; d?: Date; id?: string | null }) =>
    setParams(
      (p) => {
        if (next.v) p.set("v", next.v);
        if (next.d) p.set("d", dateValue(next.d));
        if (next.id) p.set("id", next.id);
        else p.delete("id");
        return p;
      },
      { replace: true },
    );

  // Six weeks around the month: every view and the small month read them.
  const live = useAppointments(monthGridStart(day), 42);
  const all = (live.data ?? []).filter((a) => a.status !== "cancelled");
  const items = all.filter((a) => !hidden.has(a.categoryId));
  const on = (d: Date) => items.filter((a) => sameDay(a.start, d));
  // Opened from another page: it may be outside the weeks on screen.
  const nearToday = useAppointments(today, 1).data ?? [];
  const current = [...(live.data ?? []), ...nearToday].find(
    (a) => a.id === opened,
  );

  const monday = mondayOf(day);
  const step = (n: number) =>
    set({
      d:
        view === "year"
          ? new Date(day.getFullYear() + n, day.getMonth(), 1)
          : view === "month"
            ? new Date(day.getFullYear(), day.getMonth() + n, 1)
            : addDays(day, view === "week" || phone ? 7 * n : n),
    });
  const title =
    view === "year"
      ? String(day.getFullYear())
      : view === "month" || phone
        ? month(day)
        : view === "week"
          ? `${shortDay(monday).replace(/^\S+\s/, "")} – ${shortDay(addDays(monday, 6)).replace(/^\S+\s/, "")}`
          : fullDay(day);
  const names: Record<View, [string, string]> = {
    day: ["previousDay", "nextDay"],
    week: ["previousWeek", "nextWeek"],
    list: ["previousWeek", "nextWeek"],
    month: ["previousMonth", "nextMonth"],
    year: ["previousYear", "nextYear"],
  };
  const [before, after] = names[phone && view === "day" ? "week" : view];
  const here =
    view === "year"
      ? day.getFullYear() === today.getFullYear()
      : phone && view !== "month"
        ? +monday === +mondayOf(today)
        : view === "month" && !phone
          ? day.getMonth() === today.getMonth() &&
            day.getFullYear() === today.getFullYear()
          : sameDay(day, today);
  const open = (a: Appointment) => set({ id: a.id });

  const filter = (
    <Menu
      label={t("agendaFilter")}
      items={list.map((c) => ({
        label: pick(c.nameFr, c.nameAr),
        dot: categoryTone(c),
        checked: !hidden.has(c.id),
        keepOpen: true,
        onPick: () => {
          const next = new Set(hidden);
          if (!next.delete(c.id)) next.add(c.id);
          setHidden(next);
        },
      }))}
      button={(p) => (
        <RoundButton
          icon={FunnelSimpleIcon}
          label={t("agendaFilter")}
          badge={hidden.size}
          {...p}
        />
      )}
    />
  );

  return (
    <>
      <PageHeader
        title={t("agendaTitle", { head })}
        subtitle={t("agendaSubtitle")}
      />
      <div className="toolbar agenda-bar">
        <h2 className="agenda-title">{title}</h2>
        <button
          type="button"
          className="dots"
          aria-label={t(before)}
          title={t(before)}
          onClick={() => step(-1)}
        >
          <CaretLeftIcon size={20} className="flip" aria-hidden />
        </button>
        <button
          type="button"
          className="dots"
          aria-label={t(after)}
          title={t(after)}
          onClick={() => step(1)}
        >
          <CaretRightIcon size={20} className="flip" aria-hidden />
        </button>
        <span className="grow" />
        {phone ? (
          <>
            <Menu
              label={t("agendaView")}
              items={[
                ...(["day", "list", "month", "year"] as const).map((v) => ({
                  label: t(views[v][0]),
                  icon: views[v][1],
                  checked: v === view,
                  onPick: () => set({ v }),
                })),
                {
                  label: t("daySheetPrint"),
                  icon: PrinterIcon,
                  apart: true,
                  onPick: () => window.print(),
                },
              ]}
              button={(p) => (
                <RoundButton
                  icon={views[view][1]}
                  label={`${t("agendaView")} · ${t(views[view][0])}`}
                  {...p}
                />
              )}
            />
            <RoundButton
              icon={PlusIcon}
              label={t("newAppointment")}
              onClick={() => addSuggested(day)}
            />
          </>
        ) : (
          <>
            <RoundButton
              icon={PrinterIcon}
              label={t("daySheetPrint")}
              onClick={() => window.print()}
            />
            {filter}
            <Segmented
              label={t("navAgenda")}
              value={view}
              onChange={(v) => set({ v })}
              options={(["day", "week", "month", "year"] as const).map((v) => ({
                value: v,
                label: t(views[v][0]),
                icon: views[v][1],
              }))}
            />
            <Button icon={PlusIcon} onClick={() => addSuggested(day)}>
              {t("newAppointment")}
            </Button>
          </>
        )}
      </div>
      {!phone && (view === "day" || view === "week") && hijri(day) && (
        <HijriLine date={hijri(day)!} />
      )}
      {view === "day" && !phone && <ProtocolLine day={day} />}
      <Loaded live={live}>
        {() =>
          view === "year" ? (
            <YearView
              year={day.getFullYear()}
              onMonth={(d) => set({ v: "month", d })}
            />
          ) : phone ? (
            <>
              {view === "month" ? (
                <PhoneMonth day={day} items={items} onDay={(d) => set({ d })} />
              ) : (
                <WeekStrip day={day} on={on} onDay={(d) => set({ d })} />
              )}
              <PhoneDay
                day={day}
                items={on(day)}
                onOpen={open}
                filter={filter}
                hijriShown={view !== "month"}
              >
                {view === "day" && (
                  <Timeline
                    days={[day]}
                    items={on(day)}
                    onOpen={open}
                    onAdd={setAdding}
                    onDay={() => {}}
                  />
                )}
              </PhoneDay>
            </>
          ) : view === "month" ? (
            <MonthView
              month={day}
              items={items}
              onDay={(d) => set({ v: "day", d })}
              onOpen={open}
            />
          ) : view === "week" ? (
            <Timeline
              days={weekOf(monday)}
              items={items.filter(
                (a) => a.start >= monday && a.start < addDays(monday, 7),
              )}
              onOpen={open}
              onAdd={setAdding}
              onDay={(d) => set({ v: "day", d })}
            />
          ) : (
            <div className="agenda">
              <Timeline
                days={[day]}
                items={on(day)}
                onOpen={open}
                onAdd={setAdding}
                onDay={() => {}}
              />
              <aside>
                <MiniMonth day={day} items={items} onPick={(d) => set({ d })} />
                <DaySummary day={day} items={on(day)} onOpen={open} />
              </aside>
            </div>
          )
        }
      </Loaded>
      {!here && (
        <button
          type="button"
          className="today-pill"
          onClick={() => set({ d: today })}
        >
          {t("today")}
        </button>
      )}
      <DaySheet day={day} items={all.filter((a) => sameDay(a.start, day))} />
      {current && (
        <AppointmentDetail
          key={current.id}
          appointment={current}
          onClose={() => set({ id: null })}
        />
      )}
      {adding && (
        <AppointmentEditor
          start={adding === true ? undefined : adding}
          onClose={() => setAdding(null)}
        />
      )}
    </>
  );

  /** Today: the next free half hour. Another day: nine o'clock. */
  function addSuggested(d: Date) {
    if (sameDay(d, today) || d < today) setAdding(true);
    else setAdding(new Date(d.getFullYear(), d.getMonth(), d.getDate(), 9));
  }
}
