import {
  type Appointment,
  type AudienceRequest,
  isSummonOpen,
  type OfficeId,
  type Person,
  type SignFolder,
  type Summon,
  type SummonUrgency,
  type Visit,
  type VisitorCategory,
} from '../../data/models';
import { addMinutes, atMinute, startOfDay } from '../time';
import { alike, find, type Found, keyWords, part, type Said, said, without } from './text';
import { lasting, when } from './when';

/** Whoever can be called: someone, or a secretariat's desk. */
export type Target = Person | { desk: OfficeId };
export const isDeskTarget = (t: Target): t is { desk: OfficeId } => 'desk' in t;

export type List = 'waiting' | 'next' | 'day' | 'sign' | 'instructions';

/** What the app is asked to do. Every one of them also exists by touch. */
export type Order =
  | { do: 'call'; to: Target }
  | { do: 'summon'; to: Target; urgency: SummonUrgency }
  | { do: 'withdraw'; summon: Summon }
  | { do: 'admit'; visit: Visit }
  | { do: 'finish'; visit: Visit }
  | { do: 'available'; on: boolean }
  | {
      do: 'add';
      name: string;
      start: Date | null;
      day: Date | null;
      minutes: number;
      subject: string;
      categoryId: string;
      urgent: boolean;
    }
  | { do: 'move'; appointment: Appointment; start: Date }
  | { do: 'cancel'; appointment: Appointment }
  | { do: 'accept' | 'decline'; request: AudienceRequest }
  | { do: 'instruct'; to: Person[]; title: string; due: Date | null; urgent: boolean }
  | { do: 'dictate' }
  | { do: 'bring'; folder: SignFolder }
  | { do: 'list'; list: List; day?: Date }
  | { do: 'find'; text: string }
  | { do: 'open'; path: string }
  | { do: 'look'; night: boolean }
  | { do: 'help' };

/** What the office has at this moment: what a sentence can speak of. */
export interface World {
  now: Date;
  office: OfficeId;
  /** The signed-in person: never the one they call. */
  me: string;
  people: Person[];
  visits: Visit[];
  /** From today on. */
  appointments: Appointment[];
  requests: AudienceRequest[];
  folders: SignFolder[];
  summons: Summon[];
  categories: VisitorCategory[];
}

export type Nobody = 'person' | 'waiting' | 'visit' | 'appointment' | 'request' | 'folder' | 'summon' | 'time' | 'what';

export type Heard =
  /** [sure] false: understood, but shown before anything happens. */
  | { kind: 'order'; order: Order; sure: boolean }
  /** Several fit: the person points at one. */
  | { kind: 'choose'; options: Order[] }
  /** The order is clear, what it speaks of is not there. */
  | { kind: 'missing'; what: Nobody; name: string }
  | { kind: 'unknown'; near: string[] };

/** How much an order waits for its author. */
export type Care = 'now' | 'pause' | 'confirm';
export function careOf(o: Order): Care {
  switch (o.do) {
    case 'call':
    case 'summon':
    case 'admit':
    case 'finish':
    case 'available':
    case 'bring':
      return 'pause';
    case 'withdraw':
    case 'add':
    case 'move':
    case 'cancel':
    case 'accept':
    case 'decline':
    case 'instruct':
      return 'confirm';
    default:
      return 'now';
  }
}

/** Sentences offered as examples: each one is understood word for word. */
export const examples = {
  people: [
    'Appelle ma secrétaire',
    'Appelle le Secrétaire général',
    'Fais venir le Directeur de Cabinet',
    'Fais entrer le visiteur',
    'L’audience est terminée',
    'Qui attend ?',
    'Je ne suis pas disponible',
  ],
  agenda: [
    'Mon programme de demain',
    'Quel est mon prochain rendez-vous ?',
    'Ajoute un rendez-vous avec le Wali demain à 10 heures',
    'Décale mon prochain rendez-vous d’une heure',
    'Annule mon prochain rendez-vous',
  ],
  work: [
    'Dis au Secrétaire général de préparer la réunion de lundi',
    'Nouvelle instruction vocale',
    'Où en sont mes instructions ?',
    'Qu’est-ce que j’ai à signer ?',
  ],
  move: ['Ouvre l’agenda', 'Cherche Mohamed', 'Mode nuit', 'Aide'],
};

