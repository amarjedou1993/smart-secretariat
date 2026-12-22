import type { OfficeId, Role } from './models';

/**
 * What each role sees (same rules as Role in lib/data/models.dart). This only
 * decides what the screens offer: the server (Firestore rules, then the
 * ministry's API) checks every read and write again.
 */
export const isPrincipal = (r: Role) =>
  r === 'minister' || r === 'secretaryGeneral';
export const isDesk = (r: Role) => r === 'secretariat' || r === 'sgSecretariat';

/** The office a role works for; null: both, with a switch. */
export function officeOf(r: Role): OfficeId | null {
  if (r === 'minister' || r === 'secretariat') return 'minister';
  if (r === 'secretaryGeneral' || r === 'sgSecretariat') return 'sg';
  return null;
}

export const canReceiveVisitors = (r: Role) =>
  isDesk(r) || r === 'reception' || r === 'superAdmin';
export const canManageAgenda = (r: Role) =>
  isPrincipal(r) || isDesk(r) || r === 'superAdmin';
export const seesVisitors = (r: Role) => canReceiveVisitors(r) || isPrincipal(r);
export const isStaff = (r: Role) =>
  ['secretaryGeneral', 'director', 'deputyDirector', 'adviser', 'chargeDeMission', 'cabinetDirector'].includes(r);
export const onlyMySpace = (r: Role) => isStaff(r) && r !== 'secretaryGeneral';
export const seesDirectory = (r: Role) => !onlyMySpace(r) && r !== 'wallScreen';
export const handlesAudiences = (r: Role) =>
  isPrincipal(r) || isDesk(r) || r === 'superAdmin';

/** Calls people of the ministry to the office. */
export const canSummon = (r: Role) => isPrincipal(r) || isDesk(r) || r === 'superAdmin';
export const canManageDirectory = (r: Role) => r === 'secretariat' || r === 'superAdmin';

export const deskOf = (o: OfficeId): Role =>
  o === 'sg' ? 'sgSecretariat' : 'secretariat';
export const principalOf = (o: OfficeId): Role =>
  o === 'sg' ? 'secretaryGeneral' : 'minister';

/** A new person's role follows the category (roleForCategory in Flutter). */
export const roleForCategory = (id: string): Role =>
  ({ sg: 'secretaryGeneral', director: 'director', deputy: 'deputyDirector', mission: 'chargeDeMission' } as const)[
    id as 'sg'
  ] ?? 'adviser';

export const roleKey: Record<Role, string> = {
  minister: 'roleMinister',
  secretariat: 'roleSecretariat',
  reception: 'roleReception',
  secretaryGeneral: 'roleSecretaryGeneral',
  director: 'roleDirector',
  deputyDirector: 'roleDeputyDirector',
  adviser: 'roleAdviser',
  chargeDeMission: 'roleChargeDeMission',
  superAdmin: 'roleSuperAdmin',
  sgSecretariat: 'roleSgSecretariat',
  wallScreen: 'roleWallScreen',
  cabinetDirector: 'roleCabinetDirector',
};
