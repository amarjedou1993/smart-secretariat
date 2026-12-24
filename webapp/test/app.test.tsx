import { fakeMedia } from '../src/lib/callMedia';
import { act, cleanup, fireEvent, render, screen, within } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { App } from '../src/app/App';
import { demoApi, demoAuth, demoPassword } from '../src/data/demo';

async function enter(mail: string, path = '/', lang?: 'fr' | 'ar') {
  if (lang) localStorage.setItem('ss.lang', lang);
  history.replaceState(null, '', path);
  const auth = demoAuth();
  render(<App media={fakeMedia} auth={auth} openApi={demoApi()} />);
  await act(async () => auth.signIn(`${mail}@demo.mr`, demoPassword));
  await act(async () => {});
}
const nav = () =>
  within(screen.getAllByRole('navigation', { name: 'Navigation principale' })[0])
    .getAllByRole('link')
    .map((a) => a.getAttribute('href'));

describe('sign-in', () => {
  it('names what is missing, then refuses a wrong password', async () => {
    render(<App media={fakeMedia} auth={demoAuth()} openApi={demoApi()} />);
    const go = await screen.findByRole('button', { name: 'Se connecter' });
    fireEvent.click(go);
    expect(screen.getByText("Saisissez l'adresse e-mail.")).toBeTruthy();
    expect(screen.getByText('Saisissez le mot de passe.')).toBeTruthy();
    fireEvent.change(screen.getByLabelText('Adresse e-mail'), { target: { value: 'secretariat@demo.mr' } });
    fireEvent.change(screen.getByLabelText('Mot de passe'), { target: { value: 'nope' } });
    await act(async () => fireEvent.click(go));
    expect(screen.getByText('E-mail ou mot de passe incorrect')).toBeTruthy();
    // Without the review build's accounts, no shortcut is offered.
    expect(screen.queryByText(/Démo/)).toBeNull();
  });
});

