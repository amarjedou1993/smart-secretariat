import { CaretLeftIcon, CaretRightIcon, XIcon } from "./icons";
import { useEffect, useId, useRef, useState } from "react";
import { createPortal } from "react-dom";
import { useI18n } from "../i18n";
import {
  addDays,
  dateValue,
  fromValues,
  mondayOf,
  sameDay,
  startOfDay,
} from "../lib/time";
import { Button, Dialog } from "./kit";

const two = (n: number) => String(n).padStart(2, "0");

/**
 * A day, a time or both, as one field: it opens Apple's calendar and its
 * two wheels. Values are written « 2026-12-22 » and « 14:30 »; give only
 * the pair that is asked for.
 */
export function MomentField({
  label,
  date,
  onDate,
  time,
  onTime,
  min,
  error,
  optional,
}: {
  label: string;
  date?: string;
  onDate?: (v: string) => void;
  time?: string;
  onTime?: (v: string) => void;
  /** The first day one may choose. */
  min?: string;
  error?: string;
  /** May be left, or made, empty. */
  optional?: boolean;
}) {
  const { t, dayTime, fullDay } = useI18n();
  const id = useId();
  const [open, setOpen] = useState(false);
  const button = useRef<HTMLButtonElement>(null);
  const at = fromValues(
    onDate ? (date ?? "") : "2026-01-01",
    onTime ? (time ?? "") : "00:00",
  );
  const words = !at
    ? ""
    : onDate && onTime
      ? dayTime(at)
      : onDate
        ? fullDay(at)
        : time!;
  const close = () => {
    setOpen(false);
    button.current?.focus();
  };
  return (
    <div className="field">
      <div className="fcell dated">
        <label id={`${id}-l`} htmlFor={id}>
          {label}
        </label>
        <button
          ref={button}
          id={id}
          type="button"
          className="input"
          aria-labelledby={`${id}-l ${id}-v`}
          aria-haspopup="dialog"
          aria-describedby={error ? `${id}-e` : undefined}
          data-invalid={error ? true : undefined}
          onClick={() => setOpen(true)}
        >
          <span id={`${id}-v`} className={words ? "value" : "value none"}>
            {words || t("choose")}
          </span>
        </button>
        {optional && words && (
          <button
            type="button"
            className="clear"
            aria-label={t("webClear", { label })}
            onClick={() => onDate?.("")}
          >
            <XIcon size={16} aria-hidden />
          </button>
        )}
      </div>
      {error && (
        <p className="err" id={`${id}-e`} role="alert">
          {error}
        </p>
      )}
      {open &&
        createPortal(
          <MomentDialog
            title={label}
            date={onDate && (date || dateValue(new Date()))}
            time={onTime && (time || "09:00")}
            min={min}
            onClose={close}
            onPick={(d, h) => {
              if (d) onDate?.(d);
              if (h) onTime?.(h);
              close();
            }}
          />,
          document.body,
        )}
    </div>
  );
}

function MomentDialog({
  title,
  date,
  time,
  min,
  onClose,
  onPick,
}: {
  title: string;
  date?: string;
  time?: string;
  min?: string;
  onClose: () => void;
  onPick: (date?: string, time?: string) => void;
}) {
  const { t } = useI18n();
  const [day, setDay] = useState(date);
  const [hour, setHour] = useState(time);
  return (
    <Dialog
      small
      title={title}
      onClose={onClose}
      foot={<Button onClick={() => onPick(day, hour)}>{t("choose")}</Button>}
    >
      <div className="moment">
        {day && <Calendar value={day} min={min} onChange={setDay} />}
        {hour && <TimeWheels value={hour} onChange={setHour} />}
      </div>
    </Dialog>
  );
}

