import { describe, expect, it } from 'vitest';
import { demoSeed } from '../src/data/demo';
import type { Appointment, AudienceRequest, Person, SignFolder, Summon, Visit, VisitorCategory } from '../src/data/models';
import { careOf, examples, type Heard, isDeskTarget, type Order, understand, type World } from '../src/lib/spoken/orders';
import { said, without } from '../src/lib/spoken/text';
import { when } from '../src/lib/spoken/when';

// Thursday 24 December 2026, 09:10.
const now = new Date(2026, 11, 24, 9, 10);
const seed = demoSeed(now) as unknown as Record<string, { id: string; hostId?: string }[]>;
const of = <T>(name: string, office = 'minister') =>
  (seed[name] ?? []).filter((x) => !x.hostId || x.hostId === office) as unknown as T[];
const world = (over: Partial<World> = {}): World => ({
  now,
  office: 'minister',
  me: 'minister',
  people: of<Person>('people'),
  visits: of<Visit>('visits').filter((v) => /^(sg-)?v\d$/.test(v.id)),
  appointments: of<Appointment>('appointments').filter((a) => a.start.getTime() > new Date(2026, 11, 24).getTime()),
  requests: of<AudienceRequest>('audiences'),
  folders: of<SignFolder>('folders'),
  summons: of<Summon>('summons'),
  categories: of<VisitorCategory>('visitorCategories'),
  ...over,
});

const two = (n: number) => String(n).padStart(2, '0');
const at = (d: Date | null) =>
  d ? `${two(d.getDate())}/${two(d.getMonth() + 1)} ${two(d.getHours())}:${two(d.getMinutes())}` : '?';
/** An order in one short line, to read a hundred of them at a glance. */
function line(o: Order): string {
  switch (o.do) {
    case 'call':
      return `call ${isDeskTarget(o.to) ? `desk-${o.to.desk}` : o.to.id}`;
    case 'summon':
      return `summon ${isDeskTarget(o.to) ? `desk-${o.to.desk}` : o.to.id} ${o.urgency}`;
    case 'withdraw':
      return `withdraw ${o.summon.toPersonId}`;
    case 'admit':
    case 'finish':
      return `${o.do} ${o.visit.id}`;
    case 'available':
      return `available ${o.on}`;
    case 'add':
      return `add ${o.name} | ${at(o.start)} | ${o.minutes} | ${o.categoryId}${o.subject && ` | ${o.subject}`}${o.urgent ? ' !' : ''}`;
    case 'move':
      return `move ${o.appointment.id} ${at(o.start)}`;
    case 'cancel':
      return `cancel ${o.appointment.id}`;
    case 'accept':
    case 'decline':
      return `${o.do} ${o.request.id}`;
    case 'instruct':
      return `instruct ${o.to.map((p) => p.id).join('+')} | ${o.title} | ${at(o.due)}${o.urgent ? ' !' : ''}`;
    case 'bring':
      return `bring ${o.folder.id}`;
    case 'list':
      return `list ${o.list}${o.day ? ` ${at(o.day).slice(0, 5)}` : ''}`;
    case 'find':
      return `find ${o.text}`;
    case 'open':
      return `open ${o.path}`;
    case 'look':
      return `look ${o.night ? 'night' : 'day'}`;
    default:
      return o.do;
  }
}
const read = (h: Heard) =>
  h.kind === 'order'
    ? line(h.order)
    : h.kind === 'choose'
      ? `? ${h.options.map(line).join(', ')}`
      : h.kind === 'missing'
        ? `no ${h.what}`
        : 'unknown';
const hear = (text: string, w = world()) => read(understand(text, w));

