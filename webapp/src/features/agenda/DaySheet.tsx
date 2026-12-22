import { useSettings, useVisitorCategories } from '../../app/data';
import { useHead } from '../../app/words';
import type { Appointment } from '../../data/models';
import { useI18n } from '../../i18n';

/** The day on one A4 page: only the printer sees it. */
export function DaySheet({ day, items }: { day: Date; items: Appointment[] }) {
  const { t, pick, fullDay, hm, duration } = useI18n();
  const s = useSettings();
  const head = useHead();
  const cats = useVisitorCategories().byId;
  return (
    <section className="sheet" aria-hidden>
      <p className="kicker">{pick(s.ministryFr, s.ministryAr)}</p>
      <h1>
        {t('daySheetTitle')} · {head}
      </h1>
      <p>{fullDay(day)}</p>
      <table>
        <thead>
          <tr>
            <th>{t('daySheetColTime')}</th>
            <th>{t('visitorNameLabel')}</th>
            <th>{t('categoryLabel')}</th>
            <th>{t('subjectLabel')}</th>
            <th>{t('daySheetColSeen')}</th>
          </tr>
        </thead>
        <tbody>
          {items.map((a) => {
            const c = cats.get(a.categoryId);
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
                <td>{c && pick(c.nameFr, c.nameAr)}</td>
                <td>{a.subject}</td>
                <td>☐</td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </section>
  );
}
