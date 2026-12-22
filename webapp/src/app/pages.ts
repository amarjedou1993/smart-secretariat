import {
  AddressBookIcon,
  BuildingsIcon,
  CalendarBlankIcon,
  ClipboardTextIcon,
  CouchIcon,
  DevicesIcon,
  GearSixIcon,
  HandWavingIcon,
  type Icon,
  IdentificationCardIcon,
  MegaphoneSimpleIcon,
  ScrollIcon,
  SignatureIcon,
  SquaresFourIcon,
  TagIcon,
  TrayIcon,
  UserCircleIcon,
  UsersIcon,
  UsersThreeIcon,
} from '@phosphor-icons/react';
import type { AppModule, AppUser, Role } from '../data/models';
import {
  canManageAgenda,
  canManageDirectory,
  canSummon,
  handlesAudiences,
  isPrincipal,
  onlyMySpace,
  seesDirectory,
  seesVisitors,
} from '../data/roles';
import { useModules } from './data';
import { useUser } from './session';

export interface Page {
  path: string;
  label: string;
  /** Under the icon, on phones. */
  short: string;
  icon: Icon;
  /** Heading above it, in a long menu. */
  group?: string;
}

/** The pages this person has, in the menu's order. */
export function pagesOf(user: AppUser, on: (m: AppModule) => boolean): Page[] {
  const r = user.role;
  const chief = isPrincipal(r);
  const admin = r === 'superAdmin';
  const office = handlesAudiences(r);
  const page = (path: string, label: string, icon: Icon, group?: string, short = label): Page => ({
    path,
    label,
    short,
    icon,
    group: group && `navGroup${group}`,
  });
  if (onlyMySpace(r)) return [page('/', 'navMySpace', UserCircleIcon)];
  const all = [
    canManageAgenda(r) && page('/', chief ? 'navNow' : 'navHome', SquaresFourIcon),
    chief && page('/decide', 'navDecide', TrayIcon),
    r === 'secretaryGeneral' && page('/me', 'navMySpace', UserCircleIcon),
    canManageAgenda(r) && page('/agenda', 'navAgenda', CalendarBlankIcon, 'Cabinet'),
    seesVisitors(r) && page('/visitors', 'navVisitors', CouchIcon, 'Cabinet', 'navVisitorsShort'),
    office && on('audiences') && page('/audiences', 'navAudiences', HandWavingIcon, 'Cabinet'),
    canSummon(r) && page('/summons', 'navSummons', MegaphoneSimpleIcon, 'Cabinet'),
    office && on('folders') && page('/folders', 'navFolders', SignatureIcon, 'Follow', 'navFoldersShort'),
    office && on('instructions') && page('/instructions', 'navInstructions', ClipboardTextIcon, 'Follow'),
    office && on('meetings') && page('/meetings', 'navMeetings', UsersThreeIcon, 'Follow'),
    seesDirectory(r) && page('/directory', 'navDirectory', AddressBookIcon, 'Resources'),
    canManageDirectory(r) && page('/manage', 'navManageDirectory', IdentificationCardIcon, 'Resources'),
    office && on('organs') && page('/organs', 'navOrgans', BuildingsIcon, 'Resources'),
    admin && page('/admin/accounts', 'navAccounts', UsersIcon, 'Admin', 'navAccountsShort'),
    admin && page('/admin/devices', 'navDevices', DevicesIcon, 'Admin'),
    admin && page('/admin/audit', 'navAudit', ScrollIcon, 'Admin', 'webLogShort'),
    admin && page('/admin/categories', 'navVisitorCategories', TagIcon, 'Admin'),
    admin && page('/admin/settings', 'navSettings', GearSixIcon, 'Admin'),
  ].filter((p): p is Page => !!p);
  // A short menu needs no headings.
  return all.length > 6 ? all : all.map((p) => ({ ...p, group: undefined }));
}
export const usePages = () => pagesOf(useUser(), useModules());

/** Four tabs at most on a phone, « Menu » making the fifth. */
export function phoneTabs(pages: Page[], role: Role): Page[] {
  const order = isPrincipal(role)
    ? ['/', '/decide', '/agenda', '/visitors']
    : role === 'superAdmin'
      ? ['/', '/admin/accounts', '/admin/devices', '/admin/audit']
      : ['/', '/visitors', '/agenda', '/folders'];
  const tabs = order.map((x) => pages.find((p) => p.path === x)).filter((p) => p !== undefined);
  return tabs.length > 1 ? tabs : pages.slice(0, 4);
}
