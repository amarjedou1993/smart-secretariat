import { act, fireEvent, render, screen, within } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { App } from '../src/app/App';
import { pagesOf } from '../src/app/pages';
import type { Api, Watch } from '../src/data/api';
import { clientApi } from '../src/data/clientApi';
import { demoApi, demoAuth, demoPassword, demoStore, demoUsers } from '../src/data/demo';
import { type AppUser, defaultSounds, type SharedEvent } from '../src/data/models';
import { fakeMedia } from '../src/lib/callMedia';
import { addDays, startOfDay } from '../src/lib/time';

const now = new Date(2026, 11, 21, 9, 20);
let me: AppUser;
let api: Api;
const as = (mail: string) => (me = demoUsers[`${mail}@demo.mr`]);
const get = <T,>(watch: Watch<T>) =>
  new Promise<T>((ok, fail) => {
    let stop = () => {};
    stop = watch((v) => {
      ok(v);
      queueMicrotask(() => stop());
    }, fail);
  });
const pdf = (size = 40) => {
  const data = new Uint8Array(size);
  data.set(new TextEncoder().encode('%PDF-1.4'));
  return data;
};
const calendar = async (grants: Parameters<Api['sharedCalendar']>[3]) =>
  get(api.sharedCalendar('minister', startOfDay(now), 21, grants));

beforeEach(() => {
  as('secretariat');
  api = clientApi(demoStore(now), () => me, async () => 'u-new', () => now);
});

describe('speeches', () => {
  const waiting = async () =>
    (await calendar(['speeches:minister'])).find((e) => e.speechWanted && e.title?.startsWith('Accueil'))!;
  const versions = async (e: SharedEvent) =>
    (await get(api.speeches('minister'))).filter((s) => s.appointmentId === e.id).sort((a, b) => b.number - a.number);

  it('each version keeps its number, and the office is told', async () => {
    as('discours');
    const e = await waiting();
    await api.sendSpeech(e, { data: pdf(), name: 'Allocution.pdf', urgent: false });
    await api.sendSpeech(e, { data: pdf(80), name: 'Allocution 2.pdf', urgent: true });
    const [second, first] = await versions(e);
    expect([first.number, second.number]).toEqual([1, 2]);
    expect((await api.readFile(second.file)).size).toBe(80);
    const notices = await get(api.notices('minister'));
    expect(notices.filter((n) => n.kind === 'speechAdded' && n.visitorName === e.title).map((n) => !!n.urgent)).toContain(true);
    await api.removeSpeech(second);
    expect((await versions(e)).map((s) => s.number)).toEqual([1]);
  });
  it('refuses what is too heavy or not a PDF before anything is stored', async () => {
    as('discours');
    const e = await waiting();
    await expect(api.sendSpeech(e, { data: pdf(api.maxFileBytes + 1), name: 'a.pdf', urgent: false })).rejects.toMatchObject({ code: 'too-large' });
    await expect(api.sendSpeech(e, { data: new Uint8Array(20), name: 'a.pdf', urgent: false })).rejects.toMatchObject({ code: 'not-pdf' });
    expect(await versions(e)).toEqual([]);
  });
});

describe('the shared calendar', () => {
  it('shows whom the Minister receives as « Occupé », without a name', async () => {
    as('protocole');
    const all = await calendar(['protocol:minister']);
    const taken = all.filter((e) => e.title === undefined);
    expect(taken.length).toBeGreaterThan(0);
    for (const e of taken) expect(Object.keys(e).sort()).toEqual(['hostId', 'id', 'minutes', 'start']);
    expect(all.filter((e) => e.title).every((e) => e.kind && e.kind !== 'visit')).toBe(true);
  });
  it('lets protocol change only what they added themselves', async () => {
    as('protocole');
    const start = addDays(now, 3);
    await api.createAppointments(
      { hostId: 'minister', visitorName: 'Visite du musée', organisation: '', categoryId: '', subject: '', location: 'Musée national', start, minutes: 60, onWall: false, kind: 'mission', urgent: true, speechWanted: false, notes: 'Cortège' },
      [start],
    );
    const all = await calendar(['protocol:minister']);
    expect(all.find((e) => e.title === 'Visite du musée')).toMatchObject({ editable: true, urgent: true, notes: 'Cortège' });
    expect(all.filter((e) => e.editable && e.title !== 'Visite du musée').every((e) => e.title)).toBe(true);
  });
});

