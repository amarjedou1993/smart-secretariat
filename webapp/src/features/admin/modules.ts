import type { AppModule } from '../../data/models';

/** The words of each module, by its key in lib/l10n. */
export const moduleName: Record<AppModule, string> = {
  folders: 'navFolders',
  audiences: 'navAudiences',
  instructions: 'navInstructions',
  meetings: 'navMeetings',
  brief: 'navBrief',
  organs: 'organsTitle',
  sgOffice: 'moduleSgOffice',
  performance: 'navPerformance',
  protocol: 'moduleProtocol',
  wall: 'moduleWall',
  calls: 'navCalls',
  speeches: 'moduleSpeeches',
};
export const moduleBody = (m: AppModule) => `module${m.charAt(0).toUpperCase()}${m.slice(1)}Body`;