describe('forgotten password', () => {
  it('asks for the address first, then answers the same for everyone', async () => {
    render(<App media={fakeMedia} auth={demoAuth()} openApi={demoApi()} />);
    const link = await screen.findByRole('button', { name: 'Mot de passe oublié ?' });
    fireEvent.click(link);
    expect(screen.getByText(/Saisissez d'abord votre e-mail/)).toBeTruthy();
    fireEvent.change(screen.getByLabelText('Adresse e-mail'), { target: { value: 'personne@demo.mr' } });
    await act(async () => fireEvent.click(link));
    expect(screen.getByText(/Si un compte existe pour personne@demo.mr/)).toBeTruthy();
  });
});

describe('who sees what', () => {
  it('minister', async () => {
    await enter('ministre');
    expect(nav()).toEqual(['/', '/decide', '/calls', '/agenda', '/speeches', '/brief', '/directory']);
    await act(async () => fireEvent.click(screen.getByRole('button', { name: /^Tout afficher/ })));
    expect(nav()).toEqual([
      '/',
      '/decide',
      '/brief',
      '/agenda',
      '/speeches',
      '/visitors',
      '/summons',
      '/audiences',
      '/calls',
      '/folders',
      '/performance',
      '/meetings',
      '/instructions',
      '/directory',
      '/organs',
      '/protocol',
    ]);
    expect(screen.getByRole('heading', { level: 1 }).textContent).toContain('Monsieur le Ministre');
  });
  it('reception sees neither agenda nor folders, even by address', async () => {
    await enter('accueil', '/folders');
    expect(nav()).toEqual(['/visitors', '/directory', '/wall']);
    expect(location.pathname).toBe('/visitors');
  });
  it('a director has his own space, and no office page by address', async () => {
    await enter('directeur', '/visitors');
    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Mon espace');
    expect(nav()).not.toContain('/visitors');
    expect(nav()).not.toContain('/folders');
  });
  it("the hall's screen shows the wall alone, whatever the address", async () => {
    await enter('ecran', '/directory');
    expect(location.pathname).toBe('/wall');
    expect(screen.queryByRole('navigation')).toBeNull();
  });
  it('nobody but the super-admin reaches the administration', async () => {
    await enter('secretariat', '/admin/accounts');
    expect(location.pathname).toBe('/');
    expect(nav().some((p) => p?.startsWith('/admin'))).toBe(false);
  });
  it('only the head of the office changes the availability', async () => {
    await enter('secretariat', '/visitors');
    expect(screen.queryByRole('switch')).toBeNull();
  });
});

describe('screens', () => {
  it.each(['/', '/agenda?v=day', '/agenda?v=month', '/visitors', '/audiences', '/folders', '/directory'])(
    '%s opens in both languages with no missing word',
    async (path) => {
      for (const lang of ['fr', 'ar'] as const) {
        document.body.innerHTML = '';
        await enter('secretariat', path, lang);
        expect(document.documentElement.dir).toBe(lang === 'ar' ? 'rtl' : 'ltr');
        expect(screen.getAllByRole('heading', { level: 1 })).toHaveLength(1);
        expect(document.body.textContent).not.toMatch(/\{\w+\}|undefined|NaN|Invalid Date/);
      }
    },
  );
  it('lets the next visitor in', async () => {
    await enter('secretariat', '/visitors');
    const first = screen.getAllByRole('listitem').find((li) => li.className.includes('focus-card'))!;
    const name = within(first).getByRole('heading').textContent!;
    await act(async () => fireEvent.click(within(first).getByRole('button', { name: 'Faire entrer' })));
    expect(screen.getByRole('button', { name: 'Terminer' })).toBeTruthy();
    expect(screen.queryByRole('heading', { name })).toBeNull();
  });
  it('signs a folder and offers to undo', async () => {
    await enter('ministre', '/folders');
    const before = document.querySelectorAll('.item-card').length;
    await act(async () => fireEvent.click(document.querySelector('.item-card .acts button')!));
    expect(document.querySelectorAll('.item-card')).toHaveLength(before - 1);
    await act(async () => fireEvent.click(screen.getByText('Rétablir')));
    expect(document.querySelectorAll('.item-card')).toHaveLength(before);
  });
  it('gives an official post to a new person, who then holds it', async () => {
    await enter('secretariat', '/directory');
    const open = () => screen.queryAllByText('Directeur de la Culture').length;
    expect(open()).toBe(1);
    cleanup();
    await enter('secretariat', '/manage');
    fireEvent.click(screen.getByRole('button', { name: 'Ajouter une personne' }));
    const form = within(screen.getByRole('dialog'));
    fireEvent.change(form.getByLabelText(/Nom complet/), { target: { value: 'Zeinebou Mint Test' } });
    fireEvent.click(form.getByLabelText(/Poste officiel/));
    fireEvent.click(form.getByRole('option', { name: 'Directeur de la Culture' }));
    expect((form.getByLabelText('Fonction (français)') as HTMLInputElement).value).toBe('Directeur de la Culture');
    await act(async () => fireEvent.click(form.getByText('Enregistrer')));
    fireEvent.click(screen.getByRole('button', { name: 'Ajouter une personne' }));
    const again = within(screen.getByRole('dialog'));
    fireEvent.click(again.getByLabelText(/Poste officiel/));
    expect(again.getAllByRole('option').length).toBeGreaterThan(1);
    expect(again.queryByRole('option', { name: 'Directeur de la Culture' })).toBeNull();
  });
  it('shows a hostile name as plain text', async () => {
    await enter('secretariat', '/visitors');
    fireEvent.click(screen.getByRole('button', { name: 'Nouveau visiteur' }));
    fireEvent.change(screen.getByLabelText('Nom du visiteur'), { target: { value: '<img src=x onerror=alert(1)>' } });
    fireEvent.click(screen.getByRole('radio', { name: 'Citoyen' }));
    await act(async () => fireEvent.click(screen.getByText('Enregistrer')));
    expect(screen.getByRole('heading', { name: '<img src=x onerror=alert(1)>' })).toBeTruthy();
    expect(document.querySelector('img[src="x"]')).toBeNull();
  });
});

describe('what the head of an office reads', () => {
  it.each(['/brief', '/performance', '/calls', '/protocol', '/summons', '/instructions', '/meetings', '/organs'])(
    '%s opens in both languages with no missing word',
    async (path) => {
      for (const lang of ['fr', 'ar'] as const) {
        const lost = vi.spyOn(console, 'error');
        await enter('ministre', path, lang);
        expect(location.pathname).toBe(path);
        expect(document.body.textContent).not.toMatch(/\{\w+\}|undefined|NaN|Invalid Date/);
        expect(lost.mock.calls).toEqual([]);
        lost.mockRestore();
        cleanup();
      }
    },
  );
  it('prints the weekly report in both languages', async () => {
    await enter('ministre', '/brief', 'fr');
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Rapport hebdo' })));
    const sheet = screen.getByRole('dialog');
    expect(within(sheet).getByText('Audiences tenues')).toBeTruthy();
    expect(within(sheet).getByText('مقابلات أُجريت')).toBeTruthy();
    const print = vi.spyOn(window, 'print').mockImplementation(() => {});
    await act(async () => fireEvent.click(within(sheet).getByRole('button', { name: /Imprimer/ })));
    expect(print).toHaveBeenCalledOnce();
  });
  it('shows the day on paper in both languages, then prints it', async () => {
    await enter('ministre', '/agenda', 'ar');
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'طباعة اليوم' })));
    const sheet = screen.getByRole('dialog');
    expect(within(sheet).getByText('Programme du jour')).toBeTruthy();
    expect(within(sheet).getAllByText('برنامج اليوم')).toHaveLength(2);
    expect(sheet.textContent).not.toMatch(/\{\w+\}|undefined|NaN|Invalid Date/);
    let name = '';
    vi.spyOn(window, 'print').mockImplementation(() => void (name = document.title));
    await act(async () => fireEvent.click(within(sheet).getByRole('button', { name: /طباعة/ })));
    expect(name).toMatch(/^programme-\d{4}-\d\d-\d\d$/);
  });
  it('prints the minutes of a meeting in both languages', async () => {
    await enter('secretariat', '/meetings', 'fr');
    await act(async () => fireEvent.click(screen.getByText(/^Semaine du livre/)));
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Compte rendu' })));
    const sheet = screen.getAllByRole('dialog').at(-1)!;
    expect(within(sheet).getByText('Le président de séance')).toBeTruthy();
    expect(within(sheet).getByText('رئيس الجلسة')).toBeTruthy();
    const decisions = within(sheet).getByRole('heading', { name: /Décisions/ }).nextElementSibling!;
    expect(decisions.children).toHaveLength(1);
    expect(sheet.textContent).not.toMatch(/\{\w+\}|undefined|NaN|Invalid Date/);
    let name = '';
    vi.spyOn(window, 'print').mockImplementation(() => void (name = document.title));
    await act(async () => fireEvent.click(within(sheet).getByRole('button', { name: /Imprimer/ })));
    expect(name).toMatch(/^compte-rendu-\d{4}-\d\d-\d\d$/);
  });
  it('calls from the page, and hangs up', async () => {
    await enter('ministre', '/calls', 'fr');
    await act(async () => fireEvent.click(document.querySelector('.contact-row button')!));
    expect(within(screen.getByRole('dialog')).getByText('Appel en cours…')).toBeTruthy();
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Raccrocher' })));
    expect(screen.queryByRole('button', { name: 'Raccrocher' })).toBeNull();
  });
});

