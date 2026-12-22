import {
  AddressBookIcon,
  BuildingsIcon,
  CalendarBlankIcon,
  CalendarStarIcon,
  ChartBarIcon,
  ClipboardTextIcon,
  CouchIcon,
  DevicesIcon,
  GearSixIcon,
  HandWavingIcon,
  type Icon,
  IdentificationCardIcon,
  MegaphoneSimpleIcon,
  MicrophoneStageIcon,
  PhoneIcon,
  ScrollIcon,
  SignatureIcon,
  SquaresFourIcon,
  SunHorizonIcon,
  TagIcon,
  TelevisionIcon,
  TrayIcon,
  UserCircleIcon,
  UsersIcon,
  UsersThreeIcon,
} from '@phosphor-icons/react';
import type { AppModule, AppUser, Role } from '../data/models';
import {
  canManageAgenda,
  canManageDirectory,
  canReceiveVisitors,
  canSummon,
  handlesAudiences,
  isPrincipal,
  onlyMySpace,
  seesDirectory,
  seesVisitors,
} from '../data/roles';
import { canPlaceCalls } from '../data/lines';
import type { Tone } from '../ui/kit';
import { useModules } from './data';
import { type Rights, useRights } from './entrusted';
import { useUser } from './session';

export interface Page {
  path: string;
  label: string;
  /** Under the icon, on phones. */
  short: string;
  icon: Icon;
  /** Its colour, in the menu and on its boxes. */
  tone: Tone;
  /** Heading above it, in a long menu. */
  group?: string;
}

/** The same colours as the Android app's menu. */
export const toneOf: Record<string, Tone> = {
  '/': 'muted',
  '/decide': 'instructions',
  '/me': 'people',
  '/brief': 'agenda',
  '/agenda': 'agenda',
  '/programme': 'agenda',
  '/protocol': 'agenda',
  '/speeches': 'folders',
  '/folders': 'folders',
  '/visitors': 'waiting',
  '/wall': 'waiting',
  '/audiences': 'people',
  '/meetings': 'people',
  '/directory': 'people',
  '/summons': 'progress',
  '/performance': 'progress',
  '/manage': 'progress',
  '/calls': 'ok',
  '/instructions': 'instructions',
  '/organs': 'waiting',
  '/admin/accounts': 'progress',
  '/admin/devices': 'waiting',
  '/admin/audit': 'instructions',
  '/admin/categories': 'people',
  '/admin/protocol': 'agenda',
};

/**
 * The pages this person has, in the menu's order; [rights]: what they were
 * entrusted with.
 */
export function pagesOf(user: AppUser, on: (m: AppModule) => boolean, rights: Rights): Page[] {
  const r = user.role;
  const chief = isPrincipal(r);
  const admin = r === 'superAdmin';
  const office = handlesAudiences(r);
  const page = (path: string, label: string, icon: Icon, group?: string, short = label): Page => ({
    path,
    label,
    short,
    icon,
    tone: toneOf[path] ?? 'muted',
    group: group && `navGroup${group}`,
  });
  // The television of the hall shows the wall, and nothing else.
  if (r === 'wallScreen') return [page('/wall', 'navWall', TelevisionIcon)];
  const speeches = rights.reads.length > 0 && page('/speeches', 'navSpeeches', MicrophoneStageIcon, 'Cabinet');
  if (onlyMySpace(r)) {
    return [
      page('/', 'navMySpace', UserCircleIcon),
      rights.adds.length > 0 && page('/programme', 'navAgenda', CalendarBlankIcon),
      speeches,
    ]
      .filter((p): p is Page => !!p)
      .map((p) => ({ ...p, group: undefined }));
  }
  const all = [
    canManageAgenda(r) && page('/', chief ? 'navNow' : 'navHome', SquaresFourIcon),
    chief && page('/decide', 'navDecide', TrayIcon),
    r === 'secretaryGeneral' && page('/me', 'navMySpace', UserCircleIcon),
    office && on('brief') && page('/brief', 'navBrief', SunHorizonIcon, 'Cabinet'),
    canManageAgenda(r) && page('/agenda', 'navAgenda', CalendarBlankIcon, 'Cabinet'),
    speeches,
    seesVisitors(r) && page('/visitors', 'navVisitors', CouchIcon, 'Cabinet', 'navVisitorsShort'),
    office && on('audiences') && page('/audiences', 'navAudiences', HandWavingIcon, 'Cabinet'),
    canSummon(r) && page('/summons', 'navSummons', MegaphoneSimpleIcon, 'Cabinet'),
    canPlaceCalls(user) && on('calls') && page('/calls', 'navCalls', PhoneIcon, 'Cabinet'),
    office && on('folders') && page('/folders', 'navFolders', SignatureIcon, 'Follow', 'navFoldersShort'),
    office && on('performance') && page('/performance', 'navPerformance', ChartBarIcon, 'Follow'),
    office && on('instructions') && page('/instructions', 'navInstructions', ClipboardTextIcon, 'Follow'),
    office && on('meetings') && page('/meetings', 'navMeetings', UsersThreeIcon, 'Follow'),
    seesDirectory(r) && page('/directory', 'navDirectory', AddressBookIcon, 'Resources'),
    canManageDirectory(r) && page('/manage', 'navManageDirectory', IdentificationCardIcon, 'Resources'),
    office && on('organs') && page('/organs', 'navOrgans', BuildingsIcon, 'Resources'),
    office && !admin && on('protocol') && page('/protocol', 'protocolCalendar', CalendarStarIcon, 'Resources'),
    canReceiveVisitors(r) && on('wall') && page('/wall', 'navWall', TelevisionIcon, 'Resources'),
    admin && page('/admin/accounts', 'navAccounts', UsersIcon, 'Admin', 'navAccountsShort'),
    admin && page('/admin/devices', 'navDevices', DevicesIcon, 'Admin'),
    admin && page('/admin/audit', 'navAudit', ScrollIcon, 'Admin', 'webLogShort'),
    admin && page('/admin/categories', 'navVisitorCategories', TagIcon, 'Admin'),
    admin && on('protocol') && page('/admin/protocol', 'protocolCalendar', CalendarStarIcon, 'Admin'),
    admin && page('/admin/settings', 'navSettings', GearSixIcon, 'Admin'),
  ].filter((p): p is Page => !!p);
  // A short menu needs no headings.
  return all.length > 6 ? all : all.map((p) => ({ ...p, group: undefined }));
}
export const usePages = () => pagesOf(useUser(), useModules(), useRights());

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
