import { describe, expect, it } from 'vitest';
import { demoSeed } from '../src/data/demo';
import cases from '../../test/fixtures/spoken.json';

/** One list for the web and the Android app (test/spoken_test.dart). */
const sentences = cases.sentences as unknown as Record<string, [string, string][]>;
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
  it.each(sentences['calls and summons'])('%s', (text, order) => expect(hear(text)).toBe(order));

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
  it.each(sentences['visitors'])('%s', (text, order) => expect(hear(text)).toBe(order));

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
  it.each(sentences['the agenda'])('%s', (text, order) => expect(hear(text)).toBe(order));
});

describe('the work', () => {
  it.each(sentences['the work'])('%s', (text, order) => expect(hear(text)).toBe(order));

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
  it.each(sentences['getting around'])('%s', (text, order) => expect(hear(text)).toBe(order));
});

describe('what must never happen', () => {
  it.each(sentences['what must never happen'])('« %s » does nothing', (text) => expect(hear(text)).toMatch(/^(unknown|no )/));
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
  it.each(sentences['days and hours'])('%s', (text, result) => expect(read(text)).toBe(result));
  it('keeps the accents of what is left', () => {
    expect(without(said('Préparer l’été demain'), /demain/).raw).toBe("Préparer l'été");
  });
});
