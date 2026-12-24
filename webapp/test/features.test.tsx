import { act, fireEvent, render, screen, within } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { App } from '../src/app/App';
import { pagesOf } from '../src/app/pages';
import type { Api, Watch } from '../src/data/api';
import { clientApi } from '../src/data/clientApi';
import { demoApi, demoAuth, demoPassword, demoStore, demoUsers } from '../src/data/demo';
import { type AppUser, defaultSounds, type Instruction, recordingsOf, type SharedEvent } from '../src/data/models';
import { fakeMedia } from '../src/lib/callMedia';
import { addDays, startOfDay } from '../src/lib/time';

let taken = 0;
vi.mock('../src/lib/recorder', async (original) => ({
  ...(await original<object>()),
  record: async () => ({
    level: () => 0.5,
    cancel: () => {},
    stop: async () => ({ data: new Uint8Array(16), mime: 'audio/mp4', seconds: ++taken }),
  }),
}));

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
  api = clientApi(
    demoStore(now),
    () => me,
    async () => 'u-new',
    () => now,
  );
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
    await expect(api.sendSpeech(e, { data: pdf(api.maxFileBytes + 1), name: 'a.pdf', urgent: false })).rejects.toMatchObject({
      code: 'too-large',
    });
    await expect(api.sendSpeech(e, { data: new Uint8Array(20), name: 'a.pdf', urgent: false })).rejects.toMatchObject({
      code: 'not-pdf',
    });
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
      {
        hostId: 'minister',
        visitorName: 'Visite du musée',
        organisation: '',
        categoryId: '',
        subject: '',
        location: 'Musée national',
        start,
        minutes: 60,
        onWall: false,
        kind: 'mission',
        urgent: true,
        speechWanted: false,
        notes: 'Cortège',
      },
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
  it('several recordings serve every recipient, in order, and need no title', async () => {
    as('ministre');
    const to = (await get(api.people())).filter((p) => p.id === 'p-sb' || p.id === 'p-ma');
    const voices = [64, 32].map((size) => ({ data: new Uint8Array(size), mime: 'audio/mp4', seconds: size / 8 }));
    const ids = await api.sendInstruction('minister', { to, title: '', details: '', priority: 'urgent', dueAt: null, voices });
    const sent = (await get(api.instructions('minister'))).filter((i) => ids.includes(i.id));
    expect(sent).toHaveLength(2);
    expect(sent[0].recordings).toEqual(sent[1].recordings);
    expect(recordingsOf(sent[0]).map((r) => r.seconds)).toEqual([8, 4]);
    expect((await api.readFile(recordingsOf(sent[0])[1].file)).size).toBe(32);
  });
  it('an instruction sent with one recording is still heard', () => {
    const old = { voice: 'files/a', voiceSeconds: 7 } as Instruction;
    expect(recordingsOf(old)).toEqual([{ file: 'files/a', seconds: 7 }]);
    expect(recordingsOf({ ...old, voice: null })).toEqual([]);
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
  it('what is swiped away is gone for that person only, and comes back when it changes', async () => {
    as('admin');
    await api.saveSounds('u-admin', { ...defaultSounds, vip: 'silent' });
    await api.clear('u-admin', { call_a: 5, notice_b: 7 });
    await api.clear('u-admin', { call_a: 0 });
    expect(await get(api.cleared('u-admin'))).toEqual({ call_a: 0, notice_b: 7 });
    expect(await get(api.cleared('u-sec'))).toEqual({});
    // One choice does not erase the other.
    expect((await get(api.sounds('u-admin'))).vip).toBe('silent');
    await api.saveSounds('u-admin', { ...defaultSounds });
    expect((await get(api.sounds('u-admin'))).vip).toBe(defaultSounds.vip);
    expect((await get(api.cleared('u-admin'))).notice_b).toBe(7);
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
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Faire venir : Secrétariat' })));
    const cancel = screen.getByRole('button', { name: "Annuler l'appel · Secrétariat" });
    await act(async () => fireEvent.click(cancel));
    expect(screen.getByRole('button', { name: 'Faire venir : Secrétariat' })).toBeTruthy();
  });
  it('an alert goes with its button or the Delete key, comes back with « Rétablir », and all go at once', async () => {
    await enter('secretariat');
    await act(async () => fireEvent.click(screen.getByRole('button', { name: /^Alertes/ })));
    const panel = () => screen.getByRole('dialog', { name: 'Alertes' });
    const rows = () => within(panel()).queryAllByRole('listitem').length;
    const all = rows();
    expect(all).toBeGreaterThan(2);
    await act(async () => fireEvent.click(within(panel()).getAllByRole('button', { name: 'Supprimer' })[0]));
    await act(async () => fireEvent.keyDown(within(panel()).getAllByRole('listitem')[0], { key: 'Delete' }));
    expect(rows()).toBe(all - 2);
    const undo = screen.getByRole('button', { name: 'Rétablir' });
    fireEvent.pointerDown(undo);
    await act(async () => fireEvent.click(undo));
    expect(rows()).toBe(all - 1);
    await act(async () => fireEvent.click(within(panel()).getByRole('button', { name: 'Tout supprimer' })));
    expect(rows()).toBe(0);
  });
  it('a swipe opens the red button, a long one removes the row', async () => {
    await enter('secretariat', '/calls');
    const rows = () => [...document.querySelectorAll<HTMLElement>('.call-row')];
    const n = rows().length;
    expect(n).toBeGreaterThan(0);
    const swipe = async (by: number) => {
      const row = rows()[0];
      Object.defineProperty(row, 'offsetWidth', { value: 300, configurable: true });
      const at = (x: number) => ({ clientX: x, clientY: 10, isPrimary: true, button: 0, pointerId: 1 });
      await act(async () => {
        fireEvent.pointerDown(row, at(290));
        for (let k = 1; k <= 5; k++) fireEvent.pointerMove(row, at(290 - (by * k) / 5));
        await new Promise((ok) => setTimeout(ok, 60));
        fireEvent.pointerUp(row, at(290 - by));
      });
    };
    await swipe(70);
    expect(rows()[0].hasAttribute('data-open')).toBe(true);
    await act(async () => {
      fireEvent.pointerDown(rows()[0], { isPrimary: true, button: 0 });
      fireEvent.pointerUp(rows()[0]);
      fireEvent.click(rows()[0]);
    });
    expect(rows()[0].hasAttribute('data-open')).toBe(false);
    expect(rows().length).toBe(n);
    await swipe(220);
    expect(rows().length).toBe(n - 1);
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
  it('dictates in several parts: each is heard again, deleted or brought back', async () => {
    taken = 0;
    const heard: string[] = [];
    URL.createObjectURL = () => `blob:${heard.length}`;
    URL.revokeObjectURL = () => {};
    const play = vi.spyOn(HTMLMediaElement.prototype, 'play').mockImplementation(async () => void heard.push('play'));
    const pause = vi.spyOn(HTMLMediaElement.prototype, 'pause').mockImplementation(() => void heard.push('pause'));
    // Early in the day: ten minutes before a meeting the reminder rings too.
    vi.useFakeTimers({ toFake: ['Date'] });
    try {
      vi.setSystemTime(new Date().setHours(6, 0, 0, 0));
      await enter('ministre');
      const tap = (name: string | RegExp) => act(async () => fireEvent.click(screen.getByRole('button', { name })));
      const bars = () => screen.queryAllByRole('button', { name: /Écouter|Pause/ }).map((b) => b.getAttribute('aria-label'));
      await tap(/^Instruction vocale/);
      // The microphone waits to be touched.
      expect(screen.queryByRole('button', { name: 'Arrêter' })).toBeNull();
      await tap(/^Dicter l'instruction/);
      await tap('Arrêter');
      for (let i = 0; i < 2; i++) {
        await tap('Ajouter un enregistrement');
        await tap('Arrêter');
      }
      expect(bars()).toEqual([1, 2, 3].map((n) => `Enregistrement ${n}, Écouter, 0:0${n}`));
      await tap(/^Enregistrement 1, Écouter/);
      await tap(/^Enregistrement 2, Écouter/);
      expect(heard).toEqual(['play', 'pause', 'play']);
      expect(bars()[0]).toContain('Écouter');
      expect(bars()[1]).toContain('Pause');
      await tap("Effacer l'enregistrement (2)");
      expect(bars()).toEqual(['Enregistrement 1, Écouter, 0:01', 'Enregistrement 2, Écouter, 0:03']);
      await tap('Rétablir');
      expect(bars()[1]).toBe('Enregistrement 2, Écouter, 0:02');
    } finally {
      play.mockRestore();
      pause.mockRestore();
      vi.useRealTimers();
    }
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
