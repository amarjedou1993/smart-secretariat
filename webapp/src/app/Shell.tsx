import {
  DotsNineIcon,
  ListIcon,
  LockKeyIcon,
  MagnifyingGlassIcon,
  SidebarSimpleIcon,
  SignOutIcon,
  SquaresFourIcon,
} from '../ui/icons';
import { type CSSProperties, Fragment, useEffect, useRef, useState } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router';
import { roleKey } from '../data/roles';
import { useI18n } from '../i18n';
import { readPref, writePref } from '../lib/prefs';
import { Dialog, Segmented, Square } from '../ui/kit';
import { LanguageSwitch, LookSwitch, OfficeSwitch } from '../ui/tools';
import { type NavCount, useNavCounts } from './counts';
import { useSettings } from './data';
import { Finder } from './Finder';
import { CallLayer } from '../features/calls';
import { Alerts } from '../features/alerts';
import { ChangePassword, FirstPassword } from '../features/ChangePassword';
import { SpokenButton } from '../features/spoken/SpokenButton';
import { SummonAlert } from '../features/summons';
import { type Page, phoneTabs, usePages } from './pages';
import { useNavPages, useSimpleMode } from './simple';
import { useSession, useUser } from './session';

function Count({ count }: { count?: NavCount }) {
  const { t } = useI18n();
  if (!count?.count) return null;
  return (
    <span className={`count ${count.urgent ? 'hot' : ''}`}>
      <span aria-hidden>{count.count}</span>
      <span className="sr">{t('navCountHint', { count: count.count })}</span>
    </span>
  );
}

function NavItem({ page, count, iconOnly, onGo }: { page: Page; count?: NavCount; iconOnly?: boolean; onGo?: () => void }) {
  const { t } = useI18n();
  return (
    <li>
      <NavLink to={page.path} end title={iconOnly ? t(page.label) : undefined} onClick={onGo}>
        <Square icon={page.icon} tone={page.tone} />
        <span className={iconOnly ? 'sr' : ''}>{t(page.label)}</span>
        <Count count={count} />
      </NavLink>
    </li>
  );
}

/** The menu; a long one is cut in named groups. */
function Pages({ iconOnly, onGo, tabs }: { iconOnly?: boolean; onGo?: () => void; tabs?: Page[] }) {
  const { t } = useI18n();
  const pages = useNavPages().filter((p) => !tabs?.some((tab) => tab.path === p.path));
  const counts = useNavCounts();
  const groups = [...new Set(pages.map((p) => p.group))];
  // In the phone's menu each group is a box of its own, under its title; the
  // pages of the tab bar are not said twice.
  const boxed = !!tabs;
  const Part = boxed ? 'section' : Fragment;
  const title = (g?: string) => g ?? (boxed && groups.length > 1 ? 'navGroupToday' : undefined);
  return groups.map((g) => (
    <Part key={g ?? ''}>
      {title(g) &&
        (iconOnly ? (
          <hr />
        ) : (
          <h2 className={boxed ? 'group-title' : 'kicker'} id={`nav-${g}`}>
            {t(title(g)!)}
          </h2>
        ))}
      <ul aria-labelledby={title(g) && !iconOnly ? `nav-${g}` : undefined}>
        {pages
          .filter((p) => p.group === g)
          .map((p) => (
            <NavItem key={p.path} page={p} count={counts[p.path]} iconOnly={iconOnly} onGo={onGo} />
          ))}
      </ul>
    </Part>
  ));
}

/** The same choice, laid out in the phone's menu. */
function ModeSwitch() {
  const { t } = useI18n();
  const { may, simple, toggle } = useSimpleMode();
  if (!may) return null;
  return (
    <Segmented
      wide
      label={`${t('navSimpleMode')} · ${t('navShowAll')}`}
      value={simple ? 'simple' : 'all'}
      onChange={(v) => (v === 'simple') !== simple && toggle()}
      options={[
        { value: 'simple', label: t('navSimpleMode') },
        { value: 'all', label: t('navShowAll') },
      ]}
    />
  );
}

