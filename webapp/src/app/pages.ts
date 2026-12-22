import {
  AddressBookIcon,
  CalendarBlankIcon,
  ClipboardTextIcon,
  CouchIcon,
  DevicesIcon,
  GearSixIcon,
  HandWavingIcon,
  type Icon,
  SignatureIcon,
  SquaresFourIcon,
  TagIcon,
  TrayIcon,
  UsersIcon,
} from '@phosphor-icons/react';
import type { AppModule, AppUser, Role } from '../data/models';
import {
  canManageAgenda,
  handlesAudiences,
  isPrincipal,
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
  /** Heading above it in the super-admin's longer menu. */
  group?: string;
}


/** The pages this person has, in the menu's order. */
export function pagesOf(user: AppUser, on: (m: AppModule) => boolean): Page[] {
  const r = user.role;
  const chief = isPrincipal(r);
  const admin = r === 'superAdmin';
  const page = (path: string, label: string, icon: Icon, short = label): Page => ({
    path,
    label,
    short,
    icon,
    group: !admin || path === '/' ? undefined : path.startsWith('/admin') ? 'navGroupAdmin' : 'navGroupCabinet',
  });
  return [
    canManageAgenda(r) && page('/', chief ? 'navNow' : 'navHome', SquaresFourIcon),
    chief && page('/decide', 'navDecide', TrayIcon),
    canManageAgenda(r) && page('/agenda', 'navAgenda', CalendarBlankIcon),
    seesVisitors(r) && page('/visitors', 'navVisitors', CouchIcon, 'navVisitorsShort'),
    handlesAudiences(r) && on('audiences') && page('/audiences', 'navAudiences', HandWavingIcon),
    handlesAudiences(r) && on('folders') && page('/folders', 'navFolders', SignatureIcon, 'navFoldersShort'),
    seesDirectory(r) && page('/directory', 'navDirectory', AddressBookIcon),
    admin && page('/admin/accounts', 'navAccounts', UsersIcon, 'navAccountsShort'),
    admin && page('/admin/devices', 'navDevices', DevicesIcon),
    admin && page('/admin/audit', 'navAudit', ClipboardTextIcon, 'webLogShort'),
    admin && page('/admin/categories', 'navVisitorCategories', TagIcon),
    admin && page('/admin/settings', 'navSettings', GearSixIcon),
  ].filter((p): p is Page => !!p);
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
