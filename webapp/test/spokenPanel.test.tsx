import { act, fireEvent, render, screen, within } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { App } from '../src/app/App';
import { demoApi, demoAuth, demoPassword, demoStore, demoUsers } from '../src/data/demo';
import { fakeMedia } from '../src/lib/callMedia';

/** A browser's speech service one can speak for. */
class Service extends EventTarget {
  static open: Service | null = null;
  aborted = false;
  start() {
    Service.open = this;
  }
  stop() {}
  abort() {
    this.aborted = true;
  }
  hears(...said: string[]) {
    const results = [
      Object.assign(
        said.map((transcript) => ({ transcript })),
        { isFinal: true },
      ),
    ];
    this.dispatchEvent(Object.assign(new Event('result'), { results }));
    this.dispatchEvent(new Event('end'));
  }
  fails(error: string) {
    this.dispatchEvent(Object.assign(new Event('error'), { error }));
    this.dispatchEvent(new Event('end'));
  }
}
const wait = (ms: number) => act(() => vi.advanceTimersByTimeAsync(ms));

async function signIn(mail: string) {
  const auth = demoAuth();
  render(
    <App
      auth={auth}
      openApi={demoApi(demoStore(new Date()))}
      media={fakeMedia}
      demo={{ password: demoPassword, users: demoUsers }}
    />,
  );
  await act(() => auth.signIn(`${mail}@demo.mr`, demoPassword));
  await wait(400);
}
async function speak(...said: string[]) {
  fireEvent.click(screen.getByRole('button', { name: 'Parler' }));
  await wait(20);
  act(() => Service.open!.hears(...said));
  await wait(20);
}

beforeEach(() => {
  vi.useFakeTimers({ now: new Date(2026, 11, 21, 9, 20) });
  vi.stubGlobal('SpeechRecognition', Service);
  history.replaceState({}, '', '/');
});
afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

describe('the spoken button', () => {
  it('is for the Minister and the SG only', async () => {
    await signIn('secretariat');
    expect(screen.queryByRole('button', { name: 'Parler' })).toBeNull();
  });
  it('lets the visitor in after three seconds, not before', async () => {
    await signIn('ministre');
    await speak('Fais entrer le visiteur');
    const panel = within(screen.getByRole('dialog'));
    expect(panel.getByRole('heading', { name: 'Brahim Ould Mbarek' })).toBeTruthy();
    await wait(2500);
    expect(screen.queryByText(/Le secrétariat fait entrer/)).toBeNull();
    await wait(800);
    expect(screen.getByText('Le secrétariat fait entrer Brahim Ould Mbarek')).toBeTruthy();
    await wait(2500);
    expect(screen.queryByRole('dialog')).toBeNull();
    // It was really done: nobody is received twice.
    await speak('L’audience est terminée');
    expect(within(screen.getByRole('dialog')).getByRole('heading', { name: 'Brahim Ould Mbarek' })).toBeTruthy();
  });
  it('does nothing once cancelled', async () => {
    await signIn('ministre');
    await speak('Fais entrer le visiteur');
    fireEvent.click(screen.getByRole('button', { name: 'Annuler' }));
    await wait(5000);
    await speak('L’audience est terminée');
    expect(screen.getByText('Aucune visite en cours')).toBeTruthy();
  });
  it('never cancels an appointment without a yes', async () => {
    await signIn('ministre');
    await speak('Annule mon prochain rendez-vous');
    await wait(20_000);
    expect(screen.queryByText('Rendez-vous annulé')).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Confirmer' }));
    await wait(50);
    expect(screen.getByText('Rendez-vous annulé')).toBeTruthy();
  });
  it('waits for a yes when the name was heard badly', async () => {
    await signIn('ministre');
    await speak('Appelle Lemime');
    await wait(5000);
    expect(screen.getByText("C'est bien cela ?")).toBeTruthy();
  });
  it('takes the hearing that makes sense', async () => {
    await signIn('ministre');
    await speak('qui a tant', 'qui attend');
    expect(screen.getByRole('heading', { name: '3 personnes attendent' })).toBeTruthy();
  });
  it('asks which one, then goes on', async () => {
    await signIn('ministre');
    await speak('Convoque le chargé de mission');
    fireEvent.click(screen.getByRole('button', { name: /El Moustapha/ }));
    await wait(3200);
    expect(screen.getByText('El Moustapha Ould Yahya est prévenu')).toBeTruthy();
  });
  it('keeps working by hand when the microphone is refused', async () => {
    await signIn('ministre');
    fireEvent.click(screen.getByRole('button', { name: 'Parler' }));
    await wait(20);
    act(() => Service.open!.fails('not-allowed'));
    fireEvent.change(screen.getByRole('textbox', { name: 'Écrivez votre demande' }), { target: { value: 'Qui attend ?' } });
    fireEvent.click(screen.getByRole('button', { name: 'Envoyer' }));
    expect(screen.getByRole('heading', { name: '3 personnes attendent' })).toBeTruthy();
  });
  it('closes the microphone with the panel', async () => {
    await signIn('ministre');
    fireEvent.click(screen.getByRole('button', { name: 'Parler' }));
    await wait(20);
    fireEvent.click(screen.getByRole('button', { name: 'Fermer' }));
    await wait(20);
    expect(Service.open!.aborted).toBe(true);
  });
  it('is moved with the arrows, remembers its edge and goes home', async () => {
    await signIn('ministre');
    const button = screen.getByRole('button', { name: 'Parler' });
    expect(button.className).not.toContain('moved');
    fireEvent.keyDown(button, { key: 'ArrowLeft' });
    expect(button.className).toContain('moved');
    expect(JSON.parse(localStorage.getItem('ss.spoken.place')!)).toEqual({ left: true, down: 1 });
    fireEvent.keyDown(button, { key: 'Home' });
    expect(button.className).not.toContain('moved');
    expect(localStorage.getItem('ss.spoken.place')).toBeNull();
  });
});
