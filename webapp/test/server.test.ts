import { readdirSync, readFileSync } from 'node:fs';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { Api, Auth } from '../src/data/api';
import type { AppUser, Appointment, Visit } from '../src/data/models';
import { server } from '../src/data/server';

/** A stand-in for the ministry's server: answers by « METHOD /path ». */
type Answer = [status: number, body?: unknown];
let answers: Record<string, Answer | (() => Answer | Promise<Answer>)>;
let asked: { what: string; query: URLSearchParams; body?: unknown; token: string | null }[];
let sockets: FakeSocket[];

class FakeSocket {
  onmessage?: (m: { data: string }) => void;
  onclose?: (e: { code: number }) => void;
  constructor() {
    sockets.push(this);
  }
  close() {}
  say(topic: string, id?: string) {
    this.onmessage?.({ data: JSON.stringify({ topic, id }) });
  }
}

const me = (over = {}) => ({
  uid: 'u1',
  personId: null,
  displayName: 'Secrétariat',
  initials: 'S',
  role: 'secretariat',
  grants: [],
  secretProvisional: false,
  ...over,
});
const count = (what: string) => asked.filter((a) => a.what === what).length;
/** Answers are read outside the fake clock. */
const settle = async () => {
  for (let i = 0; i < 5; i++) {
    await vi.advanceTimersByTimeAsync(0);
    await new Promise((done) => setImmediate(done));
  }
};

let auth: Auth;
let api: Api;
let user: AppUser | null | undefined;

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval'] });
  localStorage.clear();
  document.cookie = 'XSRF-TOKEN=t1';
  asked = [];
  sockets = [];
  user = undefined;
  answers = {
    'GET /api/auth/me': [401, { code: 'signed-out' }],
    'POST /api/auth/login': [200, me()],
    'POST /api/auth/logout': [204],
  };
  vi.stubGlobal('WebSocket', FakeSocket);
  vi.stubGlobal('fetch', async (url: string, init: RequestInit = {}) => {
    const { pathname, searchParams } = new URL(url, 'http://localhost');
    const what = `${init.method ?? 'GET'} ${pathname}`;
    asked.push({
      what,
      query: searchParams,
      body: typeof init.body === 'string' ? JSON.parse(init.body) : undefined,
      token: new Headers(init.headers).get('X-XSRF-TOKEN'),
    });
    const a = answers[what] ?? [404, { code: 'not-found' }];
    const [status, body] = typeof a === 'function' ? await a() : a;
    return new Response(body === undefined ? null : JSON.stringify(body), { status });
  });
  const s = server();
  auth = s.auth;
  api = s.openApi(() => user ?? null);
});
afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

async function enter(over = {}) {
  answers['POST /api/auth/login'] = [200, me(over)];
  auth.watchUser(
    (u) => (user = u),
    () => (user = null),
  );
  await settle();
  await auth.signIn(' a@b.mr ', 'secret');
  answers['GET /api/auth/me'] = [200, me(over)];
  sockets.at(-1)!.say('ready');
  await settle();
}

describe('session', () => {
  it('signs in, and sends the proof that the page is ours', async () => {
    await enter();
    expect(user).toMatchObject({ uid: 'u1', personId: '', role: 'secretariat' });
    expect(asked.find((a) => a.what === 'POST /api/auth/login')).toMatchObject({
      body: { email: 'a@b.mr', password: 'secret' },
      token: 't1',
    });
  });
  it('refuses a role this version does not know', async () => {
    answers['POST /api/auth/login'] = [200, me({ role: 'emperor' })];
    await expect(auth.signIn('a@b.mr', 'x')).rejects.toMatchObject({ code: 'not-authorized' });
  });
  it('leaves at once when the session ends, by the connection or by a refusal', async () => {
    await enter();
    sockets.at(-1)!.onclose!({ code: 4401 });
    expect(user).toBeNull();
    await enter();
    answers['POST /api/visits/v/admit'] = [401, { code: 'signed-out' }];
    await expect(api.admit({ id: 'v' } as Visit)).rejects.toMatchObject({ code: 'signed-out' });
    expect(user).toBeNull();
  });
  it('tells a sign-out made without network at the next opening, before anything else', async () => {
    await enter();
    answers['POST /api/auth/logout'] = () => Promise.reject(new TypeError('offline'));
    await auth.signOut();
    expect(user).toBeNull();
    asked = [];
    answers['POST /api/auth/logout'] = [204];
    server().auth.watchUser(
      () => {},
      () => {},
    );
    await settle();
    expect(asked.map((a) => a.what)).toEqual(['POST /api/auth/logout', 'GET /api/auth/me']);
  });
  it('asks for another proof once when the first has expired', async () => {
    await enter();
    let first = true;
    answers['POST /api/visits/v/admit'] = () => {
      if (!first) return [200, {}];
      first = false;
      document.cookie = 'XSRF-TOKEN=t2';
      return [403, { code: 'csrf' }];
    };
    await api.admit({ id: 'v' } as Visit);
    expect(asked.at(-1)).toMatchObject({ what: 'POST /api/visits/v/admit', token: 't2' });
  });
  it('sends a forgotten password to the super-admin: no e-mail leaves', async () => {
    await expect(auth.resetPassword('a@b.mr', 'fr')).rejects.toMatchObject({ code: 'ask-admin' });
  });
});

