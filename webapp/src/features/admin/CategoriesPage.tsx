import { ArrowsLeftRightIcon, PlusIcon, TagIcon } from '../../ui/icons';
import { useState } from 'react';
import { useVisitorCategories } from '../../app/data';
import { useSession } from '../../app/session';
import type { CategoryDraft } from '../../data/api';
import type { AlertStyle, VisitorCategory } from '../../data/models';
import { useI18n } from '../../i18n';
import { useOpened } from '../../lib/media';
import {
  BoxTitle,
  Button,
  CategoryPill,
  Chips,
  Dialog,
  Fact,
  Field,
  FieldGroup,
  Pill,
  SwitchRow,
  Tile,
  categoryIcon,
  categoryTone,
  useAct,
  useSubmit,
} from '../../ui/kit';
import { PageHeader } from '../../ui/tools';

const alerts: Record<AlertStyle, [string, string]> = {
  standard: ['alertStandard', 'alertStandardHelp'],
  priority: ['alertPriority', 'alertPriorityHelp'],
  special: ['alertSpecial', 'alertSpecialHelp'],
};

/** Who goes first in the waiting room, and how the Minister is told. */
export function CategoriesPage() {
  const { t, pick } = useI18n();
  const { list } = useVisitorCategories();
  const [opened, open] = useOpened();
  const current = list.find((c) => c.id === opened);
  return (
    <>
      <PageHeader title={t('visitorCategoriesTitle')} subtitle={t('visitorCategoriesSubtitle')} />
      <div className="toolbar">
        <Button icon={PlusIcon} onClick={() => open('new')}>
          {t('addVisitorCategory')}
        </Button>
      </div>
      <section className="part">
        <div className="box-head">
          <BoxTitle icon={TagIcon} tone="waiting">
            {t('categoriesTab')}
          </BoxTitle>
          <span className="count">{list.length}</span>
        </div>
        <div className="box">
          <ul className="cats">
            {list.map((c) => (
              <li key={c.id}>
                <button type="button" className="inner cat" onClick={() => open(c.id)}>
                  <span className="person-line">
                    <Tile icon={categoryIcon(c)} tone={categoryTone(c)} />
                    <span style={{ flex: 1 }}>
                      <b>{pick(c.nameFr, c.nameAr)}</b>
                      <Priority n={c.priority} />
                    </span>
                    <Pill tone={categoryTone(c)}>{t(alerts[c.alert][0])}</Pill>
                  </span>
                  {c.notifySecretariatOnReschedule && (
                    <span className="facts">
                      <Fact icon={ArrowsLeftRightIcon}>{t('notifyRescheduleShort')}</Fact>
                    </span>
                  )}
                </button>
              </li>
            ))}
          </ul>
        </div>
      </section>
      {(current || opened === 'new') && <Editor key={opened} existing={current} onClose={() => open(null)} />}
    </>
  );
}

function Priority({ n }: { n: number }) {
  const { t } = useI18n();
  return (
    <span className="dots5" role="img" aria-label={t('webPriorityOf', { n })}>
      {[1, 2, 3, 4, 5].map((i) => (
        <i key={i} className={i <= n ? 'on' : ''} />
      ))}
    </span>
  );
}

function Editor({ existing, onClose }: { existing?: VisitorCategory; onClose: () => void }) {
  const { t } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const { busy, submit } = useSubmit(onClose);
  const [tried, setTried] = useState(false);
  const [d, setDraft] = useState<CategoryDraft>({
    nameFr: existing?.nameFr ?? '',
    nameAr: existing?.nameAr ?? '',
    priority: existing?.priority ?? 3,
    needsDetail: existing?.needsDetail ?? false,
    alert: existing?.alert ?? 'standard',
    notifySecretariatOnReschedule: existing?.notifySecretariatOnReschedule ?? false,
  });
  const set = (change: Partial<CategoryDraft>) => setDraft({ ...d, ...change });
  const save = () => {
    setTried(true);
    if (!d.nameFr.trim() || !d.nameAr.trim()) return;
    void submit(() => api.saveVisitorCategory(d, existing?.id), t('saved'));
  };
  return (
    <Dialog
      title={t(existing ? 'editVisitorCategory' : 'addVisitorCategory')}
      onClose={onClose}
      foot={
        <>
          {existing && (
            <Button
              kind="danger"
              onClick={() => {
                onClose();
                void act(
                  () => api.deleteVisitorCategory(existing.id),
                  t('saved'),
                  () => api.saveVisitorCategory(d, existing.id),
                );
              }}
            >
              {t('deleteCategory')}
            </Button>
          )}
          <Button busy={busy} onClick={save}>
            {t('save')}
          </Button>
        </>
      }
    >
      <div className="form">
        <FieldGroup>
          <Field
            label={t('nameFrLabel')}
            value={d.nameFr}
            maxLength={40}
            error={tried && !d.nameFr.trim() ? t('errNameFr') : undefined}
            onChange={(nameFr) => set({ nameFr })}
          />
          <Field
            label={t('nameArLabel')}
            value={d.nameAr}
            maxLength={40}
            error={tried && !d.nameAr.trim() ? t('errNameAr') : undefined}
            onChange={(nameAr) => set({ nameAr })}
          />
        </FieldGroup>
        <div>
          <Chips
            label={t('priorityLabel')}
            value={d.priority}
            options={[1, 2, 3, 4, 5].map((n) => ({ value: n, label: n }))}
            onChange={(priority) => set({ priority })}
          />
          <p className="muted" style={{ marginBlockStart: 8, fontSize: '0.875rem' }}>
            {t('webPriorityHint')}
          </p>
        </div>
        <div>
          <Chips
            label={t('alertLabel')}
            value={d.alert}
            options={(Object.keys(alerts) as AlertStyle[]).map((a) => ({
              value: a,
              label: t(alerts[a][0]),
            }))}
            onChange={(alert) => set({ alert })}
          />
          <p className="muted" style={{ marginBlockStart: 8, fontSize: '0.875rem' }}>
            {t(alerts[d.alert][1])}
          </p>
        </div>
        <SwitchRow
          label={t('webNeedsDetail')}
          hint={t('webNeedsDetailHint')}
          on={!!d.needsDetail}
          onChange={(on) => set({ needsDetail: on })}
        />
        <SwitchRow
          label={t('notifyRescheduleLabel')}
          on={!!d.notifySecretariatOnReschedule}
          onChange={(on) => set({ notifySecretariatOnReschedule: on })}
        />
        {d.nameFr.trim() && (
          <div>
            <CategoryPill category={{ ...d, id: '' } as VisitorCategory} />
          </div>
        )}
      </div>
    </Dialog>
  );
}
