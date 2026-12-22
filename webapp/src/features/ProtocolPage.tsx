import {
  ArrowCounterClockwiseIcon,
  CalendarDotsIcon,
  MagnifyingGlassIcon,
  PlusIcon,
  TrashIcon,
} from "../ui/icons";
import { useState } from "react";
import { useSettings, useToday } from "../app/data";
import { useSession } from "../app/session";
import {
  nextDate,
  protocolCalendar,
  type ProtocolDay,
  type ProtocolKind,
  protocolKinds,
} from "../data/protocol";
import { useI18n } from "../i18n";
import { matches } from "../lib/search";
import { hijriMonthNames, hijriOf } from "../lib/time";
import {
  Button,
  Chips,
  Dialog,
  Empty,
  Field,
  Pill,
  Segmented,
  useAct,
  useSubmit,
} from "../ui/kit";
import { PageHeader } from "../ui/tools";
import { protocolIcon, protocolKindKey, protocolTone } from "./protocol";
import { Select } from "../ui/select";

const soonDays = 7;

export const ProtocolPage = () => <Calendar />;
export const ProtocolAdmin = () => <Calendar editable />;

function Calendar({ editable }: { editable?: boolean }) {
  const { t, month } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const s = useSettings();
  const today = useToday();
  const [q, setQ] = useState("");
  const [kind, setKind] = useState<ProtocolKind | "all">("all");
  const [editing, setEditing] = useState<ProtocolDay | "new" | null>(null);
  const all = protocolCalendar(s);
  const rows = all
    .filter(
      (d) =>
        (kind === "all" || d.kind === kind) && matches(q, d.nameFr, d.nameAr),
    )
    .map((d) => ({ day: d, date: nextDate(d, today, s.hijriAdjust) }))
    .sort((a, b) => a.date.getTime() - b.date.getTime());
  const months = [...new Set(rows.map((r) => month(r.date)))];
  const save = (days: ProtocolDay[] | null) =>
    api.saveSettings({ protocolDays: days });
  return (
    <>
      <PageHeader
        back
        title={t("protocolCalendar")}
        subtitle={t("protocolCalendarSubtitle")}
      />
      <div className="toolbar">
        <label className="search grow">
          <span className="sr">{t("protocolSearch")}</span>
          <MagnifyingGlassIcon size={19} aria-hidden />
          <input
            className="input"
            type="search"
            value={q}
            placeholder={t("protocolSearch")}
            onChange={(e) => setQ(e.target.value)}
          />
        </label>
        {editable && s.protocolDays && (
          <Button
            kind="ghost"
            icon={ArrowCounterClockwiseIcon}
            onClick={() => {
              const before = s.protocolDays!;
              void act(
                () => save(null),
                t("protocolRestored"),
                () => save(before),
              );
            }}
          >
            {t("protocolRestore")}
          </Button>
        )}
        {editable && (
          <Button icon={PlusIcon} onClick={() => setEditing("new")}>
            {t("protocolAdd")}
          </Button>
        )}
      </div>
      <div className="filter-row">
        <Chips
          hideLabel
          label={t("webProtocolKinds")}
          value={kind}
          onChange={setKind}
          options={[
            {
              value: "all" as const,
              label: `${t("auditAll")} · ${all.length}`,
            },
            ...protocolKinds.map((k) => ({
              value: k,
              label: `${t(protocolKindKey[k])} · ${all.filter((d) => d.kind === k).length}`,
              icon: protocolIcon[k],
            })),
          ]}
        />
      </div>
      {!rows.length && (
        <div className="box">
          <Empty icon={CalendarDotsIcon}>{t("protocolEmpty")}</Empty>
        </div>
      )}
      <div className="stack">
        {months.map((m) => (
          <section key={m} className="part">
            <div className="box-head">
              <h2 className="group-title">{m}</h2>
            </div>
            <div className="box">
              <ul className="protocol-days">
                {rows
                  .filter((r) => month(r.date) === m)
                  .map((r) => (
                    <li key={r.day.id}>
                      <DayCard
                        {...r}
                        onEdit={editable ? () => setEditing(r.day) : undefined}
                      />
                    </li>
                  ))}
              </ul>
            </div>
          </section>
        ))}
      </div>
      {editing && (
        <Editor
          day={editing === "new" ? undefined : editing}
          onSave={(d) => save([...all.filter((x) => x.id !== d.id), d])}
          onDelete={(d) => save(all.filter((x) => x.id !== d.id))}
          onClose={() => setEditing(null)}
        />
      )}
    </>
  );
}

export function useDaysAway() {
  const { t } = useI18n();
  const today = useToday();
  return (date: Date) => {
    const n = Math.round((date.getTime() - today.getTime()) / 86_400_000);
    return {
      n,
      label: t(
        n === 0 ? "today" : n === 1 ? "protocolTomorrow" : "protocolInDays",
        { count: n },
      ),
    };
  };
}

