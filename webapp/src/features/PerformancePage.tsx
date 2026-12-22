import type { Icon } from "../ui/glyph";
import {
  ArmchairIcon,
  InfoIcon,
  TrendDownIcon,
  TrendUpIcon,
  CheckSquareIcon,
  ClipboardTextIcon,
  EqualsIcon,
  HandWavingIcon,
  HourglassMediumIcon,
  MegaphoneSimpleIcon,
  SignatureIcon,
  BuildingsIcon,
} from "../ui/icons";
import { useState } from "react";
import { useNow } from "../app/clock";
import {
  useAudiences,
  useDirectorates,
  useFolders,
  useInstructions,
  useMeetings,
  useModules,
  usePeople,
  useSummonsSince,
  useVisitsSince,
} from "../app/data";
import { useSession } from "../app/session";
import type { AppModule } from "../data/models";
import {
  asHandledBy,
  type Average,
  type DirectorateLine,
  type Figures,
  figuresOf,
} from "../data/figures";
import { useI18n } from "../i18n";
import { useMedia } from "../lib/media";
import { addDays, startOfDay } from "../lib/time";
import { BoxTitle, Empty, Loaded, Segmented, type Tone } from "../ui/kit";
import { PageHeader } from "../ui/tools";

type Tab = "figures" | "wait" | "directorates";

/** « 45 min », « 1 h 30 », « 2 j 5 h »; a dash for nothing. */
export function useSpan() {
  const { t, duration } = useI18n();
  return (m: Average) => {
    if (m === null) return "—";
    if (m < 1440) return duration(m);
    return t("daysHours", {
      days: Math.floor(m / 1440),
      hours: Math.floor((m % 1440) / 60),
    });
  };
}

/** The cabinet's work in figures, against the period just before. */
export function PerformancePage() {
  const { t } = useI18n();
  const { office } = useSession();
  const now = useNow();
  const [days, setDays] = useState(30);
  const [tab, setTab] = useState<Tab>("figures");
  const visits = useVisitsSince(2 * days - 1);
  const summons = useSummonsSince(2 * days - 1);
  const instructions = useInstructions().data ?? [];
  const audiences = useAudiences().data ?? [];
  const folders = asHandledBy(useFolders().data ?? [], office);
  const meetings = useMeetings().data ?? [];
  const people = usePeople().data ?? [];
  const directorates = useDirectorates().data ?? [];
  const to = addDays(startOfDay(now), 1);
  const from = addDays(to, -days);
  const records = {
    now,
    visits: visits.data ?? [],
    summons: summons.data ?? [],
    instructions,
    audiences,
    folders,
    meetings,
  };
  const show = (x: Tab) => tab === x;
  return (
    <>
      <PageHeader title={t("navPerformance")} subtitle={t("perfSubtitle")} />
      <div className="period chips" role="group" aria-label={t("webPeriod")}>
        {[7, 30, 90].map((n) => (
          <button
            key={n}
            type="button"
            className="chip"
            aria-pressed={days === n}
            onClick={() => setDays(n)}
          >
            {t("perfDays", { count: n })}
          </button>
        ))}
      </div>
      <div className="toolbar">
        <div className="page-tabs">
          <Segmented
            wide
            label={t("navPerformance")}
            value={tab}
            onChange={setTab}
            options={[
              { value: "figures", label: t("perfTabFigures") },
              { value: "wait", label: t("perfTabWait") },
              { value: "directorates", label: t("perfTabDirectorates") },
            ]}
          />
        </div>
      </div>
      <Loaded live={visits}>
        {() => {
          const current = figuresOf(records, from, to, people, directorates);
          const before = figuresOf(records, addDays(from, -days), from);
          return (
            <div className="stack">
              {show("figures") && <Cards now={current} before={before} />}
              {show("wait") && (
                <WaitChart days={current.days} average={current.wait} />
              )}
              {show("directorates") && (
                <Directorates lines={current.directorates} />
              )}
              {show("figures") && (
                <p className="muted perf-note">
                  <InfoIcon size={16} aria-hidden /> {t("perfTrial")}
                </p>
              )}
            </div>
          );
        }}
      </Loaded>
    </>
  );
}

