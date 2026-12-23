import { initialsOf } from '../lib/names';
import { type Api, ApiError, type CreateIdentity, type Watch } from './api';
import type { Account, AuditArea, AuditEntry, Device } from './models';
import type { Query, Store } from './store';

interface Tools {
  store: Store;
  clock: () => Date;
  list: <T>(q: Query, shape?: (rows: T[]) => T[]) => Watch<T[]>;
  audit: (area: AuditArea, action: string, target: string, detail?: string | null) => void;
  createIdentity: CreateIdentity;
}

/** No I, O, 0 or 1: read aloud and typed on a tablet without a mistake. */
const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
function randomCode(length: number) {
  // 32 letters: a byte's last five bits pick one without favouring any.
  const bytes = crypto.getRandomValues(new Uint8Array(length));
  return Array.from(bytes, (b) => alphabet[b & 31]).join('');
}

/** 1111, 1234, 4321: the first codes anyone would try. */
export const isWeakPin = (pin: string) => {
  const steps = [...pin].slice(1).map((d, i) => Number(d) - Number(pin[i]));
  return steps.every((s) => s === steps[0]) && Math.abs(steps[0]) <= 1;
};

/** The super-admin's part of the Api, over a plain document store. */
export function adminCommands({
  store,
  clock,
  list,
  audit,
  createIdentity,
}: Tools): Pick<
  Api,
  | 'accounts'
  | 'devices'
  | 'audit'
  | 'lastBackup'
  | 'minPassword'
  | 'createAccount'
  | 'setRole'
  | 'revokeAccount'
  | 'saveSettings'
  | 'saveVisitorCategory'
  | 'deleteVisitorCategory'
> {
  return {
    accounts: () => (next, fail) =>
      store.watch(
        { collection: 'users' },
        (rows) =>
          next(
            rows
              .map(({ id, ...d }) => {
                const a = { ...d, uid: id } as unknown as Account;
                // A tablet's address is the machine's own: nobody types it.
                return a.kind === 'device' ? { ...a, email: null } : a;
              })
              .sort((a, b) => a.displayName.localeCompare(b.displayName)),
          ),
        fail,
      ),
    devices: () => list<Device>({ collection: 'devices' }),
    audit: () => list<AuditEntry>({ collection: 'audit', orderBy: ['at', 'desc'], limit: 500 }),
    lastBackup: () => (next, fail) => store.watchDoc('meta', 'backup', (d) => next((d?.at as Date | undefined) ?? null), fail),

    minPassword: 8,
    async createAccount(d) {
      const tablet = d.kind === 'device';
      const personId = d.person?.id ?? (tablet ? `wall-${clock().getTime()}` : '');
      const displayName = tablet && d.person ? d.person.fullName : d.name.trim();
      const email = tablet
        ? `device-${personId.toLowerCase()}-${randomCode(4).toLowerCase()}@devices.smart-secretariat.app`
        : d.email.trim().toLowerCase();
      if (!tablet) {
        const same = await store.read({ collection: 'users', where: [['email', '==', email]] });
        if (same.length) throw new ApiError('email-in-use');
      }
      const uid = await createIdentity(
        email,
        // The same rule as the tablets (devicePassword in the Flutter app).
        tablet ? `pin:${d.pin}:${personId}:smart-secretariat` : d.password,
      );
      const profile = { personId, displayName, initials: initialsOf(displayName) };
      const enrolmentCode = tablet ? randomCode(6) : null;
      const account = { ...profile, role: d.role, kind: d.kind, email, enrolmentCode };
      await store.commit([
        { kind: 'set', collection: 'users', id: uid, data: account },
        ...(enrolmentCode
          ? [
              {
                kind: 'set' as const,
                collection: 'deviceCodes',
                id: enrolmentCode,
                data: { ...profile, authEmail: email },
              },
            ]
          : []),
      ]);
      audit('accounts', 'accountCreated', displayName, d.kind);
      return { ...account, uid, email: tablet ? null : email };
    },
    async setRole(a, role) {
      await store.commit([{ kind: 'patch', collection: 'users', id: a.uid, data: { role } }]);
      audit('accounts', 'roleChanged', a.displayName, role);
    },
    async revokeAccount(a) {
      await store.commit([
        { kind: 'delete', collection: 'users', id: a.uid },
        ...(a.enrolmentCode ? [{ kind: 'delete' as const, collection: 'deviceCodes', id: a.enrolmentCode }] : []),
      ]);
      audit('accounts', 'accountRevoked', a.displayName);
    },
    async saveSettings(s) {
      await store.commit([{ kind: 'merge', collection: 'meta', id: 'settings', data: { ...s } }]);
      audit('settings', 'settingsChanged', '');
    },
    async saveVisitorCategory(d, id) {
      const data = { ...d, nameFr: d.nameFr.trim(), nameAr: d.nameAr.trim() };
      await store.commit([
        id
          ? // Written whole: « Annuler » also brings a deleted one back.
            { kind: 'merge', collection: 'visitorCategories', id, data }
          : { kind: 'set', collection: 'visitorCategories', id: store.newId('visitorCategories'), data },
      ]);
      audit('settings', 'categorySaved', data.nameFr);
    },
    deleteVisitorCategory: (id) => store.commit([{ kind: 'delete', collection: 'visitorCategories', id }]),
  };
}
