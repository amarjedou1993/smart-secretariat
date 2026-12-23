import type { Icon } from '../../ui/glyph';
import {
  AddressBookIcon,
  CalendarBlankIcon,
  ClipboardTextIcon,
  ArmchairIcon,
  GearSixIcon,
  HandWavingIcon,
  MegaphoneSimpleIcon,
  SignatureIcon,
  UsersFourIcon,
  UsersIcon,
} from '../../ui/icons';
import type { AuditArea, AuditEntry, Role } from '../../data/models';
import { useOfficeName } from '../../app/words';
import { roleKey } from '../../data/roles';
import { allWords, type I18n, useI18n } from '../../i18n';
import { Tile } from '../../ui/kit';

export const areaIcons: Record<AuditArea, Icon> = {
  agenda: CalendarBlankIcon,
  reception: ArmchairIcon,
  summons: MegaphoneSimpleIcon,
  audiences: HandWavingIcon,
  instructions: ClipboardTextIcon,
  meetings: UsersFourIcon,
  folders: SignatureIcon,
  directory: AddressBookIcon,
  accounts: UsersIcon,
  settings: GearSixIcon,
};

const capital = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);
export const areaKey = (a: AuditArea) => `area${capital(a)}`;

/** « a changé un rôle ». An action this version does not know reads as such. */
export function auditVerb(e: AuditEntry, { t }: I18n) {
  const key = `audit${capital(e.action)}`;
  return key in allWords.fr ? t(key) : e.action;
}

export function auditDetail(e: AuditEntry, { t }: I18n) {
  if (!e.detail || e.action === 'accountCreated') return null;
  return e.action === 'roleChanged' ? t(roleKey[e.detail as Role] ?? e.detail) : e.detail;
}

export function LogRow({ entry: e }: { entry: AuditEntry }) {
  const i18n = useI18n();
  const officeName = useOfficeName();
  const about = [e.target, auditDetail(e, i18n)].filter(Boolean);
  return (
    <li>
      <time dateTime={e.at.toISOString()}>{i18n.hm(e.at)}</time>
      <Tile icon={areaIcons[e.area] ?? GearSixIcon} />
      <p className="what">
        <b>
          <bdi>{officeName(e.actorName)}</bdi>
        </b>{' '}
        {auditVerb(e, i18n)}
        {about.map((x) => (
          <span key={x}>
            {' · '}
            <bdi>{x}</bdi>
          </span>
        ))}
      </p>
    </li>
  );
}