function Cards({ now: n, before: b }: { now: Figures; before: Figures }) {
  const { t } = useI18n();
  const on = useModules();
  const span = useSpan();
  const cards: [
    AppModule | null,
    Icon,
    Tone,
    string,
    Average,
    Average,
    "rate" | "time",
    string,
  ][] = [
    [
      "instructions",
      ClipboardTextIcon,
      "instructions",
      "perfOnTime",
      n.onTime,
      b.onTime,
      "rate",
      t("perfOnTimeSub", { done: n.done, late: n.lateNow }),
    ],
    [
      null,
      ArmchairIcon,
      "waiting",
      "perfWait",
      n.wait,
      b.wait,
      "time",
      t("perfWaitSub", { visitors: n.visitors, long: n.longWaits }),
    ],
    [
      null,
      MegaphoneSimpleIcon,
      "progress",
      "perfSummons",
      n.summonAnswer,
      b.summonAnswer,
      "time",
      t("perfSummonsSub", { count: n.summons }),
    ],
    [
      "audiences",
      HandWavingIcon,
      "people",
      "perfRequests",
      n.requestsRate,
      b.requestsRate,
      "rate",
      n.requestAnswer === null
        ? t("perfRequestsSubNone", { answered: n.answered, total: n.requests })
        : t("perfRequestsSub", {
            answered: n.answered,
            total: n.requests,
            time: span(n.requestAnswer),
          }),
    ],
    [
      "folders",
      SignatureIcon,
      "folders",
      "perfSign",
      n.signTime,
      b.signTime,
      "time",
      t("perfSignSub", {
        received: n.foldersReceived,
        decided: n.foldersDecided,
      }),
    ],
    [
      "meetings",
      CheckSquareIcon,
      "ok",
      "perfDecisions",
      n.decisionsRate,
      b.decisionsRate,
      "rate",
      t("perfDecisionsSub", { done: n.decisionsDone, total: n.decisions }),
    ],
  ];
  return (
    <section aria-label={t("perfTabFigures")}>
      <ul className="perf-cards">
        {cards
          .filter(([m]) => !m || on(m))
          .map(([, icon, tone, label, value, before, kind, sub]) => (
            <li key={label} className="box pad">
              <BoxTitle icon={icon} tone={tone}>
                {t(label)}
              </BoxTitle>
              {value === null ? (
                <p className="muted">{t("perfNoData")}</p>
              ) : (
                <>
                  <strong>
                    {kind === "rate" ? `${value} %` : span(value)}
                  </strong>
                  <small>{sub}</small>
                  <Trend now={value} before={before} kind={kind} />
                </>
              )}
            </li>
          ))}
      </ul>
    </section>
  );
}

/** Shares are compared in points; times by their share, and shorter is better. */
function Trend({
  now,
  before,
  kind,
}: {
  now: Average;
  before: Average;
  kind: "rate" | "time";
}) {
  const { t } = useI18n();
  const phone = useMedia("(max-width: 599px)");
  if (now === null || before === null) return null;
  const delta =
    kind === "rate"
      ? now - before
      : before
        ? ((now - before) / before) * 100
        : 0;
  const same = Math.abs(delta) < (kind === "rate" ? 2 : 5);
  const better = delta > 0 === (kind === "rate");
  const sign = delta > 0 ? "+" : "−";
  const count = Math.abs(Math.round(delta));
  const I = same ? EqualsIcon : delta > 0 ? TrendUpIcon : TrendDownIcon;
  const word = t(
    same
      ? "perfSame"
      : `${better ? "perfBetter" : "perfWorse"}${phone ? "Short" : ""}`,
  );
  return (
    <span className="trend">
      <I
        size={17}
        className={same ? "muted" : `tone-${better ? "ok" : "urgent"}`}
        aria-hidden
      />
      {word}
      {!phone &&
        !same &&
        kind === "rate" &&
        ` · ${t("perfPoints", { sign, count })}`}
    </span>
  );
}

