import type { AppModule } from '../../data/models';
import type { Icon } from '../../ui/glyph';
import {
  BuildingsIcon,
  ChartBarIcon,
  ClipboardTextIcon,
  HandWavingIcon,
  MicrophoneIcon,
  MicrophoneStageIcon,
  PhoneIcon,
  SignatureIcon,
  StarAndCrescentIcon,
  SunHorizonIcon,
  TelevisionIcon,
  UserCircleGearIcon,
  UsersFourIcon,
} from '../../ui/icons';
import type { Tone } from '../../ui/kit';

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
  spoken: 'moduleSpoken',
};
export const moduleBody = (m: AppModule) => `module${m.charAt(0).toUpperCase()}${m.slice(1)}Body`;

/** The drawing and colour of each module, as in the Android app. */
export const moduleLook: Record<AppModule, [Icon, Tone]> = {
  folders: [SignatureIcon, 'people'],
  audiences: [HandWavingIcon, 'people'],
  instructions: [ClipboardTextIcon, 'people'],
  meetings: [UsersFourIcon, 'people'],
  brief: [SunHorizonIcon, 'people'],
  organs: [BuildingsIcon, 'people'],
  sgOffice: [UserCircleGearIcon, 'people'],
  performance: [ChartBarIcon, 'people'],
  protocol: [StarAndCrescentIcon, 'agenda'],
  wall: [TelevisionIcon, 'progress'],
  calls: [PhoneIcon, 'ok'],
  speeches: [MicrophoneStageIcon, 'instructions'],
  spoken: [MicrophoneIcon, 'progress'],
};
