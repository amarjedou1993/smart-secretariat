import { useSettings, useVisitorCategories } from "../../app/data";
import { useHead } from "../../app/words";
import { isVisit } from "../../data/events";
import type { Appointment } from "../../data/models";
import { useI18n } from "../../i18n";
import { lookOf } from "../events";

/** The day on one A4 page: only the printer sees it. */
export function DaySheet({ day, items }: { day: Date; items: Appointment[] }) {
  const i18n = useI18n();
  const { t, pick, fullDay, hm, duration } = i18n;
  const s = useSettings();
  const head = useHead();
  const cats = useVisitorCategories().byId;
  return (
    <section className="sheet" aria-hidden>
      <p className="kicker">{pick(s.ministryFr, s.ministryAr)}</p>
      <h1>
        {t("daySheetTitle")} · {head}
      </h1>
      <p>{fullDay(day)}</p>
      <table>
        <thead>
          <tr>
            <th>{t("daySheetColTime")}</th>
            <th>{t("visitorNameLabel")}</th>
            <th>{t("categoryLabel")}</th>
            <th>{t("subjectLabel")}</th>
            <th>{t("daySheetColSeen")}</th>
          </tr>
        </thead>
        <tbody>
          {items.map((a) => {
            const look = lookOf(a, cats.get(a.categoryId), i18n);
            return (
              <tr key={a.id}>
                <td>
                  <b>{hm(a.start)}</b>
                  <br />
                  {duration(a.minutes)}
                </td>
                <td>
                  <b>{a.visitorName}</b>
                  <br />
                  {a.organisation}
                </td>
                <td>
                  {look.name}
                  {a.urgent && <b> · {t("urgentPill")}</b>}
                </td>
                <td>
                  {isVisit(a)
                    ? a.subject
                    : [a.location, a.notes].filter(Boolean).join(" · ")}
                </td>
                <td>☐</td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </section>
  );
}