/** « Tout afficher » or « Mode simple », under the menu of a principal. */
function ModeRow({ iconOnly }: { iconOnly?: boolean }) {
  const { t } = useI18n();
  const { may, simple, toggle } = useSimpleMode();
  if (!may) return null;
  const I = simple ? DotsNineIcon : SquaresFourIcon;
  const word = t(simple ? 'navShowAll' : 'navSimpleMode');
  return (
    <button type="button" className="mode-row" title={iconOnly ? word : undefined} onClick={toggle}>
      <I size={18} aria-hidden />
      <span className={iconOnly ? 'sr' : ''}>
        <b>{word}</b>
        <small>{t(simple ? 'navShowAllHint' : 'navSimpleHint')}</small>
      </span>
    </button>
  );
}

export function useSignOut() {
  const { auth } = useSession();
  return () => void auth.signOut();
}

function Me({ folded }: { folded?: boolean }) {
  const { t } = useI18n();
  const user = useUser();
  const signOut = useSignOut();
  const { auth } = useSession();
  const [changing, setChanging] = useState(false);
  return (
    <div className="me">
      <span className="avatar" aria-hidden>
        {user.initials}
      </span>
      {!folded && (
        <div>
          <b className="clip" dir="auto">
            {user.displayName}
          </b>
          <small className="clip">{user.role === 'superAdmin' && user.email ? user.email : t(roleKey[user.role])}</small>
        </div>
      )}
      {auth.changeSecret && !folded && (
        <button
          type="button"
          className="dots"
          aria-label={t('webChangePassword')}
          title={t('webChangePassword')}
          onClick={() => setChanging(true)}
        >
          <LockKeyIcon size={20} aria-hidden />
        </button>
      )}
      <button type="button" className="dots" aria-label={t('signOut')} title={t('signOut')} onClick={signOut}>
        <SignOutIcon size={20} className="flip" aria-hidden />
      </button>
      {changing && <ChangePassword onClose={() => setChanging(false)} />}
    </div>
  );
}

function Sidebar({ onFind }: { onFind: () => void }) {
  const { t, pick } = useI18n();
  const s = useSettings();
  const [folded, setFolded] = useState(() => readPref('folded') === '1');
  useEffect(() => {
    document.querySelector('.frame')?.classList.toggle('folded', folded);
  }, [folded]);
  const { pathname } = useLocation();
  useEffect(() => {
    // A long menu scrolls: the page on screen stays in sight.
    document.querySelector('.side .nav [aria-current=page]')?.scrollIntoView?.({ block: 'nearest' });
  }, [pathname]);
  const alone = usePages().length < 2;
  const label = t(folded ? 'sidebarExpand' : 'sidebarCollapse');
  return (
    <header className="side">
      <div className="brand">
        <span className="mono" aria-hidden>
          S
        </span>
        {!folded && (
          <div>
            <b className="clip" dir="auto">
              Smart Secretariat
            </b>
            <small className="clip">{pick(s.ministryFr, s.ministryAr)}</small>
          </div>
        )}
        <button
          type="button"
          className="fold"
          aria-label={label}
          title={label}
          aria-expanded={!folded}
          onClick={() => {
            writePref('folded', folded ? '0' : '1');
            setFolded(!folded);
          }}
        >
          <SidebarSimpleIcon size={19} className="flip" aria-hidden />
        </button>
      </div>
      {!alone && (
        <button type="button" className="find" aria-label={t('searchButton')} onClick={onFind}>
          <MagnifyingGlassIcon size={18} aria-hidden />
          {!folded && (
            <>
              {t('searchButton')}
              <kbd>Ctrl K</kbd>
            </>
          )}
        </button>
      )}
      {!folded && <OfficeSwitch />}
      <nav className="nav" aria-label={t('webMainNav')} style={folded ? undefined : { marginBlockStart: 4 }}>
        <Pages iconOnly={folded} />
      </nav>
      <ModeRow iconOnly={folded} />
      <div className="side-foot">
        {!folded && <LanguageSwitch wide />}
        <Me folded={folded} />
      </div>
    </header>
  );
}

