import type { Instruction, Notice } from '../data/models';
import { isPrincipal } from '../data/roles';
import type { I18n } from '../i18n';
import { useI18n } from '../i18n';
import { useSession } from './session';

/** « Ministre » or « Secrétaire général »: whose office is on screen. */
export function useHead() {
  const { t } = useI18n();
  const { office } = useSession();
  return t(office === 'sg' ? 'headSg' : 'headMinister');
}

/** Its title; one that was only spoken is « Instruction vocale ». */
export const instructionName = (i: Pick<Instruction, 'title'>, { t }: Pick<I18n, 't'>) => i.title || t('voiceInstruction');

export function noticeText(n: Notice, { t, dayTime }: I18n): string {
  const chief = isPrincipal(n.audience);
  const head = t(
    n.audience === 'sgSecretariat' || n.audience === 'secretaryGeneral' ? 'headSg' : 'headMinister',
  );
  const name = n.visitorName;
  const from = n.from ? dayTime(n.from) : '';
  const to = n.to ? dayTime(n.to) : '';
  switch (n.kind) {
    case 'added':
      return t('noticeAgendaAdded', { name, when: from });
    case 'rescheduled':
      return chief
        ? t('noticeAgendaMoved', { name, from, to })
        : t('noticeRescheduled', { head, name, from, to });
    case 'cancelled':
      return chief
        ? t('noticeAgendaCancelled', { name, from })
        : t('noticeCancelled', { head, name, from });
    case 'speechAdded':
      return t('noticeSpeechAdded', { event: name, when: from });
    case 'speechMissing':
      return t('noticeSpeechMissing', { event: name, when: from });
    default:
      return t('noticeDelegated', { head, title: name });
  }
}

/**
 * Records keep the sender's name as it was typed in French: the four offices
 * are said in the reader's language, a person's own name stays as it is.
 */
export function useOfficeName() {
  const { t } = useI18n();
  const known: Record<string, string> = {
    'Monsieur le Ministre': 'ministerAddress',
    Secrétariat: 'roleSecretariat',
    'Secrétariat du SG': 'roleSgSecretariat',
    'Super-administrateur': 'roleSuperAdmin',
  };
  return (name: string) => (known[name] ? t(known[name]) : name);
}
