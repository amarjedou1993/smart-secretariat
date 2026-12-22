import { CheckIcon, SignatureIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useDirectorates } from '../../app/data';
import { useSession } from '../../app/session';
import { useHead } from '../../app/words';
import type { FolderPriority, SignFolder } from '../../data/models';
import { useI18n } from '../../i18n';
import { dateValue, fromValues } from '../../lib/time';
import { Button, Chips, Dialog, Field, useSubmit } from '../../ui/kit';
import { MomentField } from '../../ui/moment';

/** Office hours end at 17:00: a folder « for that day » is late after it. */
const endOfDay = '17:00';

export function FolderEditor({ existing, onClose }: { existing?: SignFolder; onClose: () => void }) {
  const { t, pick } = useI18n();
  const { api, office } = useSession();
  const now = useNow();
  const head = useHead();
  const directorates = useDirectorates().data ?? [];
  const [subject, setSubject] = useState(existing?.subject ?? '');
  const [from, setFrom] = useState<string | null>(existing?.fromDirectorateId ?? null);
  const [priority, setPriority] = useState<FolderPriority>(existing?.priority ?? 'normal');
  const [due, setDue] = useState(existing?.dueAt ? dateValue(existing.dueAt) : '');
  const [note, setNote] = useState(existing?.note ?? '');
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  const sender = directorates.find((d) => d.id === from);
  const errSubject = subject.trim() ? undefined : t('errFolderSubject');
  const errFrom = sender ? undefined : t('errFolderFrom');

  const save = () => {
    setTried(true);
    if (errSubject || !sender) return;
    const sameDue = existing?.dueAt && dateValue(existing.dueAt) === due;
    void submit(
      () =>
        api.logFolder(
          office,
          {
            subject,
            from: sender,
            priority,
            dueAt: sameDue ? existing.dueAt! : due ? fromValues(due, endOfDay) : null,
            note,
          },
          existing,
        ),
      t('saved'),
    );
  };
  return (
    <Dialog
      icon={SignatureIcon}
      tone="folders"
      title={t(existing ? 'folderEditTitle' : 'folderNew')}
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
          label={t('folderSubject')}
          placeholder={t('folderSubjectHint')}
          maxLength={200}
          value={subject}
          onChange={setSubject}
          error={tried ? errSubject : undefined}
        />
        <Chips
          label={t('folderFrom')}
          value={from}
          onChange={setFrom}
          error={tried ? errFrom : undefined}
          options={directorates.map((d) => ({ value: d.id, label: pick(d.nameFr, d.nameAr) }))}
        />
        <Chips
          label={t('folderPriority')}
          value={priority}
          onChange={setPriority}
          options={[
            { value: 'normal', label: t('folderPriorityNormal') },
            { value: 'urgent', label: t('folderPriorityUrgent') },
            { value: 'veryUrgent', label: t('folderPriorityVeryUrgent') },
          ]}
        />
        <MomentField label={t('folderDue')} min={dateValue(now)} optional date={due} onDate={setDue} />
        <Field
          multiline
          label={t('folderNote', { head })}
          placeholder={t('folderNoteHint')}
          maxLength={500}
          value={note}
          onChange={setNote}
        />
      </div>
    </Dialog>
  );
}
