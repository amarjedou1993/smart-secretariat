import { addDays, addMinutes, startOfDay } from '../lib/time';
import type {
  AudienceRequest,
  Directorate,
  FolderPriority,
  Instruction,
  OfficeId,
  Person,
  SignFolder,
  Summon,
  Visit,
} from './models';

/**
 * Two months of invented activity, never today, so the figures have
 * something to say: the waits shorten week after week, and the arts
 * directorate is slower than the others. The same at every load.
 */
export function demoHistory(now: Date, people: Person[], directorates: Directorate[]) {
  let seed = 42;
  const random = () => {
    seed = (seed * 1_103_515_245 + 12_345) % 2_147_483_648;
    return seed / 2_147_483_648;
  };
  const upTo = (n: number) => Math.floor(random() * n);
  const one = <T>(list: T[]) => list[upTo(list.length)];
  const today = startOfDay(now);
  const staff = people.filter((p) => !['minister', 'secretaryGeneral'].includes(p.role));
  const visits: Visit[] = [];
  const summons: Summon[] = [];
  const instructions: Instruction[] = [];
  const folders: SignFolder[] = [];
  const audiences: AudienceRequest[] = [];
  let n = 0;
  const id = (kind: string) => `hist-${kind}-${n++}`;
  const visitors: [string, string, string | null][] = [
    ['Mohamed Vall Ould Cheikh', 'official', 'Wilaya du Trarza'],
    ['Aminetou Mint Brahim', 'citizen', null],
    ['Sidi Ould Ahmed', 'artist', 'Troupe Tidinit'],
    ['Mariem Mint Salem', 'press', 'Agence nationale de presse'],
    ["S.E. l'Ambassadeur", 'diplomat', 'Corps diplomatique'],
    ['Vatimetou Mint Abdel', 'official', 'Musée national'],
  ];
  const subjects = [
    "Rapport trimestriel d'activité",
    'Convention de partenariat culturel',
    'Programme du festival régional',
    'Note sur la restauration des manuscrits',
    'Ordre de mission',
    'Budget de la saison culturelle',
    "Projet d'arrêté",
  ];
  const length = 60;
  for (let back = length; back >= 1; back--) {
    const day = addDays(today, -back);
    if (day.getDay() === 0 || day.getDay() === 6) continue;
    const at = (from: number, to: number) => addMinutes(day, from * 60 + upTo((to - from) * 60));
    const early = back / length;
    for (const hostId of ['minister', 'minister', 'sg'] as OfficeId[]) {
      for (let i = hostId === 'sg' ? 1 + upTo(2) : 1 + upTo(3); i > 0; i--) {
        const [visitorName, categoryId, organisation] = one(visitors);
        const arrivedAt = at(9, 13);
        const wait = Math.round((categoryId === 'diplomat' ? 4 : 10 + 30 * early) + upTo(18));
        visits.push({ id: id('v'), hostId, visitorName, organisation, categoryId, arrivedAt, admittedAt: addMinutes(arrivedAt, wait), status: 'done', rank: 1000 });
      }
    }
    for (let i = 1 + upTo(3); i > 0; i--) {
      const p = one(staff);
      const createdAt = at(9, 16);
      summons.push({ id: id('s'), hostId: 'minister', toPersonId: p.id, toName: p.fullName, fromName: 'Monsieur le Ministre', urgency: 'normal', createdAt, status: 'arrived', respondedAt: addMinutes(createdAt, 1 + upTo(9)) });
    }
    if (upTo(2)) {
      const p = one(staff);
      const createdAt = at(9, 17);
      const dueAt = addDays(createdAt, 3 + upTo(6));
      const slow = upTo(10) < (p.directorateId === 'arts' ? 5 : 1);
      const updatedAt = addMinutes(dueAt, slow ? 600 + upTo(3600) : -60 - upTo(2 * 1440));
      if (updatedAt < today) {
        instructions.push({ id: id('i'), hostId: 'minister', groupId: id('g'), title: one(subjects), toPersonId: p.id, toName: p.fullName, fromName: 'Monsieur le Ministre', priority: 'normal', dueAt, createdAt, updatedAt, status: 'validated' });
      }
    }
    for (let i = 1 + upTo(2); i > 0; i--) {
      const d = one(directorates);
      const receivedAt = at(8, 15);
      const decidedAt = addMinutes(receivedAt, 120 + upTo(46 * 60));
      folders.push({ id: id('f'), hostId: 'minister', subject: one(subjects), fromDirectorateId: d.id, fromNameFr: d.nameFr, fromNameAr: d.nameAr, priority: (upTo(10) < 7 ? 'normal' : 'urgent') as FolderPriority, receivedAt, receivedBy: 'Secrétariat du SG', status: 'handedBack', decidedAt, handedBackAt: addMinutes(decidedAt, 60 + upTo(1200)), visaAt: addMinutes(receivedAt, 60), visaBy: 'Ahmed Salem Ould Mohamed' });
    }
    if (!upTo(3)) {
      const p = one(staff);
      const createdAt = at(9, 16);
      audiences.push({ id: id('a'), hostId: 'minister', kind: 'audience', fromUid: `hist-${p.id}`, fromPersonId: p.id, fromName: p.fullName, fromTitleFr: p.titleFr, fromTitleAr: p.titleAr, subject: one(subjects), urgent: false, minutes: 30, preferred: [], createdAt, status: upTo(5) ? 'accepted' : 'declined', decidedBy: 'Monsieur le Ministre', decidedAt: addMinutes(createdAt, 60 + upTo(2000)), organIds: [], attendeeIds: [] });
    }
  }
  return { visits, summons, instructions, folders, audiences };
}
