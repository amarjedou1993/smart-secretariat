import { beforeEach, describe, expect, it } from 'vitest';
import type { Api, Watch } from '../src/data/api';
import { clientApi } from '../src/data/clientApi';
import { demoStore, demoUsers } from '../src/data/demo';
import { type AppUser, defaultSettings } from '../src/data/models';
import { builtInProtocolDays, nextDate, protocolOn } from '../src/data/protocol';
import { wallBoard, wallCallFor } from '../src/data/wall';
import { addDays, gregorianOf, hijriOf } from '../src/lib/time';

const now = new Date(2026, 11, 21, 9, 20);
let me: AppUser;
let api: Api;
const as = (mail: string) => (me = demoUsers[`${mail}@demo.mr`]);
const get = <T>(watch: Watch<T>) =>
  new Promise<T>((ok, fail) => {
    let stop = () => {};
    stop = watch((v) => {
      ok(v);
      queueMicrotask(() => stop());
    }, fail);
  });
const person = async (id: string) => (await get(api.allPeople())).find((p) => p.id === id)!;

beforeEach(() => {
  as('ministre');
  api = clientApi(demoStore(now), () => me, async () => 'u-new', () => now);
});

describe('between an office and its people', () => {
  it('a summons is answered, then arrives', async () => {
    await api.summon('minister', await person('p-sb'), 'immediate', '  Dossier Ouadane ');
    const sent = async () => (await get(api.summons(now))).find((s) => s.note === 'Dossier Ouadane')!;
    as('directeur');
    await api.answerSummon(await sent(), 'delayed', 10);
    expect(await sent()).toMatchObject({ status: 'delayed', etaMinutes: 10, fromName: 'Monsieur le Ministre' });
    await api.summonArrived(await sent());
    expect((await sent()).status).toBe('arrived');
  });
  it('one instruction to two people is followed person by person', async () => {
    const to = [await person('p-sb'), await person('p-ma')];
    const ids = await api.sendInstruction('minister', { to, title: ' Bilan ', details: '', priority: 'normal', dueAt: null });
    expect(ids).toHaveLength(2);
    const mine = async (id: string) => (await get(api.myInstructions(id))).find((i) => ids.includes(i.id))!;
    await api.reportInstruction(await mine('p-sb'), 'done', 'Fait');
    expect(await mine('p-sb')).toMatchObject({ title: 'Bilan', status: 'done', progressNote: 'Fait' });
    expect((await mine('p-ma')).status).toBe('sent');
    await api.sendBackInstruction(await mine('p-sb'), 'À compléter');
    expect(await mine('p-sb')).toMatchObject({ status: 'inProgress', reviewNote: 'À compléter' });
  });
  it('an edited meeting keeps the answers of those still invited', async () => {
    const [a, b, c] = [await person('p-sb'), await person('p-ma'), await person('p-ml')];
    const draft = { title: 'Festival', agenda: '', location: '', start: addDays(now, 1), minutes: 60, invitees: [a, b], organIds: [], guests: [] };
    await api.saveMeeting('minister', draft);
    const meeting = async () => (await get(api.meetings('minister'))).find((m) => m.title.startsWith('Festival'))!;
    as('directeur');
    await api.answerMeeting(await meeting(), 'represented', 'Mon adjoint');
    as('ministre');
    await api.saveMeeting('minister', { ...draft, title: 'Festival 2027', invitees: [a, c] }, await meeting());
    expect((await meeting()).invitees).toMatchObject([
      { personId: a.id, response: 'represented', delegate: 'Mon adjoint' },
      { personId: c.id, response: 'pending' },
    ]);
  });
  it('a decision can leave as an instruction', async () => {
    const [m] = await get(api.meetings('minister'));
    const p = await person('p-sb');
    await api.addDecision(m, { text: 'Publier le programme', person: p, dueAt: null, asInstruction: true });
    const d = (await get(api.meetings('minister'))).find((x) => x.id === m.id)!.decisions!.at(-1)!;
    const sent = (await get(api.myInstructions(p.id))).find((i) => i.id === d.instructionId);
    expect(sent).toMatchObject({ title: 'Publier le programme', details: m.title });
  });
  it('a photo changes only once it is approved', async () => {
    const p = await person('p-sb');
    await api.submitPhoto(p, 'data:image/jpeg;base64,AAAA');
    expect((await person('p-sb')).photoUrl).toBe(p.photoUrl);
    await api.approvePhoto((await get(api.photoRequests())).find((r) => r.id === p.id)!);
    expect((await person('p-sb')).photoUrl).toBe('data:image/jpeg;base64,AAAA');
    expect((await get(api.photoRequests())).some((r) => r.id === p.id)).toBe(false);
  });
});

describe('protocol calendar', () => {
  it('goes to the Hijri calendar and back, every day of two years', () => {
    for (let i = 0; i < 730; i++) {
      const day = addDays(new Date(2026, 0, 1), i);
      const h = hijriOf(day);
      expect(gregorianOf(h.year, h.month, h.day).toDateString()).toBe(day.toDateString());
    }
  });
  it('marks every built-in day on its next date, today included', () => {
    for (const d of builtInProtocolDays) {
      const next = nextDate(d, now, 0);
      expect(next.getTime()).toBeGreaterThanOrEqual(new Date(2026, 11, 21).getTime());
      // The 30th of a short lunar month is marked on its 29th.
      if (!d.hijri || d.day < 30) expect(protocolOn(next, defaultSettings).map((e) => e.day.id)).toContain(d.id);
    }
  });
  it('is silent once the module is off', () => {
    const day = nextDate(builtInProtocolDays[0], now, 0);
    expect(protocolOn(day, { ...defaultSettings, modulesOff: ['protocol'] })).toEqual([]);
  });
});

describe("the hall's screen", () => {
  it('names no visitor, and only the events chosen for it', async () => {
    const visits = await get(api.visits('minister', now));
    const agenda = await get(api.appointments('minister', now, addDays(now, 1)));
    const board = wallBoard(now, [{ office: 'minister', visits, agenda }]);
    const waiting = visits.filter((v) => v.status === 'waiting');
    expect(board.next[0].tickets).toHaveLength(waiting.length);
    const calls = JSON.stringify([board.call, board.next]);
    for (const v of visits) expect(calls).not.toContain(v.visitorName);
    expect(board.programme.length).toBeGreaterThan(0);
    expect(board.programme.every((a) => a.onWall)).toBe(true);
  });
  it('calls an admitted visitor for a few minutes', async () => {
    const all = () => get(api.visits('minister', now));
    const next = (await all()).filter((v) => v.status === 'waiting')[0];
    await api.admit(next);
    const at = async (ms: number) =>
      wallBoard(new Date(now.getTime() + ms), [{ office: 'minister', visits: await all(), agenda: [] }]).call;
    expect((await at(1000))?.id).toBe(next.id);
    expect(await at(wallCallFor)).toBeNull();
  });
});