describe('calls and summons', () => {
  it.each([
    ['Appelle le Secrétaire général', 'call p-as'],
    ['appelle le SG', 'call p-as'],
    ['Appelez le S.G. s’il vous plaît', 'call p-as'],
    ['appel le secrétaire général', 'call p-as'],
    ['Peux-tu appeler la directrice des arts ?', 'call p-ma'],
    ['appelle le directeur des arts', 'call p-ma'],
    ['Appelle le directeur adjoint des arts', 'call p-ml'],
    ['appelle Mariem', 'call p-ma'],
    ['appelle Mariam Mint Ahmed', 'call p-ma'],
    ['Appelle Cheick Ould Abdallahi', 'call p-ca'],
    ['Téléphone au directeur du livre', 'call p-ca'],
    ['Passe-moi le directeur de cabinet', 'call p-dc'],
    ['Je voudrais parler à Fatimetou', 'call p-fs'],
    ['Je veux parler avec le conseiller en communication', 'call p-be'],
    ['Appelle ma secrétaire', 'call desk-minister'],
    ['appelle le secrétariat', 'call desk-minister'],
    ['Appelle le secrétariat du SG', 'call desk-sg'],
    ['Appelle la secrétaire du ministre', 'call desk-minister'],
    ['Rappelle le conservateur national', 'call p-sb'],
    ['Appelle le chargé de mission', '? call p-km, call p-ab, call p-em'],
    ['Appelle Zorro', 'no person'],
    ['Fais venir le SG', 'summon p-as normal'],
    ['fait venir le directeur de cabinet', 'summon p-dc normal'],
    ['Faites venir ma secrétaire tout de suite', 'summon desk-minister immediate'],
    ['Convoque la directrice des Arts, c’est urgent', 'summon p-ma urgent'],
    ['Convoquer Brahim Ould Ely', 'summon p-be normal'],
    ['Je veux voir le secrétaire général', 'summon p-as normal'],
    ['Appelle le directeur du livre dans mon bureau', 'summon p-ca normal'],
    ['Demande au SG de venir', 'summon p-as normal'],
    ['Dis à Mariem de passer me voir immédiatement', 'summon p-ma immediate'],
  ])('%s', (text, order) => expect(hear(text)).toBe(order));

  it('takes a summons back', () => {
    const sent = { id: 's1', toPersonId: 'p-as', status: 'sent' } as Summon;
    expect(hear('Annule la convocation', world({ summons: [sent] }))).toBe('withdraw p-as');
    expect(hear('Annule la convocation du SG', world({ summons: [sent] }))).toBe('withdraw p-as');
    expect(hear('Annule la convocation de Mariem', world({ summons: [sent] }))).toBe('no summon');
    expect(hear('Annule la convocation', world({ summons: [] }))).toBe('no summon');
  });
  it('knows the SG’s own secretariat', () => {
    expect(hear('Appelle ma secrétaire', world({ office: 'sg', me: 'p-as' }))).toBe('call desk-sg');
    expect(hear('Appelle le Ministre', world({ office: 'sg', me: 'p-as' }))).toBe('call minister');
  });
});

describe('visitors', () => {
  it.each([
    ['Fais entrer le visiteur', 'admit v1'],
    ['Fait entrer le visiteur suivant', 'admit v1'],
    ['Faites entrer', 'admit v1'],
    ['fais rentrer le prochain', 'admit v1'],
    ['Faites-le entrer', 'admit v1'],
    ['Fais entrer Khadijetou', 'admit v2'],
    ['Fais entrer Monsieur Yahya Ould Bebaha', 'admit v3'],
    ['laisse entrer madame Saleck', 'admit v2'],
    ['Fais entrer la directrice des arts', 'summon p-ma normal'],
    ['Fais entrer Napoléon', 'no waiting'],
    ['Qui attend ?', 'list waiting'],
    ['Combien de personnes attendent', 'list waiting'],
    ['Est-ce que quelqu’un attend dehors', 'list waiting'],
    ['L’audience est terminée', 'no visit'],
    ['Je ne suis pas disponible', 'available false'],
    ['Ne me dérangez pas', 'available false'],
    ['Fais patienter les visiteurs', 'available false'],
    ['Je suis disponible', 'available true'],
    ['Je suis de nouveau disponible', 'available true'],
  ])('%s', (text, order) => expect(hear(text)).toBe(order));

  it('ends the visit under way', () => {
    const inside = world().visits.map((v, i) => (i ? v : { ...v, status: 'withHost' as const }));
    for (const text of ['L’audience est terminée', 'c’est fini', 'Raccompagne le visiteur', 'Termine l’entretien']) {
      expect(hear(text, world({ visits: inside }))).toBe('finish v1');
    }
    expect(hear('Fais entrer le suivant', world({ visits: inside }))).toBe('admit v2');
    expect(hear('Fais entrer le visiteur', world({ visits: [] }))).toBe('no waiting');
  });
});