describe('super-admin', () => {
  const pages = [
    '/',
    '/admin/accounts',
    '/admin/devices',
    '/admin/audit',
    '/admin/categories',
    '/admin/settings',
    '/admin/protocol',
    '/manage',
    '/wall',
  ];
  it.each(pages)('%s opens in both languages with no missing word', async (path) => {
    for (const lang of ['fr', 'ar'] as const) {
      const lost = vi.spyOn(console, 'error');
      await enter('admin', path, lang);
      expect(location.pathname).toBe(path);
      expect(screen.getAllByRole('heading', { level: 1 })).toHaveLength(1);
      expect(lost.mock.calls).toEqual([]);
      lost.mockRestore();
      cleanup();
    }
  });
  it('cannot change or remove his own account', async () => {
    await enter('admin', '/admin/accounts', 'fr');
    expect(screen.getByLabelText(/Rôle · Secrétariat du SG/)).toBeTruthy();
    expect(screen.queryByLabelText(/Rôle · Super-administrateur/)).toBeNull();
    expect(screen.queryByLabelText(/Plus d'actions · Super-administrateur/)).toBeNull();
  });
  it('names what is missing before creating a tablet account', async () => {
    await enter('admin', '/admin/accounts', 'fr');
    fireEvent.click(screen.getByRole('button', { name: 'Créer un compte' }));
    fireEvent.change(screen.getByLabelText('Code PIN (4 chiffres)'), { target: { value: '1234' } });
    await act(async () => fireEvent.submit(document.querySelector('#new-account')!));
    expect(screen.getByText('Choisissez la personne qui utilisera cette tablette.')).toBeTruthy();
    expect(screen.getByText(/trop facile à deviner/)).toBeTruthy();
  });
  it('waits for « Enregistrer » before switching a module off', async () => {
    await enter('admin', '/admin/settings', 'fr');
    const link = () => nav().includes('/audiences');
    fireEvent.click(screen.getByRole('switch', { name: /Audiences/ }));
    expect(link()).toBe(true);
    await act(async () => fireEvent.click(screen.getByRole('button', { name: 'Enregistrer' })));
    expect(link()).toBe(false);
  });
});
