import type { Icon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useI18n } from '../i18n';
import { Button, Dialog, Field, useSubmit } from './kit';

/** An optional word, then the action. */
export function NoteDialog({
  title,
  label,
  hint,
  action,
  icon,
  danger,
  done,
  onSend,
  onClose,
}: {
  title: string;
  label: string;
  hint?: string;
  action: string;
  icon: Icon;
  danger?: boolean;
  done?: string;
  onSend: (note: string) => Promise<void>;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const [note, setNote] = useState('');
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      narrow
      title={title}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button
            kind={danger ? 'danger' : 'primary'}
            icon={icon}
            busy={busy}
            onClick={() => void submit(() => onSend(note), done)}
          >
            {action}
          </Button>
        </>
      }
    >
      <Field multiline maxLength={500} label={label} placeholder={hint} value={note} onChange={setNote} />
    </Dialog>
  );
}
