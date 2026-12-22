import type { ReactNode } from "react";
import { createPortal } from "react-dom";
import { useNow } from "../app/clock";
import {
  useAppointments,
  useAudiences,
  useFolders,
  useInstructions,
  useMeetings,
  useSettings,
  useSummonsSince,
  useVisitorCategories,
  useVisitsSince,
} from "../app/data";
import { useSession } from "../app/session";
import { asHandledBy, type Average, type Week, weekOf } from "../data/figures";
import { translate, useI18n } from "../i18n";
import { dateValue, mondayOf, startOfDay, timeValue } from "../lib/time";
import { Button, Dialog } from "../ui/kit";
import { isVisit } from "../data/events";
import { kinds } from "./events";

type Args = Record<string, string | number>;
const fr = (key: string, args?: Args) => translate("fr", key, args);
const ar = (key: string, args?: Args) => translate("ar", key, args);
const date = (d: Date) => dateValue(d).split("-").reverse().join("/");
const dateTime = (d: Date) => `${date(d)} ${timeValue(d)}`;
const daysSince = (a: Date, b: Date) =>
  Math.round((startOfDay(b).getTime() - startOfDay(a).getTime()) / 86_400_000);

/** « 45 min », « 1 h 30 », « 2 j 5 h »: the same in both columns. */
function span(m: Average) {
  if (m === null) return "—";
  const n = Math.round(m);
  if (n < 60) return `${n} min`;
  if (n < 1440)
    return `${Math.floor(n / 60)} h ${String(n % 60).padStart(2, "0")}`;
  return `${Math.floor(n / 1440)} j ${Math.floor((n % 1440) / 60)} h`;
}

/** Read on the screen, then printed or kept as a PDF by the browser. */
export function ReportDialog({ onClose }: { onClose: () => void }) {
  const { t } = useI18n();
  const { office } = useSession();
  const now = useNow();
  const monday = mondayOf(now);
  const past = daysSince(monday, now);
  const visits = useVisitsSince(past).data;
  const summons = useSummonsSince(past).data;
  // This week and the seven days ahead fit in two weeks.
  const agenda = useAppointments(monday, 14).data;
  const categories = useVisitorCategories().byId;
  const instructions = useInstructions().data ?? [];
  const audiences = useAudiences().data ?? [];
  const folders = useFolders().data ?? [];
  const meetings = useMeetings().data ?? [];
  const week =
    visits &&
    summons &&
    agenda &&
    weekOf(
      {
        now,
        visits,
        summons,
        instructions,
        audiences,
        meetings,
        folders: asHandledBy(folders, office),
      },
      agenda,
      categories,
    );
  const print = () => {
    // The browser proposes the page's title as the name of the PDF.
    const before = document.title;
    document.title = `${t("reportFile")}-${dateValue(monday)}`;
    window.print();
    document.title = before;
  };
  return (
    <>
      <Dialog
        wide
        title={t("reportTitle")}
        onClose={onClose}
        foot={week && <Button onClick={print}>{t("reportPrint")} · PDF</Button>}
      >
        {week ? (
          <Report week={week} />
        ) : (
          <div role="status">
            <p className="muted">{t("reportPreparing")}</p>
            <div
              className="skeleton"
              style={{ minHeight: 320, marginBlockStart: 12 }}
            />
          </div>
        )}
      </Dialog>
      {week &&
        createPortal(
          <div className="print-only" aria-hidden>
            <Report week={week} />
          </div>,
          document.body,
        )}
    </>
  );
}

const Ar = ({ children }: { children: ReactNode }) => (
  <span lang="ar" dir="rtl">
    {children}
  </span>
);

function Title({ k }: { k: string }) {
  return (
    <h3>
      <span>{fr(k)}</span>
      <Ar>{ar(k)}</Ar>
    </h3>
  );
}

