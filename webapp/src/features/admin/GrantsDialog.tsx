import { CheckIcon, ShieldCheckIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useKey, useModules } from '../../app/data';
import { useLive } from '../../app/live';
import { useSession } from '../../app/session';
import { type Grant, type Permission, type Person, permissions } from '../../data/models';
import { useI18n } from '../../i18n';
import { Button, Dialog, Loaded, SwitchRow, useSubmit } from '../../ui/kit';

const words: Record<Permission, [string, string]> = {
  protocol: ['grantProtocol', 'grantProtocolHint'],
  speeches: ['grantSpeeches', 'grantSpeechesHint'],
};

/** What the super-admin entrusts to one member of staff, office by office. */
export function GrantsDialog({ person: p, onClose }: { person: Person; onClose: () => void }) {
  const { t } = useI18n();
  const { api } = useSession();
  const sg = useModules()('sgOffice');
  const live = useLive(useKey('grants/all'), () => api.allGrants());
  const [edited, setEdited] = useState<Grant[] | null>(null);
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      icon={ShieldCheckIcon}
      tone="progress"
      title={t('grantsTitle')}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button
            icon={CheckIcon}
            busy={busy}
            onClick={() => (edited ? void submit(() => api.saveGrants(p, edited), t('grantsSaved')) : onClose())}
          >
            {t('save')}
          </Button>
        </>
      }
    >
      <div className="form">
        <p className="muted">{t('grantsFor', { name: p.fullName })}</p>
        <Loaded live={live}>
          {(all) => {
            const has = edited ?? all[p.id] ?? [];
            return (['minister', ...(sg ? (['sg'] as const) : [])] as const).map((o) => (
              <fieldset key={o} className="inner grants">
                <legend className="sr">{t(o === 'sg' ? 'headSg' : 'headMinister')}</legend>
                <h3 aria-hidden>{t(o === 'sg' ? 'headSg' : 'headMinister')}</h3>
                {permissions.map((what) => {
                  const g: Grant = `${what}:${o}`;
                  const [label, hint] = words[what];
                  return (
                    <SwitchRow
                      key={g}
                      label={t(label)}
                      hint={t(hint)}
                      on={has.includes(g)}
                      onChange={(on) => setEdited(on ? [...has, g] : has.filter((x) => x !== g))}
                    />
                  );
                })}
              </fieldset>
            ));
          }}
        </Loaded>
      </div>
    </Dialog>
  );
}
