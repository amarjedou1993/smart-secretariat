import { useState } from 'react';
import { useModules, useTodayAppointments, useVisitorCategories } from '../app/data';
import { useSession } from '../app/session';
import { isVisit } from '../data/events';
import type { Visit } from '../data/models';
import { useI18n } from '../i18n';
import { Button, Chips, Dialog, Field, FieldGroup, categoryIcon, useSubmit } from '../ui/kit';
import { OfficeSwitch } from '../ui/tools';
import { CategoryDetail, UrgencyChoice } from './events';
import { type DelegateRow, delegatesOf, VipFields } from './vip';

/** A visitor at the desk: from today's appointments in one tap, or typed. */
export function VisitDialog({ day, onClose }: { day: Visit[]; onClose: () => void }) {
  const { t, pick, hm } = useI18n();
  const { api, office } = useSession();
  const { list } = useVisitorCategories();
  const here = new Set(day.map((v) => v.appointmentId));
  const expected = (useTodayAppointments().data ?? []).filter((a) => a.status === 'scheduled' && isVisit(a) && !here.has(a.id));
  const [appointmentId, setAppointment] = useState<string | null>(null);
  const [name, setName] = useState('');
  const [organisation, setOrganisation] = useState('');
  const [purpose, setPurpose] = useState('');
  const [categoryId, setCategory] = useState<string | null>(null);
  const [detail, setDetail] = useState('');
  const [urgent, setUrgent] = useState(false);
  const [photo, setPhoto] = useState<string | null>(null);
  const [delegation, setDelegation] = useState<DelegateRow[]>([]);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  const category = list.find((c) => c.id === categoryId);
  const needsDetail = !!category?.needsDetail;
  const vip = useModules()('protocol') && category?.alert === 'special';
  const linked = expected.some((a) => a.id === appointmentId);

  const save = () => {
    setTried(true);
    if (!name.trim() || !categoryId) return;
    void submit(
      () =>
        api.registerVisit(office, {
          visitorName: name,
          categoryId,
          organisation,
          purpose,
          urgent,
          photo: vip ? photo : null,
          delegation: vip ? delegatesOf(delegation) : [],
          categoryDetail: needsDetail ? detail : '',
          appointmentId: linked ? appointmentId! : undefined,
        }),
      // The number to tell the visitor: next in today's order of arrival.
      t('visitorRegisteredTicket', { n: day.length + 1 }),
    );
  };

  return (
    <Dialog
      title={t('registerVisitor')}
      onClose={onClose}
      foot={
        <Button busy={busy} onClick={save}>
          {t('save')}
        </Button>
      }
    >
      <div className="form">
        <OfficeSwitch />
        {expected.length > 0 && (
          <Chips
            label={t('linkAppointment')}
            value={linked ? appointmentId : ''}
            onChange={(id) => {
              const a = expected.find((x) => x.id === id);
              setAppointment(a?.id ?? null);
              setName(a?.visitorName ?? '');
              setOrganisation(a?.organisation ?? '');
              setPurpose(a?.subject ?? '');
              setCategory(a?.categoryId ?? null);
              setDetail(a?.categoryDetail ?? '');
              setUrgent(!!a?.urgent);
            }}
            options={[
              { value: '', label: t('withoutAppointment') },
              ...expected.map((a) => ({
                value: a.id,
                label: `${hm(a.start)} · ${a.visitorName}`,
              })),
            ]}
          />
        )}
        <Field
          label={t('visitorNameLabel')}
          maxLength={120}
          autoComplete="off"
          value={name}
          onChange={setName}
          error={tried && !name.trim() ? t('errVisitorName') : undefined}
        />
        <Chips
          label={t('visitorCategoryLabel')}
          value={categoryId}
          onChange={setCategory}
          error={tried && !categoryId ? t('chooseCategory') : undefined}
          options={list.map((c) => ({
            value: c.id,
            label: pick(c.nameFr, c.nameAr),
            icon: categoryIcon(c),
          }))}
        />
        {needsDetail && <CategoryDetail value={detail} onChange={setDetail} />}
        <UrgencyChoice urgent={urgent} onChange={setUrgent} />
        {vip && <VipFields photo={photo} onPhoto={setPhoto} rows={delegation} onRows={setDelegation} />}
        <FieldGroup>
          <Field
            label={t('organisationLabel')}
            maxLength={120}
            autoComplete="off"
            value={organisation}
            onChange={setOrganisation}
          />
          <Field label={t('purposeLabel')} maxLength={200} autoComplete="off" value={purpose} onChange={setPurpose} />
        </FieldGroup>
      </div>
    </Dialog>
  );
}
