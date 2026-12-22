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
  required,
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
  /** What to say when it is left empty; without it the word is optional. */
  required?: string;
  onSend: (note: string) => Promise<void>;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const [note, setNote] = useState('');
  const [tried, setTried] = useState(false);
  const missing = required && !note.trim() ? required : undefined;
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      narrow
      icon={icon}
      tone={danger ? 'agenda' : 'progress'}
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
            onClick={() => {
              setTried(true);
              if (!missing) void submit(() => onSend(note), done);
            }}
          >
            {action}
          </Button>
        </>
      }
    >
      <Field multiline maxLength={500} label={label} placeholder={hint} value={note} onChange={setNote} error={tried ? missing : undefined} />
    </Dialog>
  );
}