describe('live lists', () => {
  const visit = { id: 'v', rank: 1, visitorName: '2026-01-01T10:00:00Z', arrivedAt: '2026-01-01T10:00:00Z' };
  const day = new Date(2026, 0, 1);

  it('reads once, again after a change, and never answers for another list', async () => {
    await enter();
    answers['GET /api/visits'] = [200, [visit]];
    const seen: Visit[][] = [];
    const stop = api.visits('minister', day)(
      (v) => seen.push(v),
      () => {},
    );
    await settle();
    expect(count('GET /api/visits')).toBe(1);
    // A date is a date; what someone typed stays text.
    expect(seen[0][0].arrivedAt).toEqual(new Date('2026-01-01T10:00:00Z'));
    expect(seen[0][0].visitorName).toBe('2026-01-01T10:00:00Z');
    sockets.at(-1)!.say('folders');
    await settle();
    expect(count('GET /api/visits')).toBe(1);
    sockets.at(-1)!.say('visits', 'v');
    await settle();
    expect(count('GET /api/visits')).toBe(2);
    stop();
    sockets.at(-1)!.say('visits', 'v');
    await settle();
    expect(count('GET /api/visits')).toBe(2);
  });
  it('reads a burst of changes once', async () => {
    await enter();
    let answer: (a: Answer) => void = () => {};
    answers['GET /api/visits'] = () => new Promise<Answer>((ok) => (answer = ok));
    api.visits('minister', day)(
      () => {},
      () => {},
    );
    await settle();
    for (let i = 0; i < 5; i++) sockets.at(-1)!.say('visits');
    answer([200, []]);
    await settle();
    answer([200, []]);
    await settle();
    expect(count('GET /api/visits')).toBe(2);
  });
  it('keeps the last value without network, and tries again', async () => {
    await enter();
    answers['GET /api/visits'] = [200, [visit]];
    const seen: Visit[][] = [];
    const failed = vi.fn();
    api.visits('minister', day)((v) => seen.push(v), failed);
    await settle();
    answers['GET /api/visits'] = () => Promise.reject(new TypeError('offline'));
    sockets.at(-1)!.say('visits');
    await settle();
    expect(seen).toHaveLength(1);
    expect(failed).not.toHaveBeenCalled();
    answers['GET /api/visits'] = [200, []];
    await vi.advanceTimersByTimeAsync(5000);
    await settle();
    expect(seen.at(-1)).toEqual([]);
  });
  it('shows an empty list to whoever may not read it', async () => {
    await enter();
    answers['GET /api/folders'] = [403, { code: 'not-authorized' }];
    const next = vi.fn();
    api.folders('sg')(next, () => {});
    await settle();
    expect(next).toHaveBeenCalledWith([]);
  });
  it('connects again after a cut, then reads everything again', async () => {
    await enter();
    answers['GET /api/visits'] = [200, []];
    api.visits('minister', day)(
      () => {},
      () => {},
    );
    await settle();
    sockets.at(-1)!.onclose!({ code: 1006 });
    await vi.advanceTimersByTimeAsync(2000);
    expect(sockets).toHaveLength(2);
    sockets.at(-1)!.say('ready');
    await settle();
    expect(count('GET /api/visits')).toBe(2);
  });
  it("gives the hall's screen its board only: numbers, no names", async () => {
    await enter({ role: 'wallScreen' });
    answers['GET /api/wall'] = [
      200,
      { visits: [{ hostId: 'sg', id: 'v', ticket: 7, status: 'waiting', rank: 1, admittedAt: null }], programme: [], heads: [] },
    ];
    const seen: Visit[][] = [];
    api.visits('sg', day)(
      (v) => seen.push(v),
      () => {},
    );
    api.folders('minister')(
      () => {},
      () => {},
    );
    await settle();
    expect(seen.at(-1)).toMatchObject([{ ticket: 7, visitorName: '' }]);
    expect(count('GET /api/folders')).toBe(0);
  });
});

