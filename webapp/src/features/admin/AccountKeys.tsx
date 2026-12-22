import { CopyIcon, KeyIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useSession } from '../../app/session';
import { isWeakPin } from '../../data/clientAdmin';
import type { Account } from '../../data/models';
import { useI18n } from '../../i18n';
import { Button, Dialog, Field, useAct, useSubmit } from '../../ui/kit';

/** A tablet's code, large enough to be read aloud. */
export function CodeDialog({ account: a, onClose }: { account: Account; onClose: () => void }) {
  const { t } = useI18n();
  const act = useAct();
  const code = a.enrolmentCode;
  return (
    <Dialog
      narrow
      title={a.displayName}
      onClose={onClose}
      foot={
        <>
          {code && (
            <Button
              kind="ghost"
              icon={CopyIcon}
              onClick={() => void act(() => navigator.clipboard.writeText(code), t('webCopied'))}
            >
              {t('webCopyCode')}
            </Button>
          )}
          <Button onClick={onClose}>{t('close')}</Button>
        </>
      }
    >
      <div role="status">
        {code ? (
          <>
            <p className="inner big-code" dir="ltr">
              {code}
            </p>
            <p className="muted" style={{ textAlign: 'center', marginBlockStart: 14 }}>
              {t('enrolmentHelp')}
            </p>
          </>
        ) : (
          <p dir="ltr">{a.email}</p>
        )}
      </div>
    </Dialog>
  );
}

/** Forgotten password or PIN: a new one, given to the person, who then changes it. */
export function ResetSecret({ account: a, onClose }: { account: Account; onClose: () => void }) {
  const { t } = useI18n();
  const { api } = useSession();
  const { busy, submit } = useSubmit(onClose);
  const [secret, setSecret] = useState('');
  const [tried, setTried] = useState(false);
  const tablet = a.kind === 'device';
  const error = tablet
    ? !/^\d{4}$/.test(secret)
      ? t('pinFormat')
      : isWeakPin(secret)
        ? t('webWeakPin')
        : undefined
    : secret.length < api.minPassword
      ? t('webPasswordMin', { n: api.minPassword })
      : undefined;
  return (
    <Dialog
      narrow
      icon={KeyIcon}
      tone="progress"
      title={t(tablet ? 'newPin' : 'newPassword')}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button busy={busy} type="submit" form="reset-secret">
            {t('save')}
          </Button>
        </>
      }
    >
      <form
        id="reset-secret"
        className="form"
        noValidate
        onSubmit={(e) => {
          e.preventDefault();
          setTried(true);
          if (!error) void submit(() => api.resetSecret!(a, secret), t('secretReset'));
        }}
      >
        <p className="muted">{t('webResetBody', { name: a.displayName })}</p>
        <Field
          label={t(tablet ? 'newPin' : 'newPassword')}
          type="password"
          inputMode={tablet ? 'numeric' : undefined}
          autoComplete="new-password"
          maxLength={tablet ? 4 : 200}
          value={secret}
          error={tried ? error : undefined}
          onChange={(v) => setSecret(tablet ? v.replace(/\D/g, '') : v)}
        />
      </form>
    </Dialog>
  );
}
