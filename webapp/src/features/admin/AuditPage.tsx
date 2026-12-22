import {
  ClipboardTextIcon,
  MagnifyingGlassIcon,
  ScrollIcon,
} from "../../ui/icons";
import { useState } from "react";
import { useNow } from "../../app/clock";
import { useAudit } from "../../app/data";
import { type AuditArea, auditAreas, type AuditEntry } from "../../data/models";
import { useI18n } from "../../i18n";
import { matches } from "../../lib/search";
import { addDays, sameDay } from "../../lib/time";
import { Button, Empty, Loaded, BoxTitle } from "../../ui/kit";
import { PageHeader } from "../../ui/tools";
import { areaIcons, areaKey, auditDetail, auditVerb, LogRow } from "./log";

const page = 40;

/** Who did what, day by day. Nothing here can be changed. */
export function AuditPage() {
  const { t } = useI18n();
  const live = useAudit();
  return (
    <>
      <PageHeader title={t("navAudit")} subtitle={t("auditSubtitle")} />
      <Loaded live={live}>{(all) => <Log all={all} />}</Loaded>
    </>
  );
}

function Log({ all }: { all: AuditEntry[] }) {
  const i18n = useI18n();
  const { t, longDay } = i18n;
  const now = useNow();
  const [query, setQuery] = useState("");
  const [area, setArea] = useState<AuditArea | null>(null);
  const [limit, setLimit] = useState(page);
  const found = all.filter(
    (e) =>
      (!area || e.area === area) &&
      matches(
        query.trim(),
        e.actorName,
        e.target,
        auditDetail(e, i18n),
        auditVerb(e, i18n),
      ),
  );
  const today = all.filter((e) => sameDay(e.at, now));
  const days: { day: Date; entries: AuditEntry[] }[] = [];
  for (const e of found.slice(0, limit)) {
    const last = days.at(-1);
    if (last && sameDay(last.day, e.at)) last.entries.push(e);
    else days.push({ day: e.at, entries: [e] });
  }
  const name = (d: Date) =>
    sameDay(d, now)
      ? t("auditToday")
      : sameDay(d, addDays(now, -1))
        ? t("auditYesterday")
        : longDay(d);
  return (
    <>
      <div className="toolbar">
        <label className="search" style={{ flex: "1 1 300px", maxWidth: 420 }}>
          <span className="sr">{t("auditSearch")}</span>
          <MagnifyingGlassIcon size={19} aria-hidden />
          <input
            className="input"
            type="search"
            placeholder={t("auditSearch")}
            maxLength={80}
            value={query}
            onChange={(e) => {
              setQuery(e.target.value);
              setLimit(page);
            }}
          />
        </label>
        <p className="muted">
          {t("auditTodayCount", { count: today.length })}
          {today.length > 0 &&
            ` ${t("auditPeopleCount", { count: new Set(today.map((e) => e.actorUid)).size })}`}
        </p>
      </div>
      <div
        className="chips"
        role="group"
        aria-label={t("categoryLabel")}
        style={{ marginBlockEnd: 20 }}
      >
        <button
          type="button"
          className="chip"
          aria-pressed={!area}
          onClick={() => setArea(null)}
        >
          {t("auditAll")}
        </button>
        {auditAreas
          .filter((a) => all.some((e) => e.area === a))
          .map((a) => {
            const I = areaIcons[a];
            return (
              <button
                key={a}
                type="button"
                className="chip"
                aria-pressed={area === a}
                onClick={() => {
                  setArea(area === a ? null : a);
                  setLimit(page);
                }}
              >
                <I size={15} aria-hidden />
                {t(areaKey(a))}
              </button>
            );
          })}
      </div>
      {days.map(({ day, entries }) => (
        <section key={day.toDateString()} className="part">
          <div className="box-head">
            <BoxTitle icon={ScrollIcon} tone="instructions">
              {name(day)}
            </BoxTitle>
            <span className="count">{entries.length}</span>
          </div>
          <div className="box">
            <ul className="inner rows log">
              {entries.map((e) => (
                <LogRow key={e.id} entry={e} />
              ))}
            </ul>
          </div>
        </section>
      ))}
      {!found.length && (
        <div className="box">
          <Empty icon={ClipboardTextIcon}>{t("auditEmpty")}</Empty>
        </div>
      )}
      {found.length > limit && (
        <Button
          kind="ghost"
          wide
          style={{ marginBlockStart: 16 }}
          onClick={() => setLimit(limit + page)}
        >
          {t("webShowMore")}
        </Button>
      )}
    </>
  );
}
