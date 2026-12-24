import { useVisitorCategories } from '../../app/data';
import { useSession } from '../../app/session';
import { isVisit } from '../../data/events';
import type { Appointment } from '../../data/models';
import { useI18n } from '../../i18n';
import { facts } from '../../lib/facts';
import { dateValue, timeValue } from '../../lib/time';
import { categoryTone } from '../../ui/kit';
import { About, ar, Ar, fr, longDate, Page, PrintDialog, Tag } from '../../ui/paper';
import { kinds } from '../events';

const capital = (s: string) => s[0].toUpperCase() + s.slice(1);

/** The day of an office on paper, for its desk, the protocol or the gate. */
export function DaySheetDialog({ day, items, onClose }: { day: Date; items: Appointment[]; onClose: () => void }) {
  const { t } = useI18n();
  const { office } = useSession();
  const cats = useVisitorCategories().byId;
  const head = office === 'sg' ? 'headSg' : 'headMinister';
  const count = { count: items.length };
  return (
    <PrintDialog title={t('daySheetTitle')} file={`${t('daySheetFile')}-${dateValue(day)}`} onClose={onClose}>
      <Page title="daySheetTitle">
        <section>
          <ul>
            <li className="subject">
              <b>{capital(longDate(day, 'fr'))}</b>
              <b>
                <Ar>{longDate(day, 'ar')}</Ar>
              </b>
            </li>
            <About k="navGroupCabinet" f={fr(head)} a={ar(head)} />
            <About k="navAgenda" f={fr('appointmentsCount', count)} a={ar('appointmentsCount', count)} />
          </ul>
        </section>
        {items.length > 0 && (
          <section className="day">
            <ul>
              <li className="heads" aria-hidden>
                <small className="lead">
                  {fr('daySheetColTime')} · <Ar>{ar('daySheetColTime')}</Ar>
                </small>
                <small>
                  {fr('reportColVisitor')} · <Ar>{ar('reportColVisitor')}</Ar>
                </small>
                <small>
                  {fr('daySheetColSeen')} · <Ar>{ar('daySheetColSeen')}</Ar>
                </small>
              </li>
              {items.map((a) => {
                const visit = isVisit(a);
                const c = cats.get(a.categoryId);
                const kind = visit ? '' : kinds[a.kind!][0];
                const [f, r] = visit ? [c?.nameFr ?? '', c?.nameAr ?? ''] : [fr(kind), ar(kind)];
                return (
                  <li key={a.id}>
                    <p className="lead">
                      <b>{timeValue(a.start)}</b>
                      <small>{a.minutes} min</small>
                    </p>
                    <div>
                      <b dir="auto">{a.visitorName}</b>
                      {[visit ? a.subject : a.notes, facts([a.organisation, a.location])].map(
                        (line, i) =>
                          line && (
                            <small key={i} dir="auto">
                              {line}
                            </small>
                          ),
                      )}
                    </div>
                    {a.urgent && <Tag tone="urgent" f={fr('urgentPill')} a={ar('urgentPill')} />}
                    {f && <Tag tone={visit ? categoryTone(c) : 'info'} f={a.categoryDetail || f} a={a.categoryDetail || r} />}
                    {/* Ticked by hand as each visitor is received. */}
                    <span className={visit ? 'tick' : 'tick off'} />
                  </li>
                );
              })}
            </ul>
          </section>
        )}
      </Page>
    </PrintDialog>
  );
}