function Calendar({
  value,
  min,
  onChange,
}: {
  value: string;
  min?: string;
  onChange: (v: string) => void;
}) {
  const { t, month, dayMark, fullDay } = useI18n();
  const day = fromValues(value, "00:00")!;
  // A day already chosen may be before the first one allowed.
  const first =
    min && min < value ? fromValues(min, "00:00") : min ? day : null;
  const [shown, setShown] = useState(
    () => new Date(day.getFullYear(), day.getMonth(), 1),
  );
  const grid = useRef<HTMLDivElement>(null);
  const byKey = useRef(false);
  useEffect(() => {
    if (byKey.current)
      grid.current
        ?.querySelector<HTMLElement>('[aria-selected="true"]')
        ?.focus();
    byKey.current = false;
  }, [value]);
  const today = startOfDay(new Date());
  const start = mondayOf(shown);
  const last = new Date(shown.getFullYear(), shown.getMonth() + 1, 0);
  const rows = Math.ceil((((shown.getDay() + 6) % 7) + last.getDate()) / 7);
  const turn = (n: number) =>
    setShown(new Date(shown.getFullYear(), shown.getMonth() + n, 1));
  const go = (d: Date) => {
    if (first && d < first) return;
    byKey.current = true;
    setShown(new Date(d.getFullYear(), d.getMonth(), 1));
    onChange(dateValue(d));
  };
  return (
    <div className="calendar">
      <div className="calendar-head">
        <b aria-live="polite">{month(shown)}</b>
        <button
          type="button"
          aria-label={t("previousMonth")}
          disabled={!!first && shown <= first}
          onClick={() => turn(-1)}
        >
          <CaretLeftIcon size={18} className="flip" aria-hidden />
        </button>
        <button
          type="button"
          aria-label={t("nextMonth")}
          onClick={() => turn(1)}
        >
          <CaretRightIcon size={18} className="flip" aria-hidden />
        </button>
      </div>
      <div
        ref={grid}
        role="grid"
        aria-label={month(shown)}
        onKeyDown={(e) => {
          const side = document.documentElement.dir === "rtl" ? -1 : 1;
          const step = {
            ArrowRight: side,
            ArrowLeft: -side,
            ArrowDown: 7,
            ArrowUp: -7,
          }[e.key];
          if (!step) return;
          e.preventDefault();
          go(addDays(day, step));
        }}
      >
        <div className="week marks" role="row">
          {Array.from({ length: 7 }, (_, i) => (
            <span key={i} role="columnheader">
              {dayMark(addDays(start, i))}
            </span>
          ))}
        </div>
        {Array.from({ length: rows }, (_, w) => (
          <div key={w} className="week" role="row">
            {Array.from({ length: 7 }, (_, i) => {
              const d = addDays(start, w * 7 + i);
              if (d.getMonth() !== shown.getMonth())
                return <span key={i} role="gridcell" />;
              const on = sameDay(d, day);
              return (
                <button
                  key={i}
                  type="button"
                  role="gridcell"
                  aria-selected={on}
                  aria-current={sameDay(d, today) ? "date" : undefined}
                  aria-label={fullDay(d)}
                  disabled={!!first && d < first}
                  tabIndex={
                    on ||
                    (day.getMonth() !== shown.getMonth() && d.getDate() === 1)
                      ? 0
                      : -1
                  }
                  onClick={() => onChange(dateValue(d))}
                >
                  {d.getDate()}
                </button>
              );
            })}
          </div>
        ))}
      </div>
    </div>
  );
}

/** Hours and minutes on two wheels. Minutes go by five; a time that is not a multiple keeps its own line. */
function TimeWheels({
  value,
  onChange,
}: {
  value: string;
  onChange: (v: string) => void;
}) {
  const { t } = useI18n();
  const [h, m] = value.split(":").map(Number);
  const [minutes] = useState(() =>
    Array.from({ length: 60 }, (_, i) => i).filter(
      (i) => i % 5 === 0 || i === m,
    ),
  );
  const [hours] = useState(() => Array.from({ length: 24 }, (_, i) => i));
  // A time reads hours then minutes, in Arabic too.
  return (
    <div className="wheels" dir="ltr">
      <Wheel
        label={t("webHours")}
        values={hours}
        value={h}
        onChange={(v) => onChange(`${two(v)}:${two(m)}`)}
      />
      <b aria-hidden>:</b>
      <Wheel
        label={t("webMinutes")}
        values={minutes}
        value={m}
        onChange={(v) => onChange(`${two(h)}:${two(v)}`)}
      />
    </div>
  );
}

const line = 40;
function Wheel({
  label,
  values,
  value,
  onChange,
}: {
  label: string;
  values: number[];
  value: number;
  onChange: (v: number) => void;
}) {
  const ref = useRef<HTMLDivElement>(null);
  const n = values.length;
  // Several turns of the same numbers: it goes round either way.
  const turns = Math.ceil(120 / n) | 1;
  const middle = ((turns - 1) / 2) * n;
  const [start] = useState(value);
  const typed = useRef({ text: "", at: 0 });
  useEffect(() => {
    ref.current!.scrollTop = (middle + values.indexOf(start)) * line;
  }, [middle, start, values]);
  const step = (by: number) =>
    ref.current!.scrollTo({
      top: (Math.round(ref.current!.scrollTop / line) + by) * line,
      behavior: "smooth",
    });
  const settle = useRef(0);
  useEffect(() => () => clearTimeout(settle.current), []);
  return (
    <div
      ref={ref}
      className="wheel"
      role="spinbutton"
      tabIndex={0}
      aria-label={label}
      aria-valuenow={value}
      aria-valuemin={values[0]}
      aria-valuemax={values[n - 1]}
      aria-valuetext={two(value)}
      onScroll={(e) => {
        const w = e.currentTarget;
        const v = values[Math.round(w.scrollTop / line) % n];
        if (v !== undefined && v !== value) onChange(v);
        clearTimeout(settle.current);
        settle.current = window.setTimeout(() => {
          const at = Math.round(w.scrollTop / line);
          if (at < n || at >= (turns - 1) * n)
            w.scrollTop = (middle + (at % n)) * line;
        }, 160);
      }}
      onKeyDown={(e) => {
        const by = { ArrowDown: 1, ArrowUp: -1, PageDown: 3, PageUp: -3 }[
          e.key
        ];
        if (by) {
          e.preventDefault();
          step(by);
        } else if (/^\d$/.test(e.key)) {
          const old =
            Date.now() - typed.current.at < 1200 ? typed.current.text : "";
          const text = `${old}${e.key}`.slice(-2);
          typed.current = { text, at: Date.now() };
          const at = values.indexOf(+text);
          if (at >= 0) ref.current!.scrollTop = (middle + at) * line;
        }
      }}
    >
      {Array.from({ length: turns * n }, (_, i) => (
        <span
          key={i}
          className={values[i % n] === value ? "on" : undefined}
          aria-hidden
          onClick={() =>
            ref.current!.scrollTo({ top: i * line, behavior: "smooth" })
          }
        >
          {two(values[i % n])}
        </span>
      ))}
    </div>
  );
}
