import { CheckIcon, GavelIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useModules } from '../../app/data';
import { useSession } from '../../app/session';
import type { Meeting } from '../../data/models';
import { useI18n } from '../../i18n';
import { dateValue, fromValues } from '../../lib/time';
import { Button, Dialog, Field, Portrait, SwitchRow, useSubmit } from '../../ui/kit';
import { useColleagues } from '../../ui/PeoplePicker';
import { MomentField } from '../../ui/moment';
import { Select } from '../../ui/select';

/** What was decided, by whom it is done, and whether it is followed up. */
export function DecisionDialog({ meeting: m, onClose }: { meeting: Meeting; onClose: () => void }) {
  const { t, pick } = useI18n();
  const { api } = useSession();
  const now = useNow();
  const people = useColleagues();
  const followed = useModules()('instructions');
  const [text, setText] = useState('');
  const [who, setWho] = useState('');
  const [due, setDue] = useState('');
  const [send, setSend] = useState(followed);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  const save = () => {
    setTried(true);
    if (!text.trim()) return;
    void submit(() =>
      api.addDecision(m, {
        text,
        person: people.find((p) => p.id === who) ?? null,
        dueAt: due ? fromValues(due, '17:00') : null,
        asInstruction: send && followed,
      }),
    );
  };
  return (
    <Dialog
      narrow
      icon={GavelIcon}
      tone="progress"
      title={t('addDecision')}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button icon={CheckIcon} busy={busy} onClick={save}>
            {t('save')}
          </Button>
        </>
      }
    >
      <div className="form">
        <Field
          multiline
          label={t('decisionText')}
          maxLength={500}
          value={text}
          onChange={setText}
          error={tried && !text.trim() ? t('errDecisionText') : undefined}
        />
        <Select
          label={t('decisionOwner')}
          value={who}
          onChange={setWho}
          options={[
            { value: '', label: t('webNobody') },
            ...people.map((p) => ({
              value: p.id,
              label: p.fullName,
              hint: pick(p.titleFr, p.titleAr),
              lead: <Portrait person={p} name={p.fullName} />,
            })),
          ]}
        />
        <MomentField label={t('dueDate')} min={dateValue(now)} optional date={due} onDate={setDue} />
        {who && followed && <SwitchRow label={t('sendAsInstruction')} on={send} onChange={setSend} />}
      </div>
    </Dialog>
  );
}
