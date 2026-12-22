import { beforeEach, describe, expect, it } from 'vitest';
import type { AccountDraft, Api, Watch } from '../src/data/api';
import { isWeakPin } from '../src/data/clientAdmin';
import { clientApi } from '../src/data/clientApi';
import { demoStore, demoUsers } from '../src/data/demo';
import type { MemoryStore } from '../src/data/memory';

const now = new Date(2026, 11, 21, 9, 20);
let store: MemoryStore;
let api: Api;
let identities: string[][];
const get = <T>(watch: Watch<T>) =>
  new Promise<T>((ok, fail) => {
    let stop = () => {};
    stop = watch((v) => {
      ok(v);
      queueMicrotask(() => stop());
    }, fail);
  });
const draft = (d: Partial<AccountDraft>): AccountDraft => ({
  kind: 'dashboard',
  role: 'secretariat',
  person: null,
  name: 'Bureau d’ordre',
  email: 'ordre@demo.mr',
  password: 'longenough',
  pin: '',
  ...d,
});
const lastLog = async () => (await get(api.audit()))[0];

beforeEach(() => {
  store = demoStore(now);
  identities = [];
  api = clientApi(
    store,
    () => demoUsers['admin@demo.mr'],
    async (...i) => {
      identities.push(i);
      return 'u-new';
    },
    () => now,
  );
});

describe('accounts', () => {
  it('gives a tablet a six-letter code, and never keeps its PIN', async () => {
    const person = (await get(api.people())).find((p) => p.id === 'p-sb')!;
    const a = await api.createAccount(draft({ kind: 'device', role: 'director', person, pin: '7391' }));
    expect(a.enrolmentCode).toMatch(/^[A-HJ-NP-Z2-9]{6}$/);
    expect(a.initials).toBe('SB');
    // The very password the tablet will compute from the PIN.
    expect(identities[0][1]).toBe('pin:7391:p-sb:smart-secretariat');
    const code = store.all('deviceCodes').find((c) => c.id === a.enrolmentCode)!;
    expect(code).toMatchObject({ personId: 'p-sb', authEmail: identities[0][0] });
    expect(JSON.stringify([...store.all('users'), ...store.all('deviceCodes'), ...store.all('audit')])).not.toContain('7391');
  });
  it('refuses an address already in use, and never keeps a password', async () => {
    await expect(api.createAccount(draft({ email: ' SG@demo.mr ' }))).rejects.toMatchObject({ code: 'email-in-use' });
    expect(identities).toEqual([]);
    await api.createAccount(draft({}));
    expect(JSON.stringify(store.all('users'))).not.toContain('longenough');
    expect(await lastLog()).toMatchObject({ action: 'accountCreated', target: 'Bureau d’ordre' });
  });
  it('changes a role, and removes an access with its tablet code', async () => {
    const minister = (await get(api.accounts())).find((a) => a.role === 'minister')!;
    await api.setRole(minister, 'adviser');
    expect(await lastLog()).toMatchObject({ action: 'roleChanged', detail: 'adviser' });
    await api.revokeAccount(minister);
    expect((await get(api.accounts())).some((a) => a.uid === minister.uid)).toBe(false);
    expect(store.all('deviceCodes')).toEqual([]);
  });
  it('knows the codes anyone would try first', () => {
    expect(['1111', '1234', '4321', '0000'].every(isWeakPin)).toBe(true);
    expect(['7391', '1235', '2580'].some(isWeakPin)).toBe(false);
  });
});

describe('settings', () => {
  it('changes only what was sent', async () => {
    await store.commit([{ kind: 'set', collection: 'meta', id: 'settings', data: { protocolDays: ['kept'], voice: false } }]);
    await api.saveSettings({ modulesOff: ['calls'] });
    expect(store.all('meta').find((d) => d.id === 'settings')).toMatchObject({
      protocolDays: ['kept'],
      voice: false,
      modulesOff: ['calls'],
    });
    expect(await get(api.settings())).toMatchObject({ reminderMinutes: 10, voice: false });
  });
});