function DayCard({
  day: d,
  date,
  onEdit,
}: {
  day: ProtocolDay;
  date: Date;
  onEdit?: () => void;
}) {
  const { t, lang, pick, fullDay, shortDay } = useI18n();
  const away = useDaysAway()(date);
  const soon = away.n <= soonDays;
  const I = protocolIcon[d.kind];
  const body = (
    <>
      <span className={`leaf ${soon ? "on" : ""}`} aria-hidden>
        <small>{shortDay(date).split(" ").at(-1)}</small>
        <b>{date.getDate()}</b>
      </span>
      <span className="about">
        <b>{pick(d.nameFr, d.nameAr)}</b>
        <small>
          {fullDay(date)}
          {d.hijri && ` · ${d.day} ${hijriMonthNames[lang][d.month - 1]}`}
        </small>
        <span className="tags">
          <Pill tone={protocolTone[d.kind]} icon={I}>
            {t(protocolKindKey[d.kind])}
          </Pill>
          {soon && <Pill tone="accent">{away.label}</Pill>}
        </span>
      </span>
    </>
  );
  return onEdit ? (
    <button
      type="button"
      className="inner protocol-day"
      title={t("protocolEdit")}
      onClick={onEdit}
    >
      {body}
    </button>
  ) : (
    <div className="inner protocol-day">{body}</div>
  );
}

function Editor({
  day,
  onSave,
  onDelete,
  onClose,
}: {
  day?: ProtocolDay;
  onSave: (d: ProtocolDay) => Promise<void>;
  onDelete: (d: ProtocolDay) => Promise<void>;
  onClose: () => void;
}) {
  const { t, lang, fullDay, month: monthName } = useI18n();
  const today = useToday();
  const { hijriAdjust } = useSettings();
  const { busy, submit } = useSubmit(onClose);
  const [d, setD] = useState<ProtocolDay>(
    () =>
      day ?? {
        id: `p-${crypto.randomUUID()}`,
        kind: "observance",
        nameFr: "",
        nameAr: "",
        month: today.getMonth() + 1,
        day: today.getDate(),
        hijri: false,
      },
  );
  const [tried, setTried] = useState(false);
  const patch = (p: Partial<ProtocolDay>) => {
    const next = { ...d, ...p };
    setD({ ...next, day: Math.min(next.day, daysIn(next)) });
  };
  const country = d.kind === "nationalDay";
  const missing = (v: string) =>
    tried && !v.trim() ? t("webRequired") : undefined;
  const switchCalendar = (hijri: boolean) => {
    if (hijri === d.hijri) return;
    // The same day, said in the other calendar.
    const next = nextDate(d, today, hijriAdjust);
    const h = hijriOf(next, hijriAdjust);
    patch(
      hijri
        ? { hijri, month: h.month, day: h.day }
        : { hijri, month: next.getMonth() + 1, day: next.getDate() },
    );
  };
  return (
    <Dialog
      title={t(day ? "protocolEdit" : "protocolAdd")}
      onClose={onClose}
      foot={
        <>
          {day && (
            <Button
              kind="danger"
              icon={TrashIcon}
              busy={busy}
              style={{ marginInlineEnd: "auto" }}
              onClick={() =>
                void submit(() => onDelete(day), t("protocolDeleted"))
              }
            >
              {t("protocolDelete")}
            </Button>
          )}
          <Button
            busy={busy}
            onClick={() => {
              setTried(true);
              if (!d.nameFr.trim() || !d.nameAr.trim()) return;
              const clean = {
                ...d,
                nameFr: d.nameFr.trim(),
                nameAr: d.nameAr.trim(),
              };
              void submit(() => onSave(clean), t("protocolSaved"));
            }}
          >
            {t("save")}
          </Button>
        </>
      }
    >
      <div className="form">
        <Chips
          hideLabel
          label={t("webProtocolKinds")}
          value={d.kind}
          onChange={(kind) => patch({ kind })}
          options={protocolKinds.map((k) => ({
            value: k,
            label: t(protocolKindKey[k]),
            icon: protocolIcon[k],
          }))}
        />
        <Field
          label={t(country ? "protocolCountryFr" : "protocolNameFr")}
          value={d.nameFr}
          maxLength={80}
          error={missing(d.nameFr)}
          onChange={(nameFr) => patch({ nameFr })}
        />
        <Field
          label={t(country ? "protocolCountryAr" : "protocolNameAr")}
          lang="ar"
          value={d.nameAr}
          maxLength={80}
          error={missing(d.nameAr)}
          onChange={(nameAr) => patch({ nameAr })}
        />
        <Segmented
          wide
          label={t("protocolCalendar")}
          value={d.hijri ? "hijri" : "gregorian"}
          onChange={(v) => switchCalendar(v === "hijri")}
          options={[
            { value: "gregorian", label: t("protocolGregorian") },
            { value: "hijri", label: t("protocolHijri") },
          ]}
        />
        <div className="two">
          <Select
            label={t("protocolDay")}
            value={String(d.day)}
            onChange={(v) => patch({ day: +v })}
            options={Array.from({ length: daysIn(d) }, (_, i) => ({
              value: String(i + 1),
              label: String(i + 1),
            }))}
          />
          <Select
            label={t("protocolMonth")}
            value={String(d.month)}
            onChange={(v) => patch({ month: +v })}
            options={Array.from({ length: 12 }, (_, i) => ({
              value: String(i + 1),
              label: d.hijri
                ? hijriMonthNames[lang][i]
                : monthName(new Date(2024, i, 1)).replace(/\s*\d+$/, ""),
            }))}
          />
        </div>
        <p className="muted">
          {t("protocolNextOn", {
            date: fullDay(nextDate(d, today, hijriAdjust)),
          })}
        </p>
      </div>
    </Dialog>
  );
}

/** 29 February exists every four years: it stays allowed. */
const daysIn = (d: Pick<ProtocolDay, "hijri" | "month">) =>
  d.hijri ? 30 : new Date(2024, d.month, 0).getDate();
