import { ApiError, type Unsubscribe, type Watch } from '../api';
import type { AppUser, OfficeId } from '../models';

/** « This list changed », or « ready »: connected, so read everything again. */
export interface LiveEvent {
  topic: string;
  id?: string;
}
type Query = Record<string, string | number | boolean | Date | null | undefined>;
type Body = object;

interface Reading<T> {
  /** What someone without the right to read it sees. */
  empty: T;
  when?: (e: LiveEvent) => boolean;
  /** Also read again after this long. */
  every?: number;
}

const answerWithin = 20_000;
/** A 20 MB speech over a tired Wi-Fi. */
const uploadWithin = 180_000;

/** Fields the server writes as ISO 8601 dates; anything typed by a person stays text. */
const dates = new Set([
  'start',
  'from',
  'to',
  'at',
  'dueAt',
  'createdAt',
  'updatedAt',
  'arrivedAt',
  'admittedAt',
  'respondedAt',
  'requestedAt',
  'receivedAt',
  'decidedAt',
  'wantedAt',
  'broughtAt',
  'handedBackAt',
  'visaAt',
  'closedAt',
  'uploadedAt',
  'answeredAt',
  'endedAt',
  'enrolledAt',
  'lastSeen',
  'scheduledStart',
  'rescheduledFrom',
  'enrolmentCodeExpiresAt',
]);
export const revive = (key: string, value: unknown) =>
  dates.has(key) && typeof value === 'string'
    ? new Date(value)
    : key === 'preferred' && Array.isArray(value)
      ? value.map((v: string) => new Date(v))
      : value;

/**
 * The browser's link to the ministry's own server (server/README.md):
 * requests, and the live connection that says which lists changed.
 *
 * The session is a cookie no script can read. The server decides rights,
 * order, numbers, notices and the log; this side only says what was done.
 */
export class ServerLink {
  /** The signed-in person; set by the sign-in. */
  user: AppUser | null = null;

  private readonly live = new Set<(e: LiveEvent) => void>();
  private readonly ended = new Set<() => void>();
  private socket: WebSocket | null = null;
  private retry: ReturnType<typeof setTimeout> | undefined;
  private on = false;
  private failures = 0;
  /** Connected for the first time, or it takes too long: lists may be read. */
  private settled = Promise.resolve();
  private settle = () => {};

  onLive(fn: (e: LiveEvent) => void): Unsubscribe {
    this.live.add(fn);
    return () => this.live.delete(fn);
  }
  /** The server no longer knows this session. */
  onEnded(fn: () => void): Unsubscribe {
    this.ended.add(fn);
    return () => this.ended.delete(fn);
  }

  // ---- Requests ----------------------------------------------------------------

  get = <T>(path: string, query?: Query) => this.json<T>('GET', path, undefined, query);
  post = <T = void>(path: string, body: Body = {}, query?: Query) => this.json<T>('POST', path, body, query);
  put = <T = void>(path: string, body: Body, query?: Query) => this.json<T>('PUT', path, body, query);
  delete = (path: string) => this.json<void>('DELETE', path);

  /** Sends a file; the record that points to its address comes after. */
  async upload(kind: 'portrait' | 'visit' | 'folder' | 'speech' | 'voice', data: Blob, hostId?: string): Promise<string> {
    const form = new FormData();
    form.append('file', data, kind);
    const r = await this.send('POST', '/api/files', form, { kind, hostId }, uploadWithin);
    return ((await r.json()) as { url: string }).url;
  }
  file = async (address: string) => (await this.send('GET', address, undefined, undefined, uploadWithin)).blob();

  private async json<T>(method: string, path: string, body?: Body, query?: Query): Promise<T> {
    const r = await this.send(method, path, body && JSON.stringify(body), query);
    const text = await r.text();
    return (text ? JSON.parse(text, revive) : undefined) as T;
  }

  private async send(method: string, path: string, body?: BodyInit, query?: Query, within = answerWithin) {
    const asked = Object.entries(query ?? {}).filter(([, v]) => v !== undefined && v !== null);
    const search = new URLSearchParams(asked.map(([k, v]) => [k, v instanceof Date ? v.toISOString() : String(v)]));
    const once = async () => {
      const headers = new Headers({ Accept: 'application/json, */*' });
      if (typeof body === 'string') headers.set('Content-Type', 'application/json');
      // Proves the request comes from this page, not from another site.
      if (method !== 'GET') headers.set('X-XSRF-TOKEN', cookie('XSRF-TOKEN'));
      let r: Response;
      try {
        r = await fetch(asked.length ? `${path}?${search}` : path, {
          method,
          headers,
          body,
          credentials: 'same-origin',
          redirect: 'error',
          signal: AbortSignal.timeout(within),
        });
      } catch {
        throw new ApiError('network');
      }
      if (r.ok) return r;
      throw new ApiError(await codeOf(r));
    };
    try {
      return await once();
    } catch (e) {
      const code = codeIn(e);
      if (code === 'signed-out') this.lost();
      // The page's proof was replaced or had expired: nothing was done, ask for another.
      if (code !== 'csrf') throw e;
      await fetch('/api/auth/me', { credentials: 'same-origin' }).catch(() => {});
      return once();
    }
  }

