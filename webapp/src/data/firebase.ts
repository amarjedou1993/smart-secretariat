import { deleteApp, initializeApp } from 'firebase/app';
import {
  browserLocalPersistence,
  createUserWithEmailAndPassword,
  indexedDBLocalPersistence,
  inMemoryPersistence,
  initializeAuth,
  onAuthStateChanged,
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import {
  Bytes,
  collection,
  doc,
  getDoc,
  getDocs,
  getFirestore,
  limit,
  onSnapshot,
  orderBy,
  query,
  runTransaction,
  Timestamp,
  where,
  writeBatch,
  type DocumentData,
} from 'firebase/firestore';
import { ApiError, type Auth, type CreateIdentity, type OpenApi } from './api';
import { clientApi } from './clientApi';
import type { AppUser, Role } from './models';
import type { Doc, Query, Store } from './store';
import { roleKey } from './roles';

/**
 * The shared demo project, same as the Android app (lib/firebase_options.dart).
 * These values only name the project, they are not secrets: firestore.rules
 * decides who reads and writes what.
 */
const options = {
  apiKey: 'AIzaSyDWYKLXx7Vve-Ts06mfHMq2GXfTObz2vdM',
  authDomain: 'smart-secretariat-demo.firebaseapp.com',
  projectId: 'smart-secretariat-demo',
  storageBucket: 'smart-secretariat-demo.firebasestorage.app',
  messagingSenderId: '730754396993',
  appId: '1:730754396993:web:8359dbab4a2e360e0d27c0',
};
const app = initializeApp(options);
const db = getFirestore(app);
const auth = initializeAuth(app, {
  persistence: [indexedDBLocalPersistence, browserLocalPersistence],
});

/** Firestore timestamps become dates, and bytes plain bytes, at any depth. */
function plain(v: unknown): unknown {
  if (v instanceof Timestamp) return v.toDate();
  if (v instanceof Bytes) return v.toUint8Array();
  if (Array.isArray(v)) return v.map(plain);
  if (v && typeof v === 'object') {
    return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, plain(x)]));
  }
  return v;
}
const toDoc = (id: string, data: DocumentData): Doc => ({
  ...(plain(data) as Record<string, unknown>),
  id,
});

/** Firestore refuses undefined; the Flutter app writes null. Files have their own type. */
const clean = (data: Record<string, unknown>) =>
  Object.fromEntries(
    Object.entries(data)
      .filter(([k]) => k !== 'id')
      .map(([k, v]) => [k, v === undefined ? null : v instanceof Uint8Array ? Bytes.fromUint8Array(v) : v]),
  );

const build = (q: Query) =>
  query(
    collection(db, q.collection),
    ...(q.where ?? []).map(([f, op, v]) => where(f, op, v)),
    ...(q.orderBy ? [orderBy(...q.orderBy)] : []),
    ...(q.limit ? [limit(q.limit)] : []),
  );

const firebaseStore: Store = {
  newId: (name) => doc(collection(db, name)).id,
  watch: (q, next, fail) =>
    onSnapshot(
      build(q),
      (s) => next(s.docs.map((d) => toDoc(d.id, d.data()))),
      fail,
    ),
  read: async (q) =>
    (await getDocs(build(q))).docs.map((d) => toDoc(d.id, d.data())),
  watchDoc: (name, id, next, fail) =>
    onSnapshot(
      doc(db, name, id),
      (s) => next(s.exists() ? toDoc(s.id, s.data()) : null),
      fail,
    ),
  change: (name, id, change) =>
    runTransaction(db, async (tx) => {
      const ref = doc(db, name, id);
      const s = await tx.get(ref);
      if (!s.exists()) throw new ApiError('not-found');
      const data = change(toDoc(s.id, s.data()));
      if (data) tx.update(ref, clean(data));
    }),
  async commit(writes) {
    const batch = writeBatch(db);
    for (const w of writes) {
      const ref = doc(db, w.collection, w.id);
      if (w.kind === 'set') batch.set(ref, clean(w.data));
      else if (w.kind === 'merge') batch.set(ref, clean(w.data), { merge: true });
      else if (w.kind === 'delete') batch.delete(ref);
      else batch.update(ref, clean(w.data));
    }
    await batch.commit();
  },
};

async function loadUser(uid: string): Promise<AppUser | null> {
  const s = await getDoc(doc(db, 'users', uid));
  const m = s.data();
  // An unknown role gets no access, rather than a guessed one.
  if (!m || !(String(m.role) in roleKey)) return null;
  return {
    uid,
    personId: String(m.personId ?? ''),
    displayName: String(m.displayName ?? ''),
    initials: String(m.initials ?? ''),
    role: m.role as Role,
    email: m.kind === 'device' ? null : ((m.email as string | undefined) ?? null),
  };
}

export const firebaseAuth: Auth = {
  watchUser(next, fail) {
    let turn = 0;
    return onAuthStateChanged(
      auth,
      async (u) => {
        const mine = ++turn;
        try {
          const user = u ? await loadUser(u.uid) : null;
          if (mine === turn) next(user);
        } catch (e) {
          if (mine === turn) fail(e);
        }
      },
      fail,
    );
  },
  async signIn(email, password) {
    let uid: string;
    try {
      uid = (await signInWithEmailAndPassword(auth, email.trim(), password)).user.uid;
    } catch (e) {
      const code = (e as { code?: string }).code;
      throw new ApiError(
        code === 'auth/network-request-failed'
          ? 'network'
          : code === 'auth/too-many-requests'
            ? 'locked'
            : 'wrong-credentials',
      );
    }
    if (!(await loadUser(uid))) {
      await signOut(auth);
      throw new ApiError('not-authorized');
    }
  },
  signOut: () => signOut(auth),
  async resetPassword(email, lang) {
    auth.languageCode = lang;
    try {
      await sendPasswordResetEmail(auth, email.trim());
    } catch (e) {
      const code = (e as { code?: string }).code;
      if (code === 'auth/network-request-failed') throw new ApiError('network');
      if (code === 'auth/too-many-requests') throw new ApiError('locked');
      // Unknown address: same answer as a success, so nobody can fish for accounts.
    }
  },
};

/** Creating a user signs them in: done beside, so the super-admin stays. */
const createIdentity: CreateIdentity = async (email, password) => {
  const side = initializeApp(options, `accounts-${Date.now()}`);
  const sideAuth = initializeAuth(side, { persistence: inMemoryPersistence });
  try {
    return (await createUserWithEmailAndPassword(sideAuth, email, password)).user.uid;
  } catch (e) {
    const codes: Record<string, string> = {
      'auth/email-already-in-use': 'email-in-use',
      'auth/weak-password': 'weak-password',
      'auth/invalid-email': 'invalid-email',
      'auth/network-request-failed': 'network',
    };
    throw new ApiError(codes[(e as { code?: string }).code ?? ''] ?? 'failed');
  } finally {
    await signOut(sideAuth);
    await deleteApp(side);
  }
};

export const firebaseApi: OpenApi = (me) => clientApi(firebaseStore, me, createIdentity);