function Table({ heads, rows }: { heads: string[]; rows: ReactNode[][] }) {
  if (!rows.length) {
    return (
      <p className="nothing">
        <span>{fr("reportNone")}</span>
        <Ar>{ar("reportNone")}</Ar>
      </p>
    );
  }
  return (
    <div className="report-scroll" tabIndex={0}>
      <table>
        <thead>
          <tr>
            {heads.map((h) => (
              <th key={h} scope="col">
                {fr(h)} <Ar>{ar(h)}</Ar>
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((r, i) => (
            <tr key={i}>
              {r.map((c, j) => (
                <td key={j} dir="auto">
                  {c}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

/** French on the left, Arabic on the right, whatever language is on screen. */
function Report({ week: w }: { week: Week }) {
  const s = useSettings();
  const { office } = useSession();
  const cats = useVisitorCategories().byId;
  const rate = (n: number | null) => (n === null ? "—" : `${n} %`);
  const figures: [string, string | number, boolean?][] = [
    ["reportAppointments", w.held],
    ["reportVip", w.vip],
    ["reportVisitors", w.visitors],
    ["reportWait", span(w.wait)],
    ["reportMeetingsHeld", w.meetings.length],
    ["reportDecisions", w.decisions],
    ["reportGiven", w.given],
    ["reportDone", w.done],
    ["reportOnTime", rate(w.onTime)],
    ["reportLateCount", w.late.length, w.late.length > 0],
    ["reportRequests", `${w.requests} / ${w.answered}`],
    ["reportSummons", w.summons],
    ["reportSummonAnswer", span(w.summonAnswer)],
    ["reportFolders", `${w.foldersReceived} / ${w.foldersSigned}`],
    ["reportSignTime", span(w.signTime)],
  ];
  const range = { from: date(w.from), to: date(w.to) };
  const officeKey = office === "sg" ? "wallOfficeSg" : "wallOfficeMinister";
  return (
    <article className="report" lang="fr" dir="ltr">
      <header>
        <p className="kicker">
          <span>{s.ministryFr}</span>
          <Ar>{s.ministryAr}</Ar>
        </p>
        <h2>
          <span>{fr("reportTitle")}</span>
          <Ar>{ar("reportTitle")}</Ar>
        </h2>
        <p>
          <span>
            {fr(officeKey)} · {fr("reportWeek", range)}
          </span>
          <Ar>
            {ar(officeKey)} · {ar("reportWeek", range)}
          </Ar>
        </p>
      </header>
      <Title k="reportKeyFigures" />
      <dl>
        {figures.map(([k, v, alert]) => (
          <div key={k} className={alert ? "bad" : undefined}>
            <dt>
              <span>{fr(k)}</span>
              <Ar>{ar(k)}</Ar>
            </dt>
            <dd>{v}</dd>
          </div>
        ))}
      </dl>
      <Title k="reportWeekMeetings" />
      <Table
        heads={[
          "reportColDate",
          "reportColSubject",
          "reportColPeople",
          "reportColDecisions",
        ]}
        rows={w.meetings.map((m) => [
          dateTime(m.start),
          m.title,
          m.invitees.length + (m.guests?.length ?? 0),
          m.decisions?.length ?? 0,
        ])}
      />
      <Title k="reportLate" />
      <Table
        heads={[
          "reportColSubject",
          "reportColOwner",
          "reportColDue",
          "reportColLate",
        ]}
        rows={w.late.map((i) => [
          i.title || fr("voiceInstruction"),
          i.toName,
          date(i.dueAt!),
          <b key="late" className="alert">
            {fr("reportDays", { days: daysSince(i.dueAt!, w.to) })}
          </b>,
        ])}
      />
      {w.oldFolders.length > 0 && (
        <>
          <Title k="reportOldFolders" />
          <Table
            heads={[
              "reportColSubject",
              "reportColOwner",
              "reportColDate",
              "reportColLate",
            ]}
            rows={w.oldFolders.map((f) => [
              f.subject,
              f.fromNameFr,
              date(f.receivedAt),
              <b key="late" className="alert">
                {fr("reportDays", { days: daysSince(f.receivedAt, w.to) })}
              </b>,
            ])}
          />
        </>
      )}
      <Title k="reportUpcoming" />
      <Table
        heads={[
          "reportColDate",
          "reportColVisitor",
          "reportColCategory",
          "reportColSubject",
        ]}
        rows={w.upcoming.map((a) => [
          dateTime(a.start),
          a.visitorName,
          isVisit(a)
            ? a.categoryDetail || (cats.get(a.categoryId)?.nameFr ?? "")
            : fr(kinds[a.kind!][0]),
          a.subject ?? a.notes ?? "",
        ])}
      />
      <footer>
        <span>{fr("reportFooter", { date: dateTime(w.to) })}</span>
        <Ar>{ar("reportFooter", { date: dateTime(w.to) })}</Ar>
      </footer>
    </article>
  );
}
