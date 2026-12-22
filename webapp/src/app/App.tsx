import { HourglassMediumIcon } from '@phosphor-icons/react';
import { Component, type ReactNode } from 'react';
import { BrowserRouter, HashRouter, Navigate, Route, Routes } from 'react-router';
import type { Auth } from '../data/api';
import { isPrincipal } from '../data/roles';
import type { Store } from '../data/store';
import { AccountsPage } from '../features/admin/AccountsPage';
import { AdminHome } from '../features/admin/AdminHome';
import { AuditPage } from '../features/admin/AuditPage';
import { CategoriesPage } from '../features/admin/CategoriesPage';
import { DevicesPage } from '../features/admin/DevicesPage';
import { SettingsPage } from '../features/admin/SettingsPage';
import { AgendaPage } from '../features/agenda/AgendaPage';
import { AudiencesPage } from '../features/AudiencesPage';
import { DecidePage } from '../features/Decide';
import { DeskHome } from '../features/DeskHome';
import { DirectoryPage } from '../features/DirectoryPage';
import { FoldersPage } from '../features/folders/FoldersPage';
import { type DemoAccounts, Login } from '../features/Login';
import { PrincipalHome } from '../features/PrincipalHome';
import { VisitorsPage } from '../features/VisitorsPage';
import { I18nProvider, useI18n } from '../i18n';
import { Button, Empty, ToastProvider } from '../ui/kit';
import { LanguageSwitch } from '../ui/tools';
import { LookProvider } from './look';
import { usePages } from './pages';
import { SessionProvider, useSession, useUser } from './session';
import { Shell, useSignOut } from './Shell';

const elements: Record<string, () => ReactNode> = {
  '/': Home,
  '/decide': DecidePage,
  '/agenda': AgendaPage,
  '/visitors': VisitorsPage,
  '/audiences': AudiencesPage,
  '/folders': FoldersPage,
  '/directory': DirectoryPage,
  '/admin/accounts': AccountsPage,
  '/admin/devices': DevicesPage,
  '/admin/audit': AuditPage,
  '/admin/categories': CategoriesPage,
  '/admin/settings': SettingsPage,
};

function Home() {
  const { role } = useUser();
  if (role === 'superAdmin') return <AdminHome />;
  return isPrincipal(role) ? <PrincipalHome /> : <DeskHome />;
}

/** Accounts whose own space still lives in the Flutter app. */
function NotYet() {
  const { t } = useI18n();
  const signOut = useSignOut();
  return (
    <main className="login-form">
      <div className="box pad">
        <Empty icon={HourglassMediumIcon}>
          <strong>{t('webNotYet')}</strong>
          {'\n'}
          {t('webNotYetBody')}
        </Empty>
        <LanguageSwitch wide />
        <Button kind="ghost" wide onClick={signOut} style={{ marginBlockStart: 10 }}>
          {t('signOut')}
        </Button>
      </div>
    </main>
  );
}

function SignedIn() {
  const pages = usePages();
  const { user } = useSession();
  if (!pages.length) return <NotYet />;
  return (
    <Routes>
      <Route element={<Shell />}>
        {pages.map(({ path }) => {
          const Page = elements[path];
          return (
            <Route
              key={path}
              path={path}
              element={
                <Boundary key={`${user?.uid}${path}`}>
                  <Page />
                </Boundary>
              }
            />
          );
        })}
        {/* Unknown, switched off or not theirs: the first page they have. */}
        <Route path="*" element={<Navigate to={pages[0].path} replace />} />
      </Route>
    </Routes>
  );
}

function Gate({ demo }: { demo?: DemoAccounts }) {
  const { t } = useI18n();
  const { user } = useSession();
  if (user === undefined) {
    return (
      <p className="empty" role="status" style={{ minHeight: '100dvh', alignContent: 'center' }}>
        <span className="mono" aria-hidden>
          S
        </span>
        <span className="sr">{t('webLoading')}</span>
      </p>
    );
  }
  return user ? <SignedIn /> : <Login demo={demo} />;
}

function Crash() {
  const { t } = useI18n();
  return (
    <div className="empty" role="alert">
      <p>{t('webCrash')}</p>
      <Button onClick={() => location.reload()}>{t('webReload')}</Button>
    </div>
  );
}
class Boundary extends Component<{ children: ReactNode }, { broken: boolean }> {
  state = { broken: false };
  static getDerivedStateFromError() {
    return { broken: true };
  }
  render() {
    return this.state.broken ? <Crash /> : this.props.children;
  }
}

export function App({ auth, store, demo }: { auth: Auth; store: Store; demo?: DemoAccounts }) {
  // The review file is opened from disk, where only a # address works.
  const Router = import.meta.env.MODE === 'singlefile' ? HashRouter : BrowserRouter;
  return (
    <I18nProvider>
      <LookProvider>
        <ToastProvider>
          <Boundary>
            <SessionProvider auth={auth} store={store}>
              <Router>
                <Gate demo={demo} />
              </Router>
            </SessionProvider>
          </Boundary>
        </ToastProvider>
      </LookProvider>
    </I18nProvider>
  );
}