describe('« Faire venir »', () => {
  it('calls the desk itself, and only the desk of that office hears it', async () => {
    as('ministre');
    await api.callIn('minister', null, 'Secrétariat du Ministre');
    const s = (await get(api.summons(now))).find((x) => x.toDesk)!;
    expect(s).toMatchObject({ status: 'sent', toPersonId: '', hostId: 'minister' });
    const { isSummonFor } = await import('../src/data/events');
    expect(isSummonFor(s, demoUsers['secretariat@demo.mr'])).toBe(true);
    expect(isSummonFor(s, demoUsers['secretariat.sg@demo.mr'])).toBe(false);
    expect(isSummonFor(s, demoUsers['ecran@demo.mr'])).toBe(false);
  });
});

describe('voice instructions, permissions and sounds', () => {
  it('one recording serves every recipient, and needs no title', async () => {
    as('ministre');
    const to = (await get(api.people())).filter((p) => p.id === 'p-sb' || p.id === 'p-ma');
    const voice = { data: new Uint8Array(64), mime: 'audio/mp4', seconds: 7 };
    const ids = await api.sendInstruction('minister', { to, title: '', details: '', priority: 'urgent', dueAt: null, voice });
    const sent = (await get(api.instructions('minister'))).filter((i) => ids.includes(i.id));
    expect(sent).toHaveLength(2);
    expect(new Set(sent.map((i) => i.voice)).size).toBe(1);
    expect(sent[0].voiceSeconds).toBe(7);
    expect((await api.readFile(sent[0].voice!)).size).toBe(64);
  });
  it('permissions are saved by office, sounds by person', async () => {
    as('admin');
    const p = (await get(api.people())).find((x) => x.id === 'p-km')!;
    await api.saveGrants(p, ['speeches:sg']);
    expect(await get(api.myGrants('p-km'))).toEqual(['speeches:sg']);
    await api.saveSounds('u-admin', { ...defaultSounds, vip: 'silent' });
    expect((await get(api.sounds('u-admin'))).vip).toBe('silent');
    expect((await get(api.sounds('u-sec'))).vip).toBe(defaultSounds.vip);
  });
  it('the menu follows what someone was entrusted with', () => {
    const paths = (rights: Parameters<typeof pagesOf>[2]) =>
      pagesOf(demoUsers['protocole@demo.mr'], () => true, rights).map((p) => p.path);
    expect(paths({ adds: [], reads: [], sends: [] })).toEqual(['/']);
    expect(paths({ adds: ['minister'], reads: ['minister'], sends: [] })).toEqual(['/', '/programme', '/speeches']);
  });
});

describe('on screen', () => {
  async function enter(mail: string, path = '/') {
    history.replaceState(null, '', path);
    const auth = demoAuth();
    render(<App media={fakeMedia} auth={auth} openApi={demoApi()} />);
    await act(async () => auth.signIn(`${mail}@demo.mr`, demoPassword));
    await act(async () => {});
  }
  it('one tap calls the secretariat, another takes it back', async () => {
    await enter('ministre');
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Faire venir : Votre secrétariat' })));
    const cancel = screen.getByRole('button', { name: "Annuler l'appel · Votre secrétariat" });
    await act(async () => fireEvent.click(cancel));
    expect(screen.getByRole('button', { name: 'Faire venir : Votre secrétariat' })).toBeTruthy();
  });
  it('protocol opens their programme by address, and nobody else does', async () => {
    await enter('protocole', '/programme');
    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Programme du Ministre');
    fireEvent.click(screen.getByRole('button', { name: 'Ajouter un événement' }));
    const form = screen.getByRole('dialog');
    expect(within(form).queryByRole('radio', { name: 'Visite' })).toBeNull();
    fireEvent.click(within(form).getByRole('button', { name: 'Enregistrer' }));
    expect(within(form).getByText("Indiquez le titre de l'événement")).toBeTruthy();
  });
  it('a director without permission is sent home', async () => {
    await enter('directeur', '/speeches');
    expect(location.pathname).toBe('/');
  });
  it('the reminder comes ten minutes before, and « Compris » closes it', async () => {
    vi.useFakeTimers({ toFake: ['Date', 'setTimeout', 'clearTimeout', 'setInterval', 'clearInterval'] });
    try {
      const day = new Date();
      // The demo's programme has a visit at 11:30.
      vi.setSystemTime(new Date(day.getFullYear(), day.getMonth(), day.getDate(), 11, 18, 50));
      await enter('ministre');
      expect(screen.queryByRole('button', { name: 'Compris' })).toBeNull();
      await act(async () => vi.advanceTimersByTime(75_000));
      expect(screen.getByText('Dans 10 min')).toBeTruthy();
      await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Compris', hidden: true })));
      expect(screen.queryByText('Dans 10 min')).toBeNull();
    } finally {
      vi.useRealTimers();
    }
  });
});
