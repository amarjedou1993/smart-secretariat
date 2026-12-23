import { useRef, useState } from 'react';
import { useNow } from '../../app/clock';
import { useDirectorates } from '../../app/data';
import { useSession } from '../../app/session';
import { useHead } from '../../app/words';
import type { FolderPriority, SignFolder } from '../../data/models';
import { useI18n } from '../../i18n';
import { pageOf } from '../../lib/image';
import { addDays, dateValue, fromValues } from '../../lib/time';
import { CameraIcon } from '../../ui/icons';
import { Button, Chips, Dialog, Field, FieldGroup, useSubmit } from '../../ui/kit';
import { MomentField } from '../../ui/moment';
import { Select } from '../../ui/select';
import { SheetThumb } from './folder';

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
  const [photo, setPhoto] = useState<string | null>(existing?.photo ?? null);
  const [badPhoto, setBadPhoto] = useState(false);
  const camera = useRef<HTMLInputElement>(null);
  // Thursday, the end of the working week in the ministry.
  const quick = {
    none: '',
    today: dateValue(now),
    tomorrow: dateValue(addDays(now, 1)),
    week: dateValue(addDays(now, (4 - now.getDay() + 7) % 7)),
  };
  type When = keyof typeof quick | 'pick';
  const [when, setWhen] = useState<When>(due ? 'pick' : 'none');
  const takePhoto = async (file?: File) => {
    if (!file) return;
    const page = await pageOf(file);
    setBadPhoto(!page);
    if (page) setPhoto(page);
  };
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
            photo,
          },
          existing,
        ),
      t('saved'),
    );
  };
  return (
    <Dialog
      title={t(existing ? 'folderEditTitle' : 'folderNew')}
      onClose={onClose}
      foot={
        <Button busy={busy} onClick={save}>
          {t('save')}
        </Button>
      }
    >
      <div className="form">
        <div className="page-edit">
          <SheetThumb folder={{ photo } as SignFolder} />
          <div>
            <b>{t('folderPhoto')}</b>
            {badPhoto ? (
              <p className="err" role="alert">
                {t('folderPhotoError')}
              </p>
            ) : (
              <p className="muted">{t('folderPhotoHint', { head })}</p>
            )}
            <div className="chips">
              <Button kind="outline" icon={CameraIcon} onClick={() => camera.current?.click()}>
                {t(photo ? 'folderPhotoChange' : 'folderPhotoAdd')}
              </Button>
              {photo && (
                <Button kind="ghost" onClick={() => setPhoto(null)}>
                  {t('folderPhotoRemove')}
                </Button>
              )}
            </div>
          </div>
          <input
            ref={camera}
            type="file"
            hidden
            accept="image/*"
            capture="environment"
            onChange={(e) => {
              void takePhoto(e.target.files?.[0]);
              e.target.value = '';
            }}
          />
        </div>
        <FieldGroup>
          <Field
            label={t('folderSubject')}
            placeholder={t('folderSubjectHint')}
            maxLength={200}
            value={subject}
            onChange={setSubject}
            error={tried ? errSubject : undefined}
          />
          <Select
            label={t('folderFrom')}
            value={from ?? ''}
            onChange={setFrom}
            error={tried ? errFrom : undefined}
            options={directorates.map((d) => ({
              value: d.id,
              label: pick(d.nameFr, d.nameAr),
            }))}
          />
        </FieldGroup>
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
        <Chips
          label={t('folderDue')}
          value={when}
          onChange={(w) => {
            setWhen(w);
            setDue(w === 'pick' ? due || dateValue(addDays(now, 2)) : quick[w]);
          }}
          options={[
            { value: 'none', label: t('folderDueNone') },
            { value: 'today', label: t('folderDueTodayChip') },
            { value: 'tomorrow', label: t('folderDueTomorrow') },
            { value: 'week', label: t('folderDueWeek') },
            { value: 'pick', label: t('folderDuePick') },
          ]}
        />
        {when === 'pick' && <MomentField label={t('folderDue')} min={dateValue(now)} date={due} onDate={setDue} />}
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
