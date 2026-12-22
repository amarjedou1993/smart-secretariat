// Many people at once on a running demo server (Node 22, no packages):
//   URL=http://localhost:8080 PEOPLE=200 SECONDS_LONG=60 node ops/load/load.mjs
// Each one behaves like the app: signs in, keeps a live connection, reads
// again what changed. The cabinet works faster than any real cabinet.
// FROZEN=n: that many tablets hold their connection but stop reading.
import net from 'node:net';

const base = process.env.URL ?? 'http://localhost:8080';
const people = Number(process.env.PEOPLE ?? 200);
const seconds = Number(process.env.SECONDS_LONG ?? 60);
const frozen = Number(process.env.FROZEN ?? 3);
const every = Number(process.env.WRITE_EVERY_MS ?? 500);
const problems = new Map();
const times = new Map();
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const problem = (what) => problems.set(what, (problems.get(what) ?? 0) + 1);

async function call(token, method, path, body) {
  const name = `${method} ${path.split('?')[0].replace(/[0-9a-f-]{36}/, '{id}')}`;
  const start = performance.now();
  try {
    const r = await fetch(base + path, {
      method,
      headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
      body: body && JSON.stringify(body),
      signal: AbortSignal.timeout(30_000),
    });
    const text = await r.text();
    if (!times.has(name)) times.set(name, []);
    times.get(name).push(performance.now() - start);
    if (!r.ok) { problem(`${name} ${r.status} ${text.slice(0, 160)}`); return null; }
    return text ? JSON.parse(text) : {};
  } catch (e) { problem(`${name} ${e.cause?.code ?? e.name}`); return null; }
}

const day = 86_400_000;
const today = new Date(new Date().toISOString().slice(0, 10)).getTime();
const range = (from, to) => `from=${new Date(from).toISOString()}&to=${new Date(to).toISOString()}`;
const common = { presence: '/api/presence', settings: '/api/settings' };
const cabinet = (h) => ({
  ...common,
  appointments: `/api/appointments?hostId=${h}&${range(today - 3 * day, today + 4 * day)}`,
  visits: `/api/visits?hostId=${h}&${range(today, today + day)}`,
  summons: `/api/summons?hostId=${h}&${range(today, today + day)}`,
  notices: `/api/notices?hostId=${h}`,
  instructions: `/api/instructions?hostId=${h}`,
  folders: `/api/folders?hostId=${h}`,
  meetings: `/api/meetings?hostId=${h}`,
  audiences: `/api/audiences?hostId=${h}`,
  people: '/api/people',
});
const staff = {
  ...common,
  notices: '/api/notices/personal',
  summons: '/api/summons/mine',
  instructions: '/api/instructions/mine',
  meetings: '/api/meetings/mine',
  audiences: '/api/audiences/mine',
};
const kinds = [
  ['ministre', cabinet('minister')], ['secretariat', cabinet('minister')], ['secretariat', cabinet('minister')],
  ['sg', cabinet('sg')], ['secretariat.sg', cabinet('sg')], ['ecran', { wall: '/api/wall' }],
];

const live = [];
let messages = 0;
async function person(i) {
  const [who, lists] = kinds[i] ?? [`agent${i - kinds.length + 1}`, staff];
  const me = await call(null, 'POST', '/api/auth/token', { email: `${who}@demo.mr`, password: 'demo1234' });
  if (!me) return null;
  const p = { who, token: me.token, seen: new Map(), busy: new Set(), again: new Set() };
  // Like the app: one reading of a list at a time, once more if it changed meanwhile.
  p.read = async (topic) => {
    if (!lists[topic]) return;
    if (p.busy.has(topic)) { p.again.add(topic); return; }
    p.busy.add(topic);
    do { p.again.delete(topic); await call(p.token, 'GET', lists[topic]); } while (p.again.has(topic));
    p.busy.delete(topic);
  };
  const socket = new WebSocket(`${base.replace('http', 'ws')}/api/live`, { headers: { Authorization: `Bearer ${p.token}` } });
  p.socket = socket;
  await new Promise((done) => {
    socket.onmessage = async ({ data }) => {
      const m = JSON.parse(data);
      messages++;
      if (m.topic === 'ready') { await Promise.all(Object.keys(lists).map(p.read)); done(); return; }
      p.heard?.(m);
      p.read(m.topic);
    };
    socket.onclose = (e) => { if (!p.closing) problem(`live connection of ${who} closed ${e.code}`); done(); };
    socket.onerror = () => {};
  });
  return p;
}

