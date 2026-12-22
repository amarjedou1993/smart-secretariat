import { createContext, type ReactNode, useContext, useEffect, useMemo, useRef, useState } from 'react';
import type { Api, Auth } from '../data/api';
import { clientApi } from '../data/clientApi';
import type { AppUser, OfficeId } from '../data/models';
import { canReceiveVisitors, officeOf } from '../data/roles';
import type { Store } from '../data/store';
import { closeAll } from './live';

interface Session {
  auth: Auth;
  api: Api;
  /** undefined while the saved session is being restored. */
  user: AppUser | null | undefined;
  error: unknown;
  office: OfficeId;
  canSwitchOffice: boolean;
  setOffice: (o: OfficeId) => void;
}
const Context = createContext<Session | null>(null);

export function SessionProvider({
  auth,
  store,
  children,
}: {
  auth: Auth;
  store: Store;
  children: ReactNode;
}) {
  const [user, setUser] = useState<AppUser | null | undefined>();
  const [error, setError] = useState<unknown>(null);
  const [chosen, setOffice] = useState<OfficeId>('minister');
  const current = useRef<AppUser | null>(null);
  const api = useMemo(() => clientApi(store, () => current.current, auth.createIdentity), [auth, store]);

  useEffect(
    () =>
      auth.watchUser(
        (u) => {
          if (current.current?.uid !== u?.uid) {
            closeAll();
            setOffice('minister');
          }
          current.current = u;
          setError(null);
          setUser(u);
        },
        (e) => {
          // Signed in but the profile cannot be read: treat as signed out.
          setError(e);
          setUser(null);
        },
      ),
    [auth],
  );

  const own = user ? officeOf(user.role) : null;
  const value = useMemo<Session>(
    () => ({
      auth,
      api,
      user,
      error,
      office: own ?? chosen,
      canSwitchOffice: !!user && own === null && canReceiveVisitors(user.role),
      setOffice,
    }),
    [auth, api, user, error, own, chosen],
  );
  return <Context value={value}>{children}</Context>;
}

export function useSession(): Session {
  const v = useContext(Context);
  if (!v) throw new Error('SessionProvider missing');
  return v;
}
/** Inside the signed-in frame. */
export function useUser(): AppUser {
  const { user } = useSession();
  if (!user) throw new Error('No user');
  return user;
}
