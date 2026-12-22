import { ApiError, type Auth } from '../api';
import type { AppUser, Grant, OfficeId, Permission } from '../models';
import { roleKey } from '../roles';
import { readPref, writePref } from '../../lib/prefs';
import { codeIn, type ServerLink } from './link';

/** GET /api/auth/me */
export interface Me extends AppUser {
  grants: { permission: Permission; hostId: OfficeId }[];
  secretProvisional: boolean;
}
export const grantsOf = (l: Me['grants']) => l.map((g): Grant => `${g.permission}:${g.hostId}`);

/** An unknown role gets no access, rather than a guessed one. */
const known = (m: Me): AppUser => {
  if (!(m.role in roleKey)) throw new ApiError('not-authorized');
  const { uid, displayName, initials, role, secretProvisional } = m;
  return { uid, personId: m.personId ?? '', displayName, initials: initials ?? '', role, secretProvisional };
};
const same = (a: AppUser, b: AppUser) =>
  (['uid', 'personId', 'displayName', 'role', 'secretProvisional'] as const).every((k) => a[k] === b[k]);

/** Set while the server has not confirmed a sign-out: the cookie would open the session again. */
const leaving = 'leaving';
const left = () => writePref(leaving, '');
const leftIfOut = (e: unknown) => {
  if (codeIn(e) !== 'signed-out') throw e;
  left();
};

/** Signing in on the ministry's server. The session is a cookie this page never sees. */
export function serverAuth(link: ServerLink): Auth {
  const listeners = new Set<(u: AppUser | null) => void>();
  const say = (u: AppUser | null) => listeners.forEach((fn) => fn(u));
  const enter = (m: Me) => {
    const user = known(m);
    link.open(user);
    say(user);
  };
  link.onEnded(() => say(null));
  link.onLive(({ topic }) => {
    if (topic !== 'ready') return;
    // Back after a cut, or after the super-admin changed this account.
    link
      .get<Me>('/api/auth/me')
      .then((m) => {
        if (link.user && !same(link.user, known(m))) enter(m);
      })
      .catch(() => {});
  });

  return {
    watchUser(next, fail) {
      listeners.add(next);
      let retry: ReturnType<typeof setTimeout> | undefined;
      const restore = () => {
        const ending = readPref(leaving) ? link.post('/api/auth/logout').then(left, leftIfOut) : Promise.resolve();
        ending.then(() => link.get<Me>('/api/auth/me')).then(
          (m) => {
            if (!listeners.has(next)) return;
            try {
              enter(m);
            } catch {
              next(null);
            }
          },
          (e: unknown) => {
            if (!listeners.has(next)) return;
            if (codeIn(e) === 'signed-out') return next(null);
            // The server is not there yet: said, and tried again until it is.
            fail(e);
            retry = setTimeout(() => !link.user && restore(), 5000);
          },
        );
      };
      if (link.user) queueMicrotask(() => next(link.user));
      else restore();
      return () => {
        clearTimeout(retry);
        listeners.delete(next);
      };
    },
    async signIn(email, password) {
      const m = await link.post<Me>('/api/auth/login', { email: email.trim(), password });
      left();
      enter(m);
    },
    async signOut() {
      writePref(leaving, '1');
      const told = link.post('/api/auth/logout');
      link.close();
      say(null);
      // Out on this screen in any case; a server out of reach is told at the
      // next opening, before anything else.
      await told.then(left, () => {});
    },
    /** Without internet no e-mail leaves: the super-admin gives a new one. */
    resetPassword: () => Promise.reject(new ApiError('ask-admin')),
    async changeSecret(current, next) {
      await link.post('/api/auth/secret', { current, next });
      if (link.user) {
        link.user = { ...link.user, secretProvisional: false };
        say(link.user);
      }
    },
  };
}
