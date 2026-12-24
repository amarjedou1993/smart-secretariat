import type { ReactNode } from 'react';
import { usePeople, usePresence, useVisitorCategories } from '../../app/data';
import type { Person, Presence } from '../../data/models';
import { type I18n, useI18n } from '../../i18n';
import { facts } from '../../lib/facts';
import { isDeskTarget, type Order, type Target } from '../../lib/spoken/orders';
import {
  BellRingingIcon,
  CalendarBlankIcon,
  CalendarPlusIcon,
  CalendarXIcon,
  CheckCircleIcon,
  ClipboardTextIcon,
  ClockCounterClockwiseIcon,
  DeskIcon,
  HandWavingIcon,
  MoonIcon,
  PhoneIcon,
  SignatureIcon,
  SignInIcon,
  ProhibitIcon,
} from '../../ui/icons';
import type { Icon } from '../../ui/glyph';
import { categoryIcon, categoryTone, Portrait, Tile, type Tone } from '../../ui/kit';
import { VisitorPhoto } from '../vip';

/** An order as one sees it: what will be done, to whom, and when. */
export interface Face {
  /** « Appeler », « Faire entrer »… */
  verb: string;
  icon: Icon;
  tone: Tone;
  title: string;
  lines: string[];
  picture?: ReactNode;
  /** A sentence to read again rather than a name. */
  text?: boolean;
}

export function useFace() {
  const i18n = useI18n();
  const people = usePeople().data ?? [];
  const presence = usePresence();
  const { byId } = useVisitorCategories();
  return (o: Order): Face => faceOf(o, i18n, people, presence, (id) => byId.get(id));
}

function faceOf(
  o: Order,
  { t, pick, dayTime, longDay, hm, duration }: I18n,
  people: Person[],
  presence: Record<string, Presence>,
  category: (id: string) => Parameters<typeof categoryIcon>[0],
): Face {
  const portrait = (p: Person) => <Portrait person={p} name={p.fullName} presence={presence[p.id]} />;
  const whom = (to: Target) =>
    isDeskTarget(to)
      ? {
          title: t(to.desk === 'sg' ? 'callDeskSg' : 'callDeskMinister'),
          lines: [],
          picture: <Tile icon={DeskIcon} tone="people" big />,
        }
      : { title: to.fullName, lines: [pick(to.titleFr, to.titleAr)], picture: portrait(to) };
  const visitor = (v: { categoryId: string; photo?: string | null }) => {
    const c = category(v.categoryId);
    return v.photo ? <VisitorPhoto photo={v.photo} /> : <Tile icon={categoryIcon(c)} tone={categoryTone(c)} big />;
  };
  switch (o.do) {
    case 'call':
      return { verb: t('spokenCall'), icon: PhoneIcon, tone: 'ok', ...whom(o.to) };
    case 'summon':
      return {
        verb: t(o.urgency === 'normal' ? 'spokenSummon' : o.urgency === 'urgent' ? 'spokenSummonUrgent' : 'spokenSummonNow'),
        icon: BellRingingIcon,
        tone: o.urgency === 'normal' ? 'people' : 'urgent',
        ...whom(o.to),
      };
    case 'withdraw': {
      const p = people.find((x) => x.id === o.summon.toPersonId);
      return {
        verb: t('spokenWithdraw'),
        icon: ProhibitIcon,
        tone: 'urgent',
        ...(p ? whom(p) : { title: o.summon.toName, lines: [] }),
      };
    }
    case 'admit':
    case 'finish':
      return {
        verb: t(o.do === 'admit' ? 'spokenAdmit' : 'spokenFinish'),
        icon: o.do === 'admit' ? SignInIcon : CheckCircleIcon,
        tone: 'ok',
        title: o.visit.visitorName,
        lines: [facts([o.visit.organisation]), o.visit.purpose ?? ''].filter(Boolean),
        picture: visitor(o.visit),
      };
    case 'available':
      return {
        verb: '',
        icon: o.on ? HandWavingIcon : MoonIcon,
        tone: o.on ? 'ok' : 'violet',
        title: t(o.on ? 'spokenAvailable' : 'spokenUnavailable'),
        lines: [t(o.on ? 'spokenAvailableHint' : 'spokenUnavailableHint')],
        picture: <Tile icon={o.on ? HandWavingIcon : MoonIcon} tone={o.on ? 'ok' : 'violet'} big />,
      };
    case 'add':
      return {
        verb: t('spokenAdd'),
        icon: CalendarPlusIcon,
        tone: 'agenda',
        title: o.name,
        lines: [o.start ? facts([dayTime(o.start), duration(o.minutes)]) : o.day ? longDay(o.day) : '', o.subject].filter(
          Boolean,
        ),
        picture: visitor(o),
      };
    case 'move':
      return {
        verb: t('spokenMove'),
        icon: ClockCounterClockwiseIcon,
        tone: 'agenda',
        title: o.appointment.visitorName,
        lines: [
          dayTime(o.start),
          t('spokenFrom', {
            when: sameDate(o.start, o.appointment.start) ? hm(o.appointment.start) : dayTime(o.appointment.start),
          }),
        ],
        picture: o.appointment.categoryId ? visitor(o.appointment) : <Tile icon={CalendarBlankIcon} tone="agenda" big />,
      };
    case 'cancel':
      return {
        verb: t('spokenCancel'),
        icon: CalendarXIcon,
        tone: 'urgent',
        title: o.appointment.visitorName,
        lines: [dayTime(o.appointment.start)],
        picture: o.appointment.categoryId ? visitor(o.appointment) : <Tile icon={CalendarBlankIcon} tone="agenda" big />,
      };
    case 'accept':
    case 'decline': {
      const p = people.find((x) => x.id === o.request.fromPersonId);
      return {
        verb: t(o.do === 'accept' ? 'spokenAccept' : 'spokenDecline'),
        icon: o.do === 'accept' ? HandWavingIcon : ProhibitIcon,
        tone: o.do === 'accept' ? 'people' : 'urgent',
        title: o.request.fromName,
        lines: [o.request.subject],
        picture: p && portrait(p),
      };
    }
    case 'instruct': {
      const [first] = o.to;
      return {
        verb: t('spokenInstruct'),
        icon: ClipboardTextIcon,
        tone: 'instructions',
        title: o.title,
        text: true,
        lines: [o.to.map((p) => p.fullName).join(', '), o.due ? t('spokenDue', { when: dayTime(o.due) }) : ''].filter(Boolean),
        picture: o.to.length === 1 ? portrait(first) : undefined,
      };
    }
    case 'bring':
      return {
        verb: t('spokenBring'),
        icon: SignatureIcon,
        tone: 'folders',
        title: o.folder.subject,
        text: true,
        lines: [pick(o.folder.fromNameFr, o.folder.fromNameAr)],
        picture: <Tile icon={SignatureIcon} tone="folders" big />,
      };
    default:
      return { verb: '', icon: CalendarBlankIcon, tone: 'muted', title: '', lines: [] };
  }
}
const sameDate = (a: Date, b: Date) => a.toDateString() === b.toDateString();