describe('the agenda', () => {
  it.each([
    ['Mon programme d’aujourd’hui', 'list day 24/12'],
    ['Mon programme', 'list day 24/12'],
    ['Quel est mon programme de demain ?', 'list day 25/12'],
    ['Montre-moi l’agenda de lundi', 'list day 28/12'],
    ['Qu’est-ce que j’ai après-demain', 'list day 26/12'],
    ['Quel est mon prochain rendez-vous ?', 'list next'],
    ['Qui je reçois ensuite, le prochain rendez-vous', 'list next'],
    ['Ajoute un rendez-vous avec le Wali demain à 10 heures', 'add Wali | 25/12 10:00 | 30 | official'],
    ['Ajoute un rendez-vous demain à dix heures et demie avec Monsieur Ba', 'add Monsieur Ba | 25/12 10:30 | 30 | other'],
    [
      'Prends rendez-vous avec l’ambassadeur de France lundi à 15h30 pendant une heure',
      "add L'ambassadeur de France | 28/12 15:30 | 60 | diplomat",
    ],
    ['Mets un rendez-vous avec Aïcha Mint Brahim à 16 heures', 'add Aïcha Mint Brahim | 24/12 16:00 | 30 | press'],
    [
      'Ajoute un rendez-vous avec le maire le 3 janvier à midi au sujet du festival',
      'add Maire | 03/01 12:00 | 30 | official | Festival',
    ],
    ['Nouveau rendez-vous avec Sidi mardi à 3 heures de 45 minutes', 'add Sidi | 29/12 15:00 | 45 | other'],
    ['Ajoute un rendez-vous avec Sidi demain', 'add Sidi | ? | 30 | other'],
    ['Ajoute un rendez-vous urgent avec Sidi demain à 9 heures', 'add Sidi | 25/12 09:00 | 30 | other !'],
    ['Ajoute un rendez-vous', 'no person'],
    ['Décale mon rendez-vous de 10 heures à 11 heures', 'move a2 24/12 11:00'],
    ['Décale le rendez-vous de 10h à demain 9h', 'move a2 25/12 09:00'],
    ['Reporte le rendez-vous avec Aïcha à lundi à 10 heures', 'move a3 28/12 10:00'],
    ['Reporte le rendez-vous avec l’UNESCO à demain', 'move a6 25/12 17:00'],
    ['Décale mon prochain rendez-vous d’une heure', 'move a2 24/12 11:00'],
    ['Avance le rendez-vous de 14 heures de 30 minutes', 'move a4 24/12 13:30'],
    ['Repousse le rendez-vous de Sidi d’une demi-heure', '? move a2 24/12 10:30, move a5 24/12 16:00'],
    ['Repousse le rendez-vous de Sidi Ahmed Vall d’une demi-heure', 'move a5 24/12 16:00'],
    ['Décale le rendez-vous de 10 heures', 'no time'],
    ['Annule mon rendez-vous de 15 heures 30', 'cancel a5'],
    ['Annule le rendez-vous avec l’UNESCO', 'cancel a6'],
    ['Annule mon prochain rendez-vous', 'cancel a2'],
    ['Annule le rendez-vous de 13 heures', 'no appointment'],
    ['Annule le rendez-vous de demain', '? cancel e1, cancel a8, cancel a9'],
  ])('%s', (text, order) => expect(hear(text)).toBe(order));
});

describe('the work', () => {
  it.each([
    [
      'Dis au Directeur du Livre de préparer le rapport pour lundi',
      'instruct p-ca | Préparer le rapport pour lundi | 28/12 17:00',
    ],
    [
      'Demande à la directrice des arts d’envoyer le budget avant jeudi',
      'instruct p-ma | Envoyer le budget avant jeudi | 31/12 17:00',
    ],
    ['Dites au SG qu’il prépare la réunion de lundi', 'instruct p-as | Prépare la réunion de lundi | ?'],
    [
      'Dis au conseiller chargé de la communication de préparer un communiqué, c’est urgent',
      'instruct p-be | Préparer un communiqué | ? !',
    ],
    ['Demande au SG et au directeur de cabinet de vérifier la liste', 'instruct p-as+p-dc | Vérifier la liste | ?'],
    ['Rappelle à Mariem d’appeler l’ambassade demain', "instruct p-ma | Appeler l'ambassade demain | ?"],
    ['Envoie une instruction au SG : préparer le Conseil des ministres', 'instruct p-as | Préparer le Conseil des ministres | ?'],
    ['Dis au SG de venir', 'summon p-as normal'],
    ['Dis à Zorro de partir', 'no person'],
    ['Nouvelle instruction vocale', 'dictate'],
    ['Où en sont mes instructions ?', 'list instructions'],
    ['Qu’est-ce que j’ai à signer ?', 'list sign'],
    ['Apporte-moi le dossier des manuscrits', 'bring fol-d1'],
    ['Apporte-moi le dossier de la pêche', 'no folder'],
    ['Accepte la demande de Zorro', 'no request'],
  ])('%s', (text, order) => expect(hear(text)).toBe(order));

  it('finds a folder and a request by their words', () => {
    const w = world();
    const f = w.folders.find((x) => x.status === 'waiting')!;
    expect(hear(`Apporte-moi le dossier ${f.subject}`)).toBe(`bring ${f.id}`);
    const r = w.requests.find((x) => x.status === 'pending')!;
    expect(hear(`Accepte la demande de ${r.fromName}`, { ...w, requests: [r] })).toBe(`accept ${r.id}`);
    expect(hear('Refuse la demande d’audience', { ...w, requests: [r] })).toBe(`decline ${r.id}`);
  });
});