function PhoneTabs({ onFind }: { onFind: () => void }) {
  const { t } = useI18n();
  const user = useUser();
  const pages = usePages();
  const counts = useNavCounts();
  const { pathname } = useLocation();
  const [menu, setMenu] = useState(false);
  const { simple } = useSimpleMode();
  const tabs = phoneTabs(pages, user.role, simple);
  const more = pages.some((p) => counts[p.path]?.count && !tabs.includes(p));
  // One page needs no bar: the way out is in its header.
  if (pages.length < 2) return null;
  const at = tabs.findIndex((p) => p.path === pathname);
  const away = at < 0;
  return (
    <>
      <nav
        className="tabs"
        aria-label={t('webMainNav')}
        style={{ '--n': tabs.length + 1, '--at': away ? tabs.length : at } as CSSProperties}
      >
        <i className="glider" aria-hidden />
        {tabs.map((p) => (
          <NavLink key={p.path} to={p.path} end>
            {({ isActive }) => (
              <>
                <span className="ico">
                  <p.icon size={24} weight={isActive ? 'fill' : undefined} aria-hidden />
                  {!!counts[p.path]?.count && (
                    <span className="dot-badge" aria-hidden>
                      {counts[p.path].count}
                    </span>
                  )}
                </span>
                {t(p.short)}
              </>
            )}
          </NavLink>
        ))}
        <button type="button" aria-haspopup="dialog" aria-current={away ? 'page' : undefined} onClick={() => setMenu(true)}>
          <span className="ico">
            <ListIcon size={24} weight={away ? 'fill' : undefined} aria-hidden />
            {more && <i className="more-dot" />}
          </span>
          {t('menu')}
        </button>
      </nav>
      {menu && (
        <Dialog title={t('menu')} onClose={() => setMenu(false)}>
          <Me />
          <button
            type="button"
            className="find"
            onClick={() => {
              setMenu(false);
              onFind();
            }}
          >
            <MagnifyingGlassIcon size={18} aria-hidden />
            {t('searchButton')}
          </button>
          <OfficeSwitch />
          <ModeSwitch />
          <nav className="nav menu-tiles" aria-label={t('webMenuAll')}>
            <Pages tabs={tabs} onGo={() => setMenu(false)} />
          </nav>
          <LookSwitch />
          <LanguageSwitch wide />
        </Dialog>
      )}
    </>
  );
}

export function Shell() {
  const { t } = useI18n();
  const { pathname } = useLocation();
  const main = useRef<HTMLElement>(null);
  const first = useRef(true);
  const [finding, setFinding] = useState(false);
  useEffect(() => {
    // A new page starts at its top, and keyboards and readers start in it.
    window.scrollTo(0, 0);
    if (first.current) {
      first.current = false;
      return;
    }
    main.current?.focus({ preventScroll: true });
  }, [pathname]);
  useEffect(() => {
    const key = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        if (!document.querySelector('dialog[open]')) setFinding(true);
      }
    };
    addEventListener('keydown', key);
    return () => removeEventListener('keydown', key);
  }, []);
  useEffect(() => {
    // In a row that slides, the chosen chip moves to the middle.
    const centre = (e: MouseEvent) => {
      const chip = (e.target as Element).closest?.('.chip');
      const row = chip?.parentElement;
      if (!chip || !row || row.scrollWidth <= row.clientWidth + 1) return;
      const a = chip.getBoundingClientRect();
      const b = row.getBoundingClientRect();
      const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
      row.scrollBy({ left: a.left + a.width / 2 - (b.left + b.width / 2), behavior: still ? 'auto' : 'smooth' });
    };
    document.addEventListener('click', centre);
    return () => document.removeEventListener('click', centre);
  }, []);
  return (
    <div className="frame">
      <a
        className="skip"
        href="#main"
        onClick={(e) => {
          e.preventDefault();
          main.current?.focus();
        }}
      >
        {t('webSkip')}
      </a>
      <Sidebar onFind={() => setFinding(true)} />
      <main className="main" id="main" ref={main} tabIndex={-1}>
        <Outlet />
      </main>
      <PhoneTabs onFind={() => setFinding(true)} />
      <SpokenButton />
      <Alerts />
      <SummonAlert />
      <CallLayer />
      <FirstPassword />
      {finding && <Finder onClose={() => setFinding(false)} />}
    </div>
  );
}