function WaitChart({
  days,
  average,
}: {
  days: Figures["days"];
  average: Average;
}) {
  const { t, longDay, shortDay } = useI18n();
  const span = useSpan();
  const [at, setAt] = useState<number | null>(null);
  const worst = Math.max(...days.map((d) => d.wait ?? 0), 0);
  // Whole quarters of an hour; four lines at most.
  const step = [5, 10, 15, 30, 60, 120, 240].find((s) => worst / s <= 4) ?? 480;
  const top = Math.max(1, Math.ceil(worst / step)) * step;
  const ticks = Array.from({ length: top / step + 1 }, (_, i) => i * step);
  const tip = (d: Figures["days"][number]) =>
    d.visitors
      ? t("perfWaitTip", {
          day: longDay(d.day),
          visitors: d.visitors,
          wait: span(d.wait),
        })
      : `${longDay(d.day)} · ${t("perfNoVisitors")}`;
  const move = (e: React.KeyboardEvent) => {
    const dir = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
    if (!dir) return;
    e.preventDefault();
    const n = document.documentElement.dir === "rtl" ? -dir : dir;
    setAt((x) =>
      Math.min(
        days.length - 1,
        Math.max(0, (x ?? (n > 0 ? -1 : days.length)) + n),
      ),
    );
  };
  const shown = at === null ? undefined : days[at];
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={HourglassMediumIcon} tone="waiting">
          {t("perfWaitChart")}
        </BoxTitle>
        {average !== null && (
          <span className="muted end avg-word">
            {t("perfAverage", { time: span(average) })}
          </span>
        )}
      </div>
      <div className="box">
        <p className="muted panel-hint">{t("perfWaitChartHint")}</p>
        {worst === 0 ? (
          <Empty icon={HourglassMediumIcon}>{t("perfNoData")}</Empty>
        ) : (
          <figure className="chart">
            <div className="chart-ticks" aria-hidden>
              {ticks.map((n) => (
                <span key={n} style={{ insetBlockEnd: `${(n / top) * 100}%` }}>
                  {n}
                </span>
              ))}
            </div>
            <div
              className="chart-plot"
              tabIndex={0}
              role="group"
              aria-label={t("perfWaitChart")}
              onKeyDown={move}
              onBlur={() => setAt(null)}
              onPointerLeave={() => setAt(null)}
            >
              {ticks.map((n) => (
                <hr key={n} style={{ insetBlockEnd: `${(n / top) * 100}%` }} />
              ))}
              {days.map((d, i) => (
                <span
                  key={d.day.getTime()}
                  className={`chart-col ${i === at ? "on" : ""}`}
                  onPointerEnter={() => setAt(i)}
                  onPointerDown={() => setAt(i)}
                >
                  {d.wait !== null && (
                    <i style={{ height: `${(d.wait / top) * 100}%` }} />
                  )}
                </span>
              ))}
              {average !== null && (
                <div
                  className="chart-avg"
                  style={{ insetBlockEnd: `${(average / top) * 100}%` }}
                />
              )}
              {shown && (
                <div
                  className="chart-tip"
                  style={{
                    insetInlineStart: `clamp(110px, ${((at! + 0.5) / days.length) * 100}%, calc(100% - 110px))`,
                  }}
                >
                  {tip(shown)}
                </div>
              )}
            </div>
            <div className="chart-days" aria-hidden>
              <span>{shortDay(days[0].day)}</span>
              <span>{shortDay(days[Math.floor(days.length / 2)].day)}</span>
              <span>{shortDay(days.at(-1)!.day)}</span>
            </div>
            <p className="sr" role="status">
              {shown && tip(shown)}
            </p>
            <ul className="sr">
              {days.map((d) => (
                <li key={d.day.getTime()}>{tip(d)}</li>
              ))}
            </ul>
          </figure>
        )}
      </div>
    </section>
  );
}

function Directorates({ lines }: { lines: DirectorateLine[] }) {
  const { t, pick } = useI18n();
  const span = useSpan();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={BuildingsIcon} tone="progress">
          {t("perfByDirectorate")}
        </BoxTitle>
      </div>
      <div className="box">
        {lines.length ? (
          <ul className="inner rows perf-dirs">
            {lines.map((l) => (
              <li key={l.directorate.id}>
                <div>
                  <b>{pick(l.directorate.nameFr, l.directorate.nameAr)}</b>
                  <small>
                    {[
                      t("perfLine", {
                        given: l.given,
                        late: l.lateNow,
                        folders: l.folders,
                      }),
                      l.averageDelay !== null &&
                        t("perfLateBy", { time: span(l.averageDelay) }),
                    ]
                      .filter(Boolean)
                      .join(" · ")}
                  </small>
                </div>
                {l.onTimeRate === null ? (
                  <span className="muted">—</span>
                ) : (
                  <span
                    className={`meter tone-${l.onTimeRate < 60 ? "urgent" : "ok"}`}
                  >
                    <span aria-hidden>
                      <i style={{ width: `${l.onTimeRate}%` }} />
                    </span>
                    {t("perfOnTimeShort", { rate: l.onTimeRate })}
                  </span>
                )}
              </li>
            ))}
          </ul>
        ) : (
          <Empty icon={ClipboardTextIcon}>{t("perfNoData")}</Empty>
        )}
      </div>
    </section>
  );
}