describe('commands', () => {
  it('puts a visitor in front of another, by their id', async () => {
    await enter();
    answers['POST /api/visits/c/place'] = [200, []];
    const [a, b, c] = ['a', 'b', 'c'].map((id) => ({ id }) as Visit);
    await api.moveVisit([a, b, c], c, 1);
    expect(asked.at(-1)!.body).toEqual({ beforeId: 'b' });
    asked = [];
    await api.moveVisit([a, b, c], c, 2);
    expect(asked).toEqual([]);
  });
  it('moves an appointment, then undoes it on the version it just made', async () => {
    await enter();
    const a = { id: 'a', start: new Date(0), minutes: 30, version: 3 } as Appointment;
    answers['POST /api/appointments/a/reschedule'] = [200, { ...a, version: 4 }];
    await api.reschedule(a, new Date(1000));
    await api.reschedule(a, a.start);
    expect(asked.slice(-2).map((x) => x.body)).toMatchObject([{ version: 3 }, { version: 4 }]);
  });
  it('opens a window on the version it read: a newer change is refused, not lost', async () => {
    await enter();
    answers['PUT /api/appointments/a'] = [409, { code: 'stale' }];
    const a = { id: 'a', hostId: 'minister', start: new Date(0), minutes: 30, version: 3 } as Appointment;
    await expect(api.editAppointment(a, a)).rejects.toMatchObject({ code: 'stale' });
    expect(asked.at(-1)!.body).toMatchObject({ version: 3 });
  });
  it('asks for the whole series only when it is one', async () => {
    await enter();
    const a = { id: 'a', hostId: 'minister', start: new Date(0), minutes: 30, version: 3 } as Appointment;
    answers['PUT /api/appointments/a'] = [200, a];
    await api.editAppointment({ ...a, seriesId: 's' }, a, true);
    await api.editAppointment(a, a, true);
    expect(asked.slice(-2).map((x) => x.query.get('scope'))).toEqual(['later', 'one']);
  });
  it('sends a VIP’s photo first, for the office that receives them', async () => {
    await enter();
    answers['POST /api/files'] = [200, { url: '/api/files/x' }];
    answers['POST /api/visits'] = [200, {}];
    const delegation = [{ name: 'Awa Diop', title: null }];
    await api.registerVisit('sg', { visitorName: 'Hôte', categoryId: 'vip', photo: 'data:image/jpeg;base64,AA==', delegation });
    expect(asked.at(-2)!.query.toString()).toBe('kind=visit&hostId=sg');
    expect(asked.at(-1)!.body).toMatchObject({ photo: '/api/files/x', delegation });
  });
  it('knows when another device took the call', async () => {
    await enter();
    answers['POST /api/calls/c/answer'] = [409, { code: 'wrong-state' }];
    expect(await api.answerCall('c', { type: 'answer', sdp: 'x' })).toBe(false);
  });
});

describe('contract', () => {
  /** Every address written in src/data/server, as « METHOD /path/{} ». */
  const used = readdirSync('src/data/server').flatMap((f) => {
    const code = readFileSync(`src/data/server/${f}`, 'utf8').replace(/\$\{[^}]*\}/g, '{}');
    const find = (re: RegExp, to: (m: RegExpMatchArray) => string) => [...code.matchAll(re)].map(to);
    return [
      ...find(/\.(get|post|put|delete)(?:<[^(]*>)?\(\s*['`](\/api[^'`?]*)/g, (m) => `${m[1]} ${m[2]}`),
      ...find(/\b(?:list|instructions|meetings)(?:<\w+>)?\((?:'\w+', )?['`](\/api[^'`?]*)/g, (m) => `get ${m[1]}`),
      ...find(/\b(folder|audience|instruction)\(\w, '([a-z-]+)'/g, (m) => `post /api/${m[1]}s/{}/${m[2]}`),
      // The three helpers' own address, with the step still to come.
    ].filter((x) => !x.endsWith('{}/{}'));
  });
  const { paths } = JSON.parse(readFileSync('../server/openapi.json', 'utf8')) as { paths: Record<string, object> };
  const known = new Set(
    Object.entries(paths).flatMap(([path, verbs]) => Object.keys(verbs).map((v) => `${v} ${path.replace(/\{[^}]*\}/g, '{}')}`)),
  );
  it("only asks what the server's contract offers", () => {
    expect(used.length).toBeGreaterThan(80);
    expect(used.filter((u) => !known.has(u))).toEqual([]);
  });
});
