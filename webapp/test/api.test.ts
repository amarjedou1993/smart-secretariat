import { beforeEach, describe, expect, it } from 'vitest';
import type { Api, Watch } from '../src/data/api';
import { clientApi } from '../src/data/clientApi';
import { demoStore, demoUsers } from '../src/data/demo';
import type { AppUser } from '../src/data/models';

const now = new Date(2026, 11, 21, 9, 20);
let me: AppUser | null;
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
const waiting = async () => (await get(api.visits('minister', now))).filter((v) => v.status === 'waiting');

beforeEach(() => {
  as('secretariat');
  api = clientApi(
    demoStore(now),
    () => me,
    async () => 'u-new',
    () => now,
  );
});

describe('commands', () => {
  it('refuses to write for nobody', async () => {
    const [v] = await waiting();
    me = null;
    await expect(api.admit(v).then(() => api.logFolder('minister', {} as never))).rejects.toThrow();
  });
  it('registers a diplomat ahead of the citizens', async () => {
    const before = await waiting();
    await api.registerVisit('minister', { visitorName: '  Test  ', categoryId: 'diplomat' });
    const list = await waiting();
    expect(list).toHaveLength(before.length + 1);
    expect(list[0].visitorName).toBe('Test');
  });
  it('moves a visitor, lets them in, ends the audience', async () => {
    const list = await waiting();
    await api.moveVisit(list, list[2], 0);
    const moved = await waiting();
    expect(moved[0].id).toBe(list[2].id);
    await api.admit(moved[0]);
    expect(await waiting()).toHaveLength(list.length - 1);
    const inside = (await get(api.visits('minister', now))).find((v) => v.status === 'withHost')!;
    await api.finish(inside);
    expect((await get(api.visits('minister', now))).find((v) => v.id === inside.id)?.status).toBe('done');
  });
  it('tells the Minister when the secretariat moves an appointment', async () => {
    const [a] = await get(api.appointments('minister', now, new Date(2026, 11, 22)));
    await api.reschedule(a, new Date(2026, 11, 21, 16));
    const [n] = await get(api.notices('minister'));
    expect(n).toMatchObject({ kind: 'rescheduled', visitorName: a.visitorName, read: false });
  });
  it('turns an accepted audience into an appointment', async () => {
    const r = (await get(api.audiences('minister'))).find((x) => x.status === 'pending' && x.kind !== 'meeting')!;
    await api.acceptAudience(r, r.preferred[0], 'Bien reçu');
    const day = new Date(r.preferred[0]);
    day.setHours(0, 0);
    const list = await get(api.appointments('minister', day, new Date(day.getTime() + 86_400_000)));
    expect(list.find((a) => a.audienceId === r.id)?.visitorName).toBe(r.fromName);
  });
  it('signs a folder, and can take it back', async () => {
    const f = (await get(api.folders('minister'))).find((x) => x.status === 'waiting')!;
    const read = async () => (await get(api.folders('minister'))).find((x) => x.id === f.id)!;
    await api.signFolder(f);
    expect((await read()).status).toBe('signed');
    await api.reopenFolder(await read());
    expect((await read()).status).toBe('waiting');
  });
  it('sends the SG’s approved folder on to the Minister', async () => {
    as('sg');
    const f = (await get(api.folders('sg'))).find((x) => x.status === 'waiting' && x.hostId === 'sg');
    if (!f) throw new Error('The demo needs a folder on the SG’s desk');
    await api.visaFolder(f);
    expect((await get(api.folders('minister'))).find((x) => x.id === f.id)?.visaBy).toBe(me!.displayName);
  });
  it('changes the rest of a series, each at its own time', async () => {
    const days = [20, 23, 30].map((d, i) => new Date(2026, 11, d, 16 + i));
    const draft = { hostId: 'minister' as const, visitorName: 'Suite', categoryId: 'official', start: days[0], minutes: 30 };
    await api.createAppointments(draft, days);
    const all = async () =>
      (await get(api.appointments('minister', new Date(2026, 11, 1), new Date(2027, 0, 5)))).filter((a) => a.seriesId === id);
    const id = (await get(api.appointments('minister', new Date(2026, 11, 1), new Date(2027, 0, 5)))).find(
      (a) => a.visitorName === 'Suite',
    )!.seriesId;
    const second = (await all())[1];
    const later = new Date(2026, 11, 23, 9);
    await api.editAppointment(second, { ...draft, visitorName: 'Autre', minutes: 45, start: later }, true);
    const now = await all();
    expect(now.map((a) => a.visitorName).sort()).toEqual(['Autre', 'Autre', 'Suite']);
    expect(now.find((a) => a.id === second.id)?.start).toEqual(later);
    expect(now.find((a) => a.start.getDate() === 30)).toMatchObject({ start: days[2], minutes: 45, rescheduledFrom: null });
    await api.editAppointment(now.find((a) => a.id === second.id)!, { ...draft, visitorName: 'Seul', start: later });
    expect((await all()).filter((a) => a.visitorName === 'Seul')).toHaveLength(1);
  });
  it('keeps a VIP’s photo and who comes with them', async () => {
    as('secretariat');
    const delegation = [{ name: 'Awa Diop', title: 'Conseillère' }];
    const photo = 'data:image/jpeg;base64,AA==';
    await api.registerVisit('minister', { visitorName: 'Hôte', categoryId: 'vip', photo, delegation });
    await api.registerVisit('minister', { visitorName: 'Simple', categoryId: 'citizen', photo: null, delegation: [] });
    const day = await get(api.visits('minister', now));
    expect(day.find((v) => v.visitorName === 'Hôte')).toMatchObject({ photo, delegation });
    expect(day.find((v) => v.visitorName === 'Simple')).not.toHaveProperty('photo');
  });
  it('cancels the rest of a series, not what is past', async () => {
    const days = [20, 23, 30].map((d) => new Date(2026, 11, d, 18));
    await api.createAppointments(
      { hostId: 'minister', visitorName: 'Série', categoryId: 'official', start: days[0], minutes: 30 },
      days,
    );
    const all = async () =>
      (await get(api.appointments('minister', new Date(2026, 11, 1), new Date(2027, 0, 5)))).filter(
        (a) => a.visitorName === 'Série',
      );
    await api.cancelAppointment((await all())[1], true);
    expect((await all()).map((a) => a.status)).toEqual(['scheduled', 'cancelled', 'cancelled']);
  });
});