describe('getting around', () => {
  it.each([
    ['Ouvre l’agenda', 'open /agenda'],
    ['Affiche l’agenda', 'open /agenda'],
    ['Ouvre les visiteurs', 'open /visitors'],
    ['Va à l’annuaire', 'open /directory'],
    ['Ouvre le courrier à signer', 'open /folders'],
    ['Ouvre les instructions', 'open /instructions'],
    ['Retour à l’accueil', 'open /'],
    ['Cherche Mohamed', 'find Mohamed'],
    ['Trouve-moi la directrice des arts', 'find directrice des arts'],
    ['Mode nuit', 'look night'],
    ['Passe en mode jour', 'look day'],
    ['Aide', 'help'],
    ['Qu’est-ce que je peux dire ?', 'help'],
  ])('%s', (text, order) => expect(hear(text)).toBe(order));
});

describe('what must never happen', () => {
  it.each([
    '',
    'euh',
    'il fait chaud aujourd’hui',
    'signe tous les courriers',
    'supprime le compte de Mariem',
    'je mange du poisson',
    'bonjour monsieur',
    'le festival était très beau',
  ])('« %s » does nothing', (text) => expect(hear(text)).toMatch(/^(unknown|no )/));
  it('offers three sentences it knows', () => {
    const h = understand('le visiteur du truc', world());
    expect(h.kind === 'unknown' && h.near).toHaveLength(3);
    expect(h.kind === 'unknown' && h.near[0]).toBe('Fais entrer le visiteur');
  });
  it('waits for a yes before anything that others will see', () => {
    for (const text of [
      'Annule mon prochain rendez-vous',
      'Dis au SG de préparer la réunion',
      'Ajoute un rendez-vous avec Sidi demain à 9 heures',
    ]) {
      const h = understand(text, world());
      expect(h.kind === 'order' && careOf(h.order)).toBe('confirm');
    }
  });
  it('is not sure of a name heard wrong', () => {
    const h = understand('Appelle Brahime Ould Elie', world());
    expect(read(h)).toBe('call p-be');
    const far = understand('Appelle Lemime', world());
    expect(far.kind === 'order' && far.sure).toBe(false);
  });
  it('understands its own examples', () => {
    for (const text of Object.values(examples).flat())
      expect([text, understand(text, world()).kind]).not.toEqual([text, 'unknown']);
  });
});

describe('days and hours', () => {
  const read = (text: string) => {
    const { day, minute, rest } = when(said(text), now);
    return `${day ? `${two(day.getDate())}/${two(day.getMonth() + 1)}` : '-'} ${minute === undefined ? '-' : `${Math.floor(minute / 60)}:${two(minute % 60)}`} ${rest.raw}`.trim();
  };
  it.each([
    ['demain à 10 heures', '25/12 10:00'],
    ['demain matin à neuf heures', '25/12 9:00'],
    ['à 10 h 30', '- 10:30'],
    ['à 10:45', '- 10:45'],
    ['dix heures et quart', '- 10:15'],
    ['midi et demi', '- 12:30'],
    ['cet après-midi à 4 heures', '24/12 16:00'],
    ['lundi prochain à quatorze heures', '28/12 14:00'],
    ['jeudi', '31/12 -'],
    ['le 1er janvier', '01/01 -'],
    ['le quinze février à 8 heures', '15/02 8:00'],
    ['dans deux jours', '26/12 -'],
    ['dans une demi-heure', '24/12 9:40'],
    ['dans 20 minutes', '24/12 9:30'],
    ['11 heures moins le quart', '- 10:45'],
    ['la semaine prochaine', '28/12 -'],
    ['avec Demba', '- - avec Demba'],
  ])('%s', (text, result) => expect(read(text)).toBe(result));
  it('keeps the accents of what is left', () => {
    expect(without(said('Préparer l’été demain'), /demain/).raw).toBe("Préparer l'été");
  });
});
