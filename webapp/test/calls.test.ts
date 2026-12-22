import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { CallEngine } from '../src/app/calls';
import type { Api } from '../src/data/api';
import { clientApi } from '../src/data/clientApi';
import { demoStore, demoUsers } from '../src/data/demo';
import { callRings, lineOf } from '../src/data/lines';
import type { VoiceCall } from '../src/data/models';
import type { MemoryStore } from '../src/data/memory';
import { fakeMedia, type OpenMedia } from '../src/lib/callMedia';

vi.mock('../src/lib/sounds', () => ({ play: vi.fn() }));

const minister = demoUsers['ministre@demo.mr'];
const sg = demoUsers['sg@demo.mr'];
const secretary = demoUsers['secretariat@demo.mr'];
let store: MemoryStore;
const engines: CallEngine[] = [];
const settle = (ms = 0) => vi.advanceTimersByTimeAsync(ms);

/** One open page: its engine hears of every call, as the app's does. */
function page(user: typeof sg, media: OpenMedia = fakeMedia) {
  const api: Api = clientApi(store, () => user, async () => 'u', () => new Date());
  const engine = new CallEngine(api, user, media);
  api.calls(new Date(Date.now() - 1000))((all) => engine.notice(all), () => {});
  engines.push(engine);
  return engine;
}
const record = (id: string) =>
  new Promise<VoiceCall>((ok) => store.watchDoc('calls', id, (d) => ok(d as unknown as VoiceCall)));

beforeEach(() => {
  vi.useFakeTimers({ now: new Date(2026, 11, 21, 9, 20) });
  store = demoStore();
});
afterEach(() => {
  engines.splice(0).forEach((e) => e.dispose());
  vi.useRealTimers();
});

describe('a call between two offices', () => {
  it('rings, is answered, talks, and ends on both sides', async () => {
    const a = page(minister);
    const b = page(sg);
    await a.start(lineOf(sg), sg.displayName);
    await settle();
    expect(a.get()?.phase).toBe('dialing');
    expect(b.get()).toMatchObject({ phase: 'incoming', otherName: minister.displayName });
    await b.answer();
    await settle(700);
    expect([a.get()?.phase, b.get()?.phase]).toEqual(['live', 'live']);
    const id = a.get()!.call!.id;
    b.hangUp();
    await settle();
    expect(a.get()).toMatchObject({ phase: 'ended', endedAs: 'ended' });
    expect((await record(id)).status).toBe('ended');
    await settle(2000);
    expect([a.get(), b.get()]).toEqual([null, null]);
  });
  it('is missed when nobody answers', async () => {
    const a = page(minister);
    const b = page(sg);
    await a.start(lineOf(sg), sg.displayName);
    await settle();
    const id = a.get()!.call!.id;
    await settle(callRings);
    expect(b.get()).toMatchObject({ phase: 'ended', endedAs: 'missed' });
    expect((await record(id)).status).toBe('missed');
  });
  it('is refused by one tap, and says so to the caller', async () => {
    const a = page(minister);
    const b = page(sg);
    await a.start(lineOf(sg), sg.displayName);
    await settle();
    b.hangUp();
    await settle();
    expect(a.get()).toMatchObject({ phase: 'ended', endedAs: 'declined' });
  });
  it('tells a third caller that the line is busy, without ringing over the call', async () => {
    const a = page(minister);
    const b = page(sg);
    const c = page(secretary);
    await a.start(lineOf(sg), sg.displayName);
    await settle();
    await b.answer();
    await settle(700);
    await c.start(lineOf(sg), sg.displayName);
    await settle();
    expect(c.get()).toMatchObject({ phase: 'ended', endedAs: 'busy' });
    expect(b.get()).toMatchObject({ phase: 'live', otherName: minister.displayName });
  });
  it('goes to the first device that answers; the other stops ringing', async () => {
    const a = page(minister);
    const one = page(sg);
    const two = page(sg);
    await a.start(lineOf(sg), sg.displayName);
    await settle();
    await one.answer();
    await settle(700);
    expect(one.get()?.phase).toBe('live');
    expect(two.get()).toMatchObject({ phase: 'ended' });
    expect(a.get()?.phase).toBe('live');
  });
  it('says that the microphone was refused, and writes no call', async () => {
    vi.spyOn(console, 'warn').mockImplementation(() => {});
    const refused: OpenMedia = (e) => ({
      ...fakeMedia(e),
      offer: async () => {
        throw new DOMException('no', 'NotAllowedError');
      },
    });
    const a = page(minister, refused);
    const b = page(sg);
    await a.start(lineOf(sg), sg.displayName);
    await settle();
    expect(a.get()).toMatchObject({ phase: 'ended', failed: true });
    expect(b.get()).toBeNull();
  });
});
