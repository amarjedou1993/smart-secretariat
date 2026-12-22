import { Component, type ReactNode } from 'react';
import { BrowserRouter, HashRouter, Navigate, Route, Routes } from 'react-router';
import type { Auth } from '../data/api';
import { isPrincipal, onlyMySpace } from '../data/roles';
import type { Store } from '../data/store';
import { AccountsPage } from '../features/admin/AccountsPage';
import { AdminHome } from '../features/admin/AdminHome';
import { AuditPage } from '../features/admin/AuditPage';
import { CategoriesPage } from '../features/admin/CategoriesPage';
import { DevicesPage } from '../features/admin/DevicesPage';
import { ManageDirectory } from '../features/admin/ManageDirectory';
import { SettingsPage } from '../features/admin/SettingsPage';
import { AgendaPage } from '../features/agenda/AgendaPage';
import { BriefPage } from '../features/BriefPage';
import { CallsPage } from '../features/CallsPage';
import { AudiencesPage } from '../features/AudiencesPage';
import { DecidePage } from '../features/Decide';
import { DeskHome } from '../features/DeskHome';
import { DirectoryPage } from '../features/DirectoryPage';
import { FoldersPage } from '../features/folders/FoldersPage';
import { InstructionsPage } from '../features/InstructionsPage';
import { type DemoAccounts, Login } from '../features/Login';
import { MeetingsPage } from '../features/meetings/MeetingsPage';
import { MySpace } from '../features/MySpace';
import { OrgansPage } from '../features/OrgansPage';
import { PerformancePage } from '../features/PerformancePage';
import { PrincipalHome } from '../features/PrincipalHome';
import { ProtocolAdmin, ProtocolPage } from '../features/ProtocolPage';
import { ProgrammePage, SpeechesPage } from '../features/speeches/SpeechesPage';
import { SummonsPage } from '../features/SummonsPage';
import { VisitorsPage } from '../features/VisitorsPage';
import { WallPage } from '../features/WallPage';
import { I18nProvider, useI18n } from '../i18n';
import type { OpenMedia } from '../lib/callMedia';
import { Button, ToastProvider } from '../ui/kit';
import { LookProvider } from './look';
import { CallProvider } from './calls';
import { usePages } from './pages';
import { SessionProvider, useSession, useUser } from './session';
import { useRights } from './entrusted';
import { Shell } from './Shell';

const elements: Record<string, () => ReactNode> = {
  '/': Home,
  '/decide': DecidePage,
  '/agenda': AgendaPage,
  '/visitors': VisitorsPage,
  '/audiences': AudiencesPage,
  '/folders': FoldersPage,
  '/directory': DirectoryPage,
  '/me': MySpace,
  '/speeches': SpeechesPage,
  '/programme': ProgrammePage,
  '/brief': BriefPage,
  '/performance': PerformancePage,
  '/calls': CallsPage,
  '/protocol': ProtocolPage,
  '/summons': SummonsPage,
  '/instructions': InstructionsPage,
  '/meetings': MeetingsPage,
  '/manage': ManageDirectory,
  '/organs': OrgansPage,
  '/admin/accounts': AccountsPage,
  '/admin/devices': DevicesPage,
  '/admin/audit': AuditPage,
  '/admin/categories': CategoriesPage,
  '/admin/protocol': ProtocolAdmin,
  '/admin/settings': SettingsPage,
};

function Home() {
  const { role } = useUser();
  if (role === 'superAdmin') return <AdminHome />;
  if (onlyMySpace(role)) return <MySpace />;
  return isPrincipal(role) ? <PrincipalHome /> : <DeskHome />;
}

function SignedIn() {
  const pages = usePages();
  const { pending } = useRights();
  const { user } = useSession();
  const wall = pages.some((p) => p.path === '/wall');
  return (
    <Routes>
      {/* The hall's screen: nothing around it. */}
      {wall && (
        <Route
          path="/wall"
          element={
            <Boundary>
              <WallPage />
            </Boundary>
          }
        />
      )}
      <Route element={<Shell />}>
        {pages.filter((p) => p.path !== '/wall').map(({ path }) => {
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
        <Route path="*" element={pending ? null : <Navigate to={pages[0].path} replace />} />
      </Route>
    </Routes>
  );
}

function Gate({ media, demo }: { media: OpenMedia; demo?: DemoAccounts }) {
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
  if (!user) return <Login demo={demo} />;
  return (
    <CallProvider key={user.uid} media={media}>
      <SignedIn />
    </CallProvider>
  );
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

export function App({
  auth,
  store,
  media,
  demo,
}: {
  auth: Auth;
  store: Store;
  media: OpenMedia;
  demo?: DemoAccounts;
}) {
  // The review file is opened from disk, where only a # address works.
  const Router = import.meta.env.MODE === 'singlefile' ? HashRouter : BrowserRouter;
  return (
    <I18nProvider>
      <LookProvider>
        <ToastProvider>
          <Boundary>
            <SessionProvider auth={auth} store={store}>
              <Router>
                <Gate media={media} demo={demo} />
              </Router>
            </SessionProvider>
          </Boundary>
        </ToastProvider>
      </LookProvider>
    </I18nProvider>
  );
}