  // ---- The live connection -----------------------------------------------------

  open(user: AppUser) {
    this.user = user;
    if (this.on) return;
    this.on = true;
    this.failures = 0;
    this.settled = new Promise((done) => {
      this.settle = done;
      setTimeout(done, 800);
    });
    addEventListener('online', this.again);
    addEventListener('offline', this.cut);
    this.connect();
  }

  close() {
    this.user = null;
    this.on = false;
    removeEventListener('online', this.again);
    removeEventListener('offline', this.cut);
    this.cut();
  }

  private lost() {
    if (!this.on) return;
    this.close();
    this.ended.forEach((fn) => fn());
  }

  private readonly cut = () => {
    clearTimeout(this.retry);
    const s = this.socket;
    this.socket = null;
    s?.close();
  };
  private readonly again = () => {
    this.cut();
    this.failures = 0;
    this.connect();
  };

  private connect() {
    const socket = new WebSocket(`${location.protocol === 'https:' ? 'wss' : 'ws'}://${location.host}/api/live`);
    this.socket = socket;
    socket.onmessage = (m) => {
      if (this.socket !== socket) return;
      this.failures = 0;
      const e = JSON.parse(String(m.data)) as LiveEvent;
      this.live.forEach((fn) => fn(e));
      if (e.topic === 'ready') this.settle();
    };
    socket.onclose = (e) => {
      if (this.socket !== socket) return;
      this.socket = null;
      if (e.code === 4401) return this.lost();
      this.failures++;
      // Refused, or no network? A refused session ends here.
      if (this.failures > 1) void this.get('/api/auth/me').catch(() => {});
      // 1, 2, 4… up to 15 seconds, and not every screen at the same instant
      // when the server comes back.
      const wait = Math.min(15_000, 1000 * 2 ** Math.min(this.failures, 4)) / 2;
      this.retry = setTimeout(() => this.on && this.connect(), wait + Math.random() * wait);
    };
  }

  /**
   * What [fetch] reads, now and again after each change of [topics]. Without
   * network the last value stays on screen.
   */
  watch<T>(topics: string[], fetch: () => Promise<T>, { empty, when, every }: Reading<T>): Watch<T> {
    return (next, fail) => {
      // The hall's screen reads its own board and the ministry's name, nothing else.
      if (this.user?.role === 'wallScreen' && !topics.some((t) => t === 'wall' || t === 'settings')) {
        queueMicrotask(() => next(empty));
        return () => {};
      }
      let open = true;
      let started = false;
      let reading = false;
      let stale = false;
      let shown = false;
      let retry: ReturnType<typeof setTimeout> | undefined;
      const show = (v: T) => {
        shown = true;
        next(v);
      };
      const read = async () => {
        // Changes that come while reading are read once, together, after.
        if (reading) {
          stale = true;
          return;
        }
        reading = true;
        clearTimeout(retry);
        do {
          stale = false;
          try {
            const value = await fetch();
            if (open) show(value);
          } catch (e) {
            if (!open) break;
            const code = codeIn(e);
            if (code === 'not-authorized' || code === 'not-found') show(empty);
            else if (code !== 'signed-out') {
              if (!shown) fail(e);
              retry = setTimeout(() => void read(), 5000);
            }
          }
        } while (stale && open);
        reading = false;
      };
      const stop = this.onLive((e) => {
        // What changed until now is in the first reading.
        if (!started) return;
        if (e.topic === 'ready' || (topics.includes(e.topic) && (when?.(e) ?? true))) void read();
      });
      const regular = every && setInterval(() => void read(), every);
      void this.settled.then(() => {
        started = true;
        if (open) void read();
      });
      return () => {
        open = false;
        stop();
        clearTimeout(retry);
        if (regular) clearInterval(regular);
      };
    };
  }
}

export const codeIn = (e: unknown) => (e instanceof ApiError ? e.code : '');

/** Someone else was faster: what was asked is done already, or no longer matters. */
export const isLate = (e: unknown) => ['wrong-state', 'not-found'].includes(codeIn(e));
export const unlessLate = (e: unknown) => {
  if (!isLate(e)) throw e;
};

function cookie(name: string) {
  const found = document.cookie.split('; ').find((c) => c.startsWith(`${name}=`));
  return found ? decodeURIComponent(found.slice(name.length + 1)) : '';
}

async function codeOf(r: Response): Promise<string> {
  try {
    const { code } = (await r.json()) as { code?: unknown };
    if (typeof code === 'string') return code;
  } catch {
    // Not from our server: the page of a proxy in front of it.
  }
  // The proxy answers while the server restarts.
  return r.status >= 502 && r.status <= 504 ? 'network' : 'failed';
}

/** A stored picture stays; a new one is sent first, and the record points to it. */
export async function stored(
  link: ServerLink,
  photo?: string | null,
  visitOf?: OfficeId,
  folderOf?: OfficeId,
): Promise<string | null> {
  if (!photo) return null;
  if (!photo.startsWith('data:')) return photo;
  const [head, body] = photo.split(',');
  const bytes = Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
  return link.upload(
    visitOf ? 'visit' : folderOf ? 'folder' : 'portrait',
    new Blob([bytes], { type: head.slice(5).split(';')[0] }),
    visitOf ?? folderOf,
  );
}
