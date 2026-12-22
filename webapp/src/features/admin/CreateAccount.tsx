import { CopyIcon, DesktopIcon, DeviceTabletIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { usePeople } from '../../app/data';
import { useSession } from '../../app/session';
import type { AccountDraft } from '../../data/api';
import { isWeakPin } from '../../data/clientAdmin';
import type { Account, AccountKind, Role } from '../../data/models';
import { useI18n } from '../../i18n';
import { Button, Dialog, Field, Segmented, Select, useAct } from '../../ui/kit';
import { useRoleOptions } from './AccountsPage';

/** What the server may refuse, said plainly. */
const refusals: Record<string, string> = {
  'email-in-use': 'emailInUse',
  'weak-password': 'weakPassword',
  'weak-pin': 'webWeakPin',
  'invalid-email': 'invalidEmail',
  network: 'networkError',
};

type Errors = Partial<Record<'person' | 'name' | 'email' | 'password' | 'pin' | 'all', string>>;

/** A tablet with its PIN, or a web account with an e-mail. */
export function CreateAccount({ onClose }: { onClose: () => void }) {
  const { t, pick } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const roles = useRoleOptions();
  const people = usePeople().data ?? [];
  const [kind, setKind] = useState<AccountKind>('device');
  const [role, setRole] = useState<Role>('minister');
  const [personId, setPersonId] = useState('');
  const [text, setText] = useState({ name: '', email: '', password: '', pin: '' });
  const [errors, setErrors] = useState<Errors>({});
  const [busy, setBusy] = useState(false);
  const [made, setMade] = useState<Account | null>(null);
  const tablet = kind === 'device';
  // The hall's screen is nobody from the directory.
  const nobody = role === 'wallScreen';
  const person = nobody ? null : (people.find((p) => p.id === personId) ?? null);

  const type = (field: keyof typeof text) => (v: string) => {
    setText({ ...text, [field]: v });
    setErrors({ ...errors, [field]: undefined, all: undefined });
  };

  async function save() {
    if (busy) return;
    const name = nobody && !text.name.trim() ? t('roleWallScreen') : text.name.trim();
    const wrong: Errors = tablet
      ? {
          person: !person && !nobody ? 'errDevicePerson' : undefined,
          pin: !/^\d{4}$/.test(text.pin) ? 'pinFormat' : isWeakPin(text.pin) ? 'webWeakPin' : undefined,
        }
      : {
          name: name ? undefined : 'errDisplayName',
          email: !text.email.trim()
            ? 'errEmailEmpty'
            : /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(text.email.trim())
              ? undefined
              : 'invalidEmail',
          password: !text.password ? 'errPasswordEmpty' : text.password.length < 8 ? 'weakPassword' : undefined,
        };
    setErrors(wrong);
    if (Object.values(wrong).some(Boolean)) return;
    setBusy(true);
    try {
      const draft: AccountDraft = { kind, role, person, ...text, name };
      setMade(await api.createAccount(draft));
    } catch (e) {
      const code = (e as { code?: string }).code ?? '';
      const word = refusals[code] ?? 'accountFailed';
      setErrors(code.startsWith('email') || code === 'invalid-email' ? { email: word } : { all: word });
    } finally {
      setBusy(false);
    }
  }

  if (made) {
    const code = made.enrolmentCode;
    return (
      <Dialog
        narrow
        title={made.displayName}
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
            <p dir="ltr">{made.email}</p>
          )}
        </div>
      </Dialog>
    );
  }

  const err = (k: keyof Errors) => (errors[k] ? t(errors[k]) : undefined);
  return (
    <Dialog
      title={t('addAccount')}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button busy={busy} type="submit" form="new-account">
            {t('save')}
          </Button>
        </>
      }
    >
      <form
        id="new-account"
        className="form"
        noValidate
        onSubmit={(e) => {
          e.preventDefault();
          void save();
        }}
      >
        <Segmented
          wide
          label={t('colType')}
          value={kind}
          options={[
            { value: 'device', label: t('accountKindDevice'), icon: DeviceTabletIcon },
            { value: 'dashboard', label: t('accountKindDashboard'), icon: DesktopIcon },
          ]}
          onChange={(k) => {
            setKind(k);
            setRole(person?.role ?? (k === 'device' ? 'minister' : 'secretariat'));
            setErrors({});
          }}
        />
        {!nobody && (
          <Select
            label={t('personLabel')}
            value={personId}
            error={err('person')}
            options={[
              { value: '', label: t(tablet ? 'webChoose' : 'noneOption') },
              ...people.map((p) => ({ value: p.id, label: `${p.fullName} · ${pick(p.titleFr, p.titleAr)}` })),
            ]}
            onChange={(id) => {
              const p = people.find((x) => x.id === id);
              setPersonId(id);
              setErrors({ ...errors, person: undefined });
              if (p) {
                setRole(p.role);
                setText({ ...text, name: p.fullName });
              }
            }}
          />
        )}
        <Select label={t('roleLabel')} value={role} options={roles} onChange={setRole} />
        {tablet ? (
          <Field
            label={t('pinLabel')}
            value={text.pin}
            error={err('pin')}
            type="password"
            inputMode="numeric"
            autoComplete="new-password"
            maxLength={4}
            onChange={(v) => type('pin')(v.replace(/\D/g, ''))}
          />
        ) : (
          <>
            <Field label={t('displayNameLabel')} value={text.name} error={err('name')} maxLength={80} autoComplete="off" onChange={type('name')} />
            <Field label={t('emailLabel')} value={text.email} error={err('email')} type="email" maxLength={120} autoComplete="off" onChange={type('email')} />
            <Field
              label={t('temporaryPasswordLabel')}
              value={text.password}
              error={err('password')}
              type="password"
              maxLength={128}
              autoComplete="new-password"
              onChange={type('password')}
            />
          </>
        )}
        {errors.all && (
          <p className="err" role="alert">
            {t(errors.all)}
          </p>
        )}
      </form>
    </Dialog>
  );
}