/** A tablet whose network died without a word: connected, never reads. */
async function freeze(token) {
  const u = new URL(base);
  const s = net.connect({ host: u.hostname, port: u.port || 80 });
  s.on('error', () => {});
  s.write(`GET /api/live HTTP/1.1\r\nHost: ${u.host}\r\nAuthorization: Bearer ${token}\r\nUpgrade: websocket\r\n`
    + 'Connection: Upgrade\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\n\r\n');
  await new Promise((r) => s.once('data', r));
  s.pause();
  return s;
}

const report = (title) => {
  console.log(`\n${title}`);
  const all = [];
  const line = (name, t) => {
    t.sort((a, b) => a - b);
    const at = (q) => Math.round(t[Math.min(t.length - 1, Math.floor(t.length * q))]);
    console.log(`${name.padEnd(38)} ${String(t.length).padStart(6)}  half ${String(at(.5)).padStart(5)} ms   95% ${String(at(.95)).padStart(5)} ms   worst ${String(at(1)).padStart(5)} ms`);
  };
  for (const [name, t] of [...times].sort()) { all.push(...t); line(name, t); }
  line('ALL', all);
  times.clear();
  return all;
};

let start = performance.now();
const crowd = (await Promise.all(Array.from({ length: people }, (_, i) => person(i)))).filter(Boolean);
const rush = performance.now() - start;
report(`Everyone opens the app in the same second: ${crowd.length} ready after ${(rush / 1000).toFixed(1)} s`);

const by = (who) => crowd.find((p) => p.who === who);
const [desk, desk2] = crowd.filter((p) => p.who === 'secretariat');
const minister = by('ministre');
const ice = await Promise.all(Array.from({ length: frozen }, () => freeze(desk.token)));
const delays = [];
const until = Date.now() + seconds * 1000;
messages = 0;
let writes = 0;
const visit = { hostId: 'minister', visitorName: 'Visiteur', categoryId: 'citizen', urgent: false };
const work = [
  () => call(desk.token, 'POST', '/api/visits', visit),
  async () => { const v = await call(desk.token, 'POST', '/api/visits', visit); if (v) await call(desk.token, 'POST', `/api/visits/${v.id}/leave`); },
  () => call(desk.token, 'POST', '/api/appointments', { hostId: 'minister', visitorName: 'Rendez-vous', categoryId: 'citizen', kind: 'visit',
    start: new Date(today + day + 9 * 3_600_000).toISOString(), minutes: 30, urgent: false, speechWanted: false, onWall: false, version: 0 }),
  () => call(minister.token, 'POST', '/api/instructions', { hostId: 'minister', title: 'Instruction', priority: 'normal',
    toPersonIds: Array.from({ length: 20 }, () => `load-${1 + Math.floor(Math.random() * 500)}`).filter((x, i, a) => a.indexOf(x) === i) }),
  () => { const p = crowd[kinds.length + Math.floor(Math.random() * (crowd.length - kinds.length))];
    return call(p.token, 'PUT', '/api/presence/mine', { status: ['office', 'meeting', 'away'][writes % 3] }); },
];
const running = [];
while (Date.now() < until) {
  const at = performance.now();
  const first = writes % work.length === 0;
  if (first) desk2.heard = (m) => { if (m.topic === 'visits') { delays.push(performance.now() - at); desk2.heard = null; } };
  running.push(work[writes % work.length]());
  writes++;
  await wait(every);
}
await Promise.all(running);
await wait(1500);
const all = report(`${seconds} s of work: ${writes} changes, ${messages} live messages, ${frozen} frozen tablets`);
delays.sort((a, b) => a - b);
const late = Math.round(delays.at(-1) ?? NaN);
console.log(`\nFrom a tap on one screen to the news on another: half ${Math.round(delays[delays.length >> 1])} ms, worst ${late} ms (${delays.length})`);
for (const p of crowd) { p.closing = true; p.socket.close(); }
for (const s of ice) s.destroy();
for (const [p, n] of problems) console.log(`PROBLEM ${n} x ${p}`);
const slow = all[Math.floor(all.length * .95)];
const good = problems.size === 0 && slow < 500 && late < 1500 && crowd.length === people;
console.log(good ? '\nOK' : '\nNOT OK (wanted: no problem, 95% under 500 ms, news within 1500 ms)');
process.exit(good ? 0 : 1);