const pages: [RegExp, string][] = [
  [/agenda|calendrier|planning/, '/agenda'],
  [/visiteurs?|salle d'attente|attente/, '/visitors'],
  [/demandes?|audiences?/, '/audiences'],
  [/courriers?|parapheurs?|dossiers?|signatures?|signer/, '/folders'],
  [/instructions?|taches?/, '/instructions'],
  [/reunions?/, '/meetings'],
  [/annuaire|contacts?|personnel/, '/directory'],
  [/convocations?/, '/summons'],
  [/appels?|telephone/, '/calls'],
  [/discours/, '/speeches'],
  [/point du jour|rapport/, '/brief'],
  [/bilan|chiffres|statistiques/, '/performance'],
  [/protocole|jours? feries?|fetes?/, '/protocol'],
  [/organismes?/, '/organs'],
  [/decider|decisions?/, '/decide'],
  [/accueil|ecran principal|debut/, '/'],
];

const urgent =
  /(?:,? ?(?:et )?c'est (?:tres )?urgent|(?:tres )?urgente?(?:ment)?|en urgence|tout de suite|immediatement|sans attendre|maintenant|vite)(?![a-z])/;
const immediate = /tout de suite|immediatement|sans attendre|maintenant|tres urgent|vite/;
const polite =
  /^(?:(?:ok|okay|bon|bonjour|alors|euh|heu|donc|ecoute|dis.moi|s'il (?:te|vous) plait|svp|est-ce que (?:tu|vous) (?:peux|pouvez)|(?:peux|pourrais)[- ]tu|(?:pouvez|pourriez)[- ]vous|(?:tu|vous) (?:peux|pouvez|pourrais|pourriez)|je veux que (?:tu|vous)|merci de|merci d'|il faut|veuillez|je (?:veux|voudrais|souhaite)(?= (?!voir|parler)[a-z]+er ))[ ,]+)+/;
const please = /[ ,]+(?:s'il (?:te|vous) plait|svp|merci)$/;

const meet = '(?:rendez[- ]vous|rdv|audience|entretien)';
const generalVisitor =
  /^(?:(?:le|la|les|l') ?)?(?:prochaine?|suivante?|premiere?|visiteure?s?|visiteuse|visite|personne|invitee?|monsieur|madame|lui|elle|(?:visiteur|personne|visite) (?:suivante?|suivant|prochaine?)|(?:prochaine?|premiere?) (?:visiteur|personne|visite)|celui qui attend|(?:personne|visiteur) qui attend)?$/;

/** What was asked, among what the office has. */
export function understand(text: string, w: World): Heard {
  let s = said(text);
  const strip = (what: RegExp) => {
    s = without(s, what);
  };
  strip(polite);
  strip(please);
  if (!s.low) return { kind: 'unknown', near: near('') };
  const order = (o: Order, sure = true): Heard => ({ kind: 'order', order: o, sure });
  const missing = (what: Nobody, name = ''): Heard => ({ kind: 'missing', what, name });
  /** The sentence begins with [what]: the rest of it. */
  const after = (what: string): Said | null => {
    const m = new RegExp(`^(?:${what})(?![a-z])[ -]?`).exec(s.low);
    return m && part(s, m[0].length);
  };
  const has = (what: RegExp) => what.test(s.low);
  const one = <T>(found: Found<T>, make: (item: T) => Order, none: Heard, sure = found.sure): Heard => {
    if (!found.items.length) return none;
    if (found.items.length === 1) return order(make(found.items[0]), sure);
    return { kind: 'choose', options: found.items.slice(0, 4).map(make) };
  };

  // ---- Itself ----
  if (
    has(/^(?:aide|aidez|a l'aide)|(?:que|quoi|qu'est-ce que) .*(?:puis.je|je peux) (?:dire|demander|faire)|que sais.tu faire/)
  ) {
    return order({ do: 'help' });
  }
  if (has(/\b(?:mode|theme|ecran|version) (?:nuit|sombre|noir)/)) return order({ do: 'look', night: true });
  if (has(/\b(?:mode|theme|ecran|version) (?:jour|clair|blanc)/)) return order({ do: 'look', night: false });

  // ---- The office's door ----
  if (
    has(
      /(?:pas|plus) (?:etre )?disponible|indisponible|occupee?$|(?:ne|pas) .*derang|(?:fai\w+|laisse\w*) (?:patienter|attendre)/,
    )
  ) {
    return order({ do: 'available', on: false });
  }
  if (has(/disponible|de retour|je suis (?:la|libre)$/)) return order({ do: 'available', on: true });

  // ---- Instructions, spoken ----
  if (has(/instructions? vocale|message vocal|^(?:enregistre\w*|dicte\w*)/)) return order({ do: 'dictate' });

  const takeBack = after("(?:annul|retir)\\w* (?:la |ma |cette )?convocation(?: (?:de|d'|du|des))?");
  if (takeBack) {
    const open = w.summons.filter(isSummonOpen);
    if (!open.length) return missing('summon');
    const make = (x: Summon): Order => ({ do: 'withdraw', summon: x });
    if (!keyWords(takeBack.low).length) return one({ items: open, sure: true }, make, missing('summon'));
    const who = targets(takeBack.low, w).items;
    const theirs = open.filter((x) => who.some((p) => (isDeskTarget(p) ? !!x.toDesk : x.toPersonId === p.id)));
    return one({ items: theirs, sure: true }, make, missing('summon', takeBack.raw));
  }

  // ---- Requests for an audience ----
  const answer = after(
    "(?:accept|valid|refus|declin|rejet)\\w*(?: (?:la|le|sa|une))? ?(?:demande)?(?: d')?(?:audience|entretien|reunion|rendez.vous)?(?: (?:de|d'|du|avec))?",
  );
  if (answer) {
    const yes = /^(?:accept|valid)/.test(s.low);
    const open = w.requests.filter((r) => r.status === 'pending');
    const make = (r: AudienceRequest): Order => ({ do: yes ? 'accept' : 'decline', request: r });
    if (!open.length) return missing('request');
    if (!keyWords(answer.low).length) return one({ items: open, sure: true }, make, missing('request'));
    return one(
      find(answer.low, open, (r) => [r.fromName, r.fromTitleFr, r.subject]),
      make,
      missing('request', answer.raw),
    );
  }

  // ---- The agenda ----
  const next = () =>
    w.appointments
      .filter((a) => a.status === 'scheduled' && a.start > w.now)
      .sort((a, b) => a.start.getTime() - b.start.getTime());
  /** « mon rendez-vous de 10 heures », « … avec Monsieur Ba », « le prochain ». */
  const appointments = (about: Said): Found<Appointment> => {
    const { day, minute, rest } = when(about, w.now);
    let slot = rest;
    for (const word of [
      new RegExp(`(?<![a-z])${meet}(?![a-z])`),
      /(?<![a-z])(?:reunion|prochaine?|suivante?)(?![a-z])/,
      /(?<![a-z])(?:reunion|prochaine?|suivante?)(?![a-z])/,
    ]) {
      slot = without(slot, word);
    }
    const names = keyWords(slot.low).length > 0;
    if (!names && day === undefined && minute === undefined) {
      const [first] = next();
      return { items: first ? [first] : [], sure: true };
    }
    let all = w.appointments.filter((a) => a.status === 'scheduled');
    if (day) all = all.filter((a) => startOfDay(a.start).getTime() === day.getTime());
    else if (!names) all = all.filter((a) => startOfDay(a.start).getTime() === startOfDay(w.now).getTime());
    else all = all.filter((a) => a.start > w.now);
    if (minute !== undefined) all = all.filter((a) => a.start.getHours() * 60 + a.start.getMinutes() === minute);
    if (!names) return { items: all, sure: all.length === 1 };
    const found = find(slot.low, all, (a) => [a.visitorName, a.organisation, a.subject]);
    // The same person twice: the first of the two.
    const [first] = found.items;
    return found.items.every((a) => a.visitorName === first?.visitorName) ? { ...found, items: found.items.slice(0, 1) } : found;
  };

  const cancel = after('(?:annul|supprim|enlev)\\w*');
  if (cancel && !has(/instruction|appel/)) {
    return one(appointments(cancel), (a) => ({ do: 'cancel', appointment: a }), missing('appointment', cancel.raw));
  }

  const move = after("(?:decal|deplac|report|repouss|retard|avanc|chang)\\w*(?: l'heure d[eu])?");
  if (move) {
    for (const m of move.low.matchAll(/ (?:a|au|pour|vers|en) /g)) {
      const to = when(part(move, m.index), w.now);
      const left = to.rest.low.replace(/^(?:a|au|pour|vers|en|la|le|l')(?: |$)/, '');
      if ((!to.day && to.minute === undefined) || left) continue;
      const which = part(move, 0, m.index);
      return one(
        appointments(which),
        (a) => {
          const day = to.day ?? startOfDay(a.start);
          return {
            do: 'move',
            appointment: a,
            start: atMinute(day, to.minute ?? a.start.getHours() * 60 + a.start.getMinutes()),
          };
        },
        missing('appointment', which.raw),
      );
    }
    const by = lasting(move, "de|d'");
    if (by.minutes) {
      const shift = /^avanc/.test(s.low) ? -by.minutes : by.minutes;
      return one(
        appointments(by.rest),
        (a) => ({ do: 'move', appointment: a, start: addMinutes(a.start, shift) }),
        missing('appointment', by.rest.raw),
      );
    }
    return missing('time');
  }

  const add = after(
    `(?:(?:ajout|cre|prend|pren|fix|met|not|program|planifi|inscri|reserv|donn)\\w*(?:[- ]moi)?(?: (?:un|une|le|mon))?|nouve(?:au|lle)|j'ai(?: un| une)?) (?:nouve(?:au|lle) )?${meet}`,
  );
  if (add) return adding(add, w);

  if (
    has(
      new RegExp(
        `prochaine? ${meet}|${meet} suivant|qui (?:est-ce que )?(?:je |vais.je )?(?:vais )?(?:vois|recois|voir|recevoir)|^la suite$`,
      ),
    )
  ) {
    return order({ do: 'list', list: 'next' });
  }

  // ---- Visitors ----
  const inside = w.visits.filter((v) => v.status === 'withHost');
  const waiting = w.visits.filter((v) => v.status === 'waiting').sort((a, b) => a.rank - b.rank);
  if (
    has(
      /(?:audience|visite|entretien|rendez-vous|rdv) (?:est |a ete )?(?:termine|fini)|^(?:c'est|on a|j'ai|nous avons) (?:termine|fini)|^(?:termin|fini)\w*(?![a-z])|^fin (?:de )?(?:l'|la )|raccompagn/,
    )
  ) {
    return one({ items: inside, sure: true }, (v) => ({ do: 'finish', visit: v }), missing('visit'));
  }
  const enter =
    after("(?:fai\\w*|fe|laiss\\w*)[- ](?:(?:le|la|les|l') )?(?:r?entrer|passer|monter)") ??
    after("introdui\\w*|(?:r)?entrez?|qu'(?:il|elle) entre|(?:il|elle) peut entrer");
  if (enter) {
    if (!waiting.length) return missing('waiting');
    if (generalVisitor.test(enter.low)) return order({ do: 'admit', visit: waiting[0] });
    const found = find(enter.low, waiting, (v) => [v.visitorName, v.organisation]);
    if (found.items.length) return one(found, (v) => ({ do: 'admit', visit: v }), missing('waiting'));
    // Not at the door: someone of the ministry can still be called in.
    return one(targets(enter.low, w), (to) => ({ do: 'summon', to, urgency: 'normal' }), missing('waiting', enter.raw), false);
  }

  // ---- Instructions, written ----
  const tell =
    after('(?:dis|dit|dites|demand\\w*|rappel\\w*|ordonn\\w*|signal\\w*|ecri\\w*)(?= (?:a|au|aux)(?![a-z]))') ??
    after("(?:envoi\\w*|donn\\w*|nouvelle|cree\\w*)?(?: une| l')? ?instruction(?= (?:a|au|aux|pour)(?![a-z]))");
  if (tell) {
    const told = telling(tell, w);
    if (told) return told;
    return missing('person', part(tell, 0).raw.replace(/^(?:à la|à l'|à|aux?|pour)\s*/i, ''));
  }

  // ---- People ----
  const here = / (?:dans mon bureau|a mon bureau|au bureau|ici)$/;
  const urgency = (): SummonUrgency => (has(immediate) ? 'immediate' : has(urgent) ? 'urgent' : 'normal');
  const come =
    after(
      "(?:fai\\w*|fe)[- ](?:(?:moi|le|la) )?venir|convo\\w*|envoi\\w*[- ]moi|je (?:veux|voudrais|souhaite|dois) voir|j'ai besoin de voir|qu'on m'appelle",
    ) ?? (here.test(s.low) ? after('r?appel\\w*') : null);
  if (come) {
    const how = urgency();
    const who = without(without(come, urgent), here);
    return one(targets(who.low, w), (to) => ({ do: 'summon', to, urgency: how }), missing('person', who.raw));
  }

  const bring = after(
    "(?:apport|amen|ramen|port|donn|pass)\\w*[- ](?:(?:moi|nous) )?(?:le |la |les |l')?(?:dossier|courrier|parapheur|arrete|document)(?: (?:de|d'|du|des|sur))?",
  );
  if (bring) {
    const desk = w.folders.filter((f) => f.status === 'waiting' && f.hostId === w.office);
    const make = (f: SignFolder): Order => ({ do: 'bring', folder: f });
    if (!keyWords(bring.low).length) return one({ items: desk, sure: true }, make, missing('folder'));
    return one(
      find(bring.low, desk, (f) => [f.subject, f.fromNameFr]),
      make,
      missing('folder', bring.raw),
    );
  }

  const call = after(
    'r?appel(?:le|les|ler|lez|e|er|ez)?(?:[- ]moi)?|telephon\\w*(?: a| au)?|joindre|joins|contact\\w*|pass\\w*[- ]moi|(?:je (?:veux|voudrais|souhaite) )?parler (?:a|au|avec)|met\\w*[- ]moi en (?:ligne|contact|communication) avec',
  );
  if (call?.low) {
    const who = without(call, urgent);
    return one(targets(who.low, w), (to) => ({ do: 'call', to }), missing('person', who.raw));
  }

  // ---- Questions ----
  const goes = has(/^(?:ouvr|va |vas |aller |retour)/);
  if (!goes) {
    if (
      has(/(?:qui|combien|quelqu'un|visiteurs?|personnes?|gens).*(?:atten|patient|salle)|^(?:les )?visiteurs?$|salle d'attente/)
    ) {
      return order({ do: 'list', list: 'waiting' });
    }
    if (has(/(?:a|en attente de|pour) (?:signer|signature)|parapheurs?/)) return order({ do: 'list', list: 'sign' });
    if (has(/instructions?|(?:ou en|etat|suivi|avancement).*(?:tache|travail)/))
      return order({ do: 'list', list: 'instructions' });
  }
  if (
    has(
      /programme|agenda|journee|planning|(?:mes|des|les) (?:rendez.vous|rdv|audiences)|qu'est-ce (?:que j'ai|qui est prevu|qu'il y a)|j'ai quoi|je fais quoi/,
    )
  ) {
    const { day } = when(s, w.now);
    // « Ouvre l'agenda » is the page; « l'agenda de demain » is that day.
    if (day || !has(/^(?:ouvr|va |vas |aller |retour|affich|montr)\w*.*(?:agenda|planning)$/)) {
      return order({ do: 'list', list: 'day', day: day ?? startOfDay(w.now) });
    }
  }
  const look = after('(?:re)?cherch\\w*(?:[- ]moi)?|trouv\\w*(?:[- ]moi)?|ou est|qui est');
  if (look?.low) return order({ do: 'find', text: look.raw.replace(/^(?:la|le|les|l'|un|une)\s*/i, '') });

  const named = (name: RegExp) => new RegExp(`(?<![a-z])(?:${name.source})(?![a-z])`);
  const page = pages.find(([name]) => named(name).test(s.low));
  // « ouvre … », or the page's name alone; not any sentence that holds it.
  if (page && (goes || has(/^(?:affich|montr|voir)/) || !keyWords(without(s, named(page[0])).low).length))
    return order({ do: 'open', path: page[1] });

  return { kind: 'unknown', near: near(s.low) };
}

/** Who a sentence names: a desk, one close to the head, or anyone of the directory. */
function targets(slot: string, w: World): Found<Target> {
  const s = slot.replace(/^(?:a|au|aux) /, '');
  if (/secretariat|secretaire/.test(s) && !/general|particuli/.test(s)) {
    const other = /(?:du|de la|de) (?:sg|secretaire)|ministre/.exec(s);
    const desk: OfficeId = !other ? w.office : /ministre/.test(other[0]) ? 'minister' : 'sg';
    return { items: [{ desk }], sure: true };
  }
  if (/(?:secretariat|secretaire) (?:du|de la) (?:sg|secretaire general)/.test(s)) return { items: [{ desk: 'sg' }], sure: true };
  const people = w.people.filter((p) => p.active !== false && p.id !== w.me);
  const is = (words: string) => new RegExp(`^(?:(?:le|la|l'|mon|ma|notre|monsieur|madame) ?)*(?:${words})$`).test(s);
  const role = is('s[. ]?g|es+e? ?g(?:e|eai)?|secretaire generale?')
    ? 'secretaryGeneral'
    : is('dir ?cab|(?:directeur|directrice|chef) (?:de|du) cabinet')
      ? 'cabinetDirector'
      : is('ministre')
        ? 'minister'
        : null;
  if (role) {
    const held = people.filter((p) => p.role === role);
    if (held.length) return { items: held, sure: held.length === 1 };
  }
  return find(s, people, (p) => [p.fullName, p.titleFr]);
}

/** « … au Directeur des Arts de préparer le rapport pour lundi ». */
function telling(tell: Said, w: World): Heard | null {
  const start = /^(?:a la |a l'|a |aux? |pour )/.exec(tell.low)?.[0].length ?? 0;
  const s = part(tell, start);
  let to: Person[] = [];
  let sure = false;
  let what: Said | null = null;
  let options: Person[] = [];
  // The name ends where the work begins: the longest name that is someone's.
  for (const m of s.low.matchAll(/(?: (?=(?:de|d'|du|que|qu'il|qu'elle|qu'ils|pour|:)(?: |[a-z]))| ?: ?|$)/g)) {
    const who = part(s, 0, m.index);
    const found = several(who.low, w);
    if (!found) continue;
    options = found.length === 1 ? found[0].items : [];
    to = found.map((f) => f.items[0]);
    sure = found.every((f) => f.sure);
    what = part(s, m.index + m[0].length);
  }
  if (!what) return null;
  const instead = (order: Order, make: (p: Person) => Order): Heard =>
    options.length > 1 ? { kind: 'choose', options: options.slice(0, 4).map(make) } : { kind: 'order', order, sure };
  if (
    /^(?:de |d')?(?:venir|monter|passer(?: me voir)?|se presenter)(?! (?:a|au|avec|le|la|les) )/.test(what.low) &&
    to.length === 1
  ) {
    const urgency: SummonUrgency = immediate.test(what.low) ? 'immediate' : urgent.test(what.low) ? 'urgent' : 'normal';
    const summon = (p: Person): Order => ({ do: 'summon', to: p, urgency });
    return instead(summon(to[0]), summon);
  }
  const pressing = urgent.test(what.low);
  const job = pressing ? without(what, urgent) : what;
  // The date stays in the sentence: whoever receives it reads the same words.
  const deadline = /(?:pour|avant|d'ici(?: a)?|des) (?:(?:le |ce |la )?[a-z0-9' -]+)$/.exec(job.low);
  const until = deadline ? when(part(job, deadline.index), w.now) : null;
  const due = until?.day ? atMinute(until.day, until.minute ?? 17 * 60) : null;
  const title = job.raw.replace(/^(?:de |d'|que |qu'ils? |qu'elles? |: ?)/i, '').trim();
  if (!title) return { kind: 'missing', what: 'what', name: to[0].fullName };
  const instruct = (who: Person[]): Order => ({
    do: 'instruct',
    to: who,
    title: title[0].toUpperCase() + title.slice(1),
    due,
    urgent: pressing,
  });
  return instead(instruct(to), (p) => instruct([p]));
}
/** One name, or several joined by « et »; null when one of them is nobody. */
function several(who: string, w: World): Found<Person>[] | null {
  const people = (slot: string): Found<Person> => {
    const f = targets(slot, w);
    return { sure: f.sure, items: f.items.filter((x): x is Person => !isDeskTarget(x)) };
  };
  const whole = people(who);
  if (whole.items.length) return [whole];
  const parts = who.split(/ et (?:a la |a l'|a |aux? )?/);
  if (parts.length < 2) return null;
  const each = parts.map(people);
  return each.every((f) => f.items.length === 1) ? each : null;
}

const callings: [RegExp, RegExp][] = [
  [/ambassad|consul|charge d'affaires|diplomat/, /diplomat/],
  [/ministre|president|wali|hakem|gouverneur|maire|depute|senateur|directeur|secretaire|inspecteur|conseiller/, /officiel/],
  [/journalist|presse|radio|tele|redact/, /presse/],
  [/artiste|musicien|chanteu|poete|peintre|troupe|ensemble/, /artist/],
];
/** The visitor's category as far as the words tell it, else the plainest. */
function categoryFor(name: string, w: World): string {
  const known = [...w.appointments, ...w.visits].find((a) => a.categoryId && a.visitorName.toLowerCase() === name.toLowerCase());
  if (known) return known.categoryId;
  const low = said(name).low;
  const named = (what: RegExp) => w.categories.find((c) => what.test(said(c.nameFr).low))?.id;
  for (const [words, category] of callings) {
    const id = words.test(low) && named(category);
    if (id) return id;
  }
  return [...w.categories].sort((a, b) => a.priority - b.priority)[0]?.id ?? '';
}

function adding(about: Said, w: World): Heard {
  const pressing = urgent.test(about.low);
  let s = pressing ? without(about, urgent) : about;
  let subject = '';
  const topic =
    / (?:au sujet d[eu]s?|a propos d[eu]s?|concernant|sur|pour (?=(?:parler|discuter|signer|preparer|voir|le |la |les |l')(?!(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche|\d)))) ?/.exec(
      s.low,
    );
  const long = lasting(s, "pendant|durant|d'une duree de|d'une duree d'|pour|de|d'");
  // « de 10 heures » is when it starts, « de 30 minutes » how long it lasts.
  const lasts = long.minutes ? long : null;
  if (topic) {
    const tail = when(part(s, topic.index + topic[0].length), w.now).rest;
    subject = lasting(tail, 'pendant|durant').rest.raw;
  }
  if (lasts) s = lasts.rest;
  const { day, minute, rest } = when(s, w.now);
  let name = rest;
  const cut = / (?:au sujet d|a propos d|concernant |sur |pour )/.exec(` ${name.low}`);
  if (cut) name = part(name, 0, Math.max(0, cut.index - 1) + (cut.index ? 1 : 0));
  const who = name.raw
    .replace(/^(?:avec|pour)\s+/i, '')
    .replace(/^(?:le|la)\s+(?=\S)/i, '')
    .trim();
  if (!who) return { kind: 'missing', what: 'person', name: '' };
  const date = day ?? (minute !== undefined ? soonest(minute, w.now) : null);
  const label = who[0].toUpperCase() + who.slice(1);
  return {
    kind: 'order',
    sure: true,
    order: {
      do: 'add',
      name: label,
      day: date,
      start: date && minute !== undefined ? atMinute(date, minute) : null,
      minutes: lasts?.minutes ?? 30,
      subject: subject && subject[0].toUpperCase() + subject.slice(1),
      categoryId: categoryFor(label, w),
      urgent: pressing,
    },
  };
}
/** An hour without a day: today, or tomorrow once it is past. */
const soonest = (minute: number, now: Date) => {
  const today = startOfDay(now);
  return atMinute(today, minute) > now ? today : new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1);
};

/** The three examples that look most like what was heard. */
function near(text: string): string[] {
  const words = keyWords(text);
  const all = [...examples.people, ...examples.agenda, ...examples.work];
  const score = (e: string) => {
    const theirs = keyWords(e);
    return words.reduce((sum, w) => sum + Math.max(0, ...theirs.map((x) => (alike(w, x) > 0.6 ? alike(w, x) : 0))), 0);
  };
  return all
    .map((e, i) => ({ e, i, s: score(e) }))
    .sort((a, b) => b.s - a.s || a.i - b.i)
    .slice(0, 3)
    .map((x) => x.e);
}
