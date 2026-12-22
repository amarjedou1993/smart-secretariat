import type { Icon } from '../ui/glyph';
import {
  CaretRightIcon,
  BellRingingIcon,
  BookOpenTextIcon,
  CalendarBlankIcon,
  ClipboardTextIcon,
  FileDashedIcon,
  FilePdfIcon,
  SignatureIcon,
  SignInIcon,
  UsersFourIcon,
  XIcon,
} from '../ui/icons';
import { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router';
import { useNow } from '../app/clock';
import {
  useAudiences,
  useAvailable,
  useFolders,
  useMeetings,
  useMyInstructions,
  useMyMeetings,
  useNotices,
  useSettings,
  useSummons,
  useAppointments,
  useToday,
  useVisitorCategories,
  useVisits,
} from '../app/data';
import { useRights, useRing, useSpeechEvents, useVersions } from '../app/entrusted';
import { useSession, useUser } from '../app/session';
import { instructionName, noticeText } from '../app/words';
import { isVisit, sharedAppointment, sharedMeeting } from '../data/events';
import {
  type AlertType,
  type Appointment,
  endOf,
  isMeetingLive,
  type OfficeId,
  type SharedEvent,
  type Speech,
  type Visit,
} from '../data/models';
import { canManageAgenda, isDesk, isPrincipal } from '../data/roles';
import { useI18n } from '../i18n';
import { hush } from '../lib/sounds';
import { minute } from '../lib/time';
import { Button, categoryIcon, CategoryPill, categoryTone, Pill, Tile, type Tone, useAct } from '../ui/kit';
import { KindPill, UrgentPill } from './events';
import { SpeechReader } from './speeches/speech';
import { AlertStage } from './stage';
import { summonState } from './summons';
import { DelegationList } from './vip';

/** Begun and not answered: it leaves by itself after this. */
const lingers = 5;
const speechLead = 30;

interface Banner {
  id: string;
  icon: Icon;
  tone: Tone;
  title: string;
  body: string;
  seconds: number;
  to?: string;
  act?: { label: string; icon: Icon; run: () => void };
}
interface Reminder {
  /** One per event and start time: an event that moves reminds again. */
  key: string;
  event: SharedEvent;
  alert: AlertType;
  visit?: Appointment;
}

/** Calls [onChange] for what is new or changed since the first list. */
function useChanges<T extends { id: string }>(
  list: T[] | undefined,
  scope: string,
  onChange: (item: T, before: T | undefined) => void,
) {
  const seen = useRef<{ scope: string; items: Map<string, T> } | null>(null);
  const latest = useRef(onChange);
  useEffect(() => {
    latest.current = onChange;
  });
  useEffect(() => {
    if (!list) return;
    const known = seen.current?.scope === scope ? seen.current.items : null;
    seen.current = {
      scope,
      items: new Map([...(known ?? []), ...list.map((x) => [x.id, x] as const)]),
    };
    if (known) for (const x of list) latest.current(x, known.get(x.id));
  }, [list, scope]);
}

/**
 * What rings by itself, above every page: the event about to start, and a
 * line for what cannot wait in the bell. The heads of office hear only that.
 */
export function Alerts() {
  const { t } = useI18n();
  const [banners, setBanners] = useState<Banner[]>([]);
  const show = (b: Banner) => setBanners((all) => [...all.filter((x) => x.id !== b.id), b].slice(-3));
  const close = (id: string) => setBanners((all) => all.filter((x) => x.id !== id));
  const [special, setSpecial] = useState<Visit | null>(null);
  useNews(show, setSpecial);
  const reminders = useReminders();
  const [reading, setReading] = useState<Speech | null>(null);
  const any = reminders.due.length + banners.length > 0;
  const layer = useRef<HTMLDivElement>(null);
  const top = [...reminders.due.map((r) => r.key), ...banners.map((b) => b.id)].join();
  useEffect(() => {
    // On top of an open window too; shown again, it comes to the front.
    const el = layer.current;
    if (!el?.showPopover) return;
    if (el.matches(':popover-open')) el.hidePopover();
    if (top) el.showPopover();
  }, [top]);
  return (
    <>
      <div ref={layer} popover="manual" className="alerts" role="region" aria-label={t('notices')} hidden={!any}>
        {reminders.due.map((r) => (
          <ReminderCard
            key={r.key}
            reminder={r}
            lead={reminders.lead}
            onRead={setReading}
            onDone={() => reminders.close(r)}
            onSnooze={() => reminders.snooze(r)}
          />
        ))}
        {banners.map((b) => (
          <BannerCard key={b.id} banner={b} onClose={() => close(b.id)} />
        ))}
      </div>
      {special && <SpecialArrival key={special.id} visit={special} onDone={() => setSpecial(null)} />}
      {reading && <SpeechReader speech={reading} onClose={() => setReading(null)} />}
    </>
  );
}

/** A VIP or a diplomat has come: the whole screen, and a chime that insists. */
function SpecialArrival({ visit: v, onDone }: { visit: Visit; onDone: () => void }) {
  const { t, hm, pick } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const ring = useRing();
  const c = useVisitorCategories().byId.get(v.categoryId);
  const latest = useRef(ring);
  useEffect(() => {
    latest.current = ring;
  });
  useEffect(() => {
    // One chime is easy to miss in a meeting: five more, 8 s apart.
    latest.current('vip');
    let left = 5;
    const again = setInterval(() => {
      latest.current('vip');
      if (!--left) clearInterval(again);
    }, 8000);
    return () => {
      clearInterval(again);
      hush();
    };
  }, []);
  // Received or gone meanwhile: nothing left to answer.
  const waiting = useVisits().data?.some((x) => x.id === v.id && x.status === 'waiting') ?? true;
  if (!waiting) return null;
  return (
    <AlertStage
      icon={c ? categoryIcon(c) : SignInIcon}
      tone={c ? categoryTone(c) : 'violet'}
      kicker={t('arrivalTitle', { category: v.categoryDetail || (c ? pick(c.nameFr, c.nameAr) : '') })}
      title={v.visitorName}
      subtitle={v.organisation}
      facts={[t('arrivedAt', { time: hm(v.arrivedAt) }), v.purpose]}
      photo={v.photo}
      footer={<DelegationList members={v.delegation} />}
      onLater={onDone}
    >
      <Button
        tall
        wide
        icon={SignInIcon}
        onClick={() => {
          onDone();
          void act(() => api.admit(v));
        }}
      >
        {t('admit')}
      </Button>
      <Button tall wide kind="ghost" onClick={onDone}>
        {t('later')}
      </Button>
    </AlertStage>
  );
}

function BannerCard({ banner: b, onClose }: { banner: Banner; onClose: () => void }) {
  const { t } = useI18n();
  const go = useNavigate();
  const [held, setHeld] = useState(false);
  const latest = useRef(onClose);
  useEffect(() => {
    latest.current = onClose;
  });
  useEffect(() => {
    // Someone is reading it, or reaching for its button: it stays.
    if (held) return;
    const wait = setTimeout(() => latest.current(), b.seconds * 1000);
    return () => clearTimeout(wait);
  }, [held, b.seconds]);
  return (
    <article
      className={`alert tone-${b.tone}`}
      role="status"
      onPointerEnter={() => setHeld(true)}
      onPointerLeave={() => setHeld(false)}
      onFocus={() => setHeld(true)}
      onBlur={() => setHeld(false)}
    >
      <Tile icon={b.icon} tone={b.tone} />
      <div>
        <p className="alert-title">{b.title}</p>
        <p className="body" dir="auto">
          {b.body}
        </p>
        {(b.act || b.to) && (
          <button
            type="button"
            className="link"
            onClick={() => {
              onClose();
              if (b.act) b.act.run();
              else void go(b.to!);
            }}
          >
            {b.act?.label ?? t('notifOpen')}
            {b.act ? (
              <b.act.icon size={16} className="flip" aria-hidden />
            ) : (
              <CaretRightIcon size={14} className="flip" aria-hidden />
            )}
          </button>
        )}
      </div>
      <button type="button" className="dots" aria-label={t('close')} onClick={onClose}>
        <XIcon size={18} aria-hidden />
      </button>
    </article>
  );
}

// ---- The events about to start ------------------------------------------------

function useReminders() {
  const user = useUser();
  const now = useNow();
  const ring = useRing();
  const lead = useSettings().reminderMinutes;
  const cats = useVisitorCategories().byId;
  const agenda = useAppointments(useToday(), 1, canManageAgenda(user.role)).data ?? [];
  const mine = useMyMeetings().data ?? [];
  const office = useMeetings().data ?? [];
  /** Answered for good, or until a time. */
  const [quiet, setQuiet] = useState<Record<string, number>>({});
  const [shown, setShown] = useState<ReadonlySet<string>>(new Set());

  const all: Reminder[] = [
    ...[...new Map([...mine, ...(isPrincipal(user.role) ? office : [])].map((m) => [m.id, m])).values()]
      .filter((m) => {
        const me = m.invitees.find((i) => i.personId === user.personId)?.response;
        // Whoever is not going is left in peace.
        return !m.cancelled && me !== 'absent' && me !== 'represented';
      })
      .map(
        (m): Reminder => ({
          key: `${m.id}@${m.start.getTime()}`,
          event: sharedMeeting(m),
          alert: m.urgent ? 'urgent' : 'meeting',
        }),
      ),
    ...(canManageAgenda(user.role) ? agenda : [])
      .filter((a) => a.status === 'scheduled')
      .map(
        (a): Reminder => ({
          key: `${a.id}@${a.start.getTime()}`,
          event: sharedAppointment(a),
          alert: a.urgent ? 'urgent' : !isVisit(a) ? 'protocol' : cats.get(a.categoryId)?.alert === 'special' ? 'vip' : 'meeting',
          visit: isVisit(a) ? a : undefined,
        }),
      ),
  ];
  const due = all
    .filter(({ key, event: { start } }) => {
      const left = (start.getTime() - now.getTime()) / minute;
      // One that had begun before this page was opened is no news.
      return left <= lead && (left >= 0 || (left > -lingers && shown.has(key))) && (quiet[key] ?? 0) <= now.getTime();
    })
    .sort((a, b) => a.event.start.getTime() - b.event.start.getTime());

  const fresh = due.filter((r) => !shown.has(r.key));
  const freshKeys = fresh.map((r) => r.key).join();
  const latest = useRef(ring);
  useEffect(() => {
    latest.current = ring;
  });
  const strongest = fresh.find((r) => r.alert === 'urgent') ?? fresh[0];
  const alert = strongest?.alert;
  useEffect(() => {
    if (!freshKeys || !alert) return;
    latest.current(alert);
    setShown((s) => new Set([...s, ...freshKeys.split(',')]));
  }, [freshKeys, alert]);

  const put = (r: Reminder, until: number) => {
    hush();
    setQuiet((q) => ({ ...q, [r.key]: until }));
  };
  return {
    lead,
    due,
    close: (r: Reminder) => put(r, Infinity),
    snooze: (r: Reminder) => {
      put(r, now.getTime() + 5 * minute);
      setShown((s) => new Set([...s].filter((k) => k !== r.key)));
    },
  };
}

/** « Dans 10 min »: a ring that empties, and the speech at hand. */
function ReminderCard({
  reminder: { event: e, visit },
  lead,
  onRead,
  onDone,
  onSnooze,
}: {
  reminder: Reminder;
  lead: number;
  onRead: (s: Speech) => void;
  onDone: () => void;
  onSnooze: () => void;
}) {
  const { t, range } = useI18n();
  const cats = useVisitorCategories().byId;
  const [speech] = useVersions(e);
  const reads = useRightsTo(e.hostId);
  const missing = !speech && e.speechWanted && reads;
  const [at, setAt] = useState(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setAt(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);
  const left = Math.max(0, Math.round((e.start.getTime() - at) / 1000));
  const tone: Tone = e.urgent ? 'urgent' : 'accent';
  return (
    <article className={`alert remind tone-${tone}`} aria-label={e.title}>
      <div className="remind-top">
        <span className="countdown" aria-hidden>
          <svg viewBox="0 0 64 64">
            <circle cx="32" cy="32" r="29" pathLength="1" />
            <circle cx="32" cy="32" r="29" pathLength="1" strokeDasharray={`${Math.min(1, left / (lead * 60))} 1`} />
          </svg>
          {left ? (
            <b dir="ltr">
              {Math.floor(left / 60)}:{String(left % 60).padStart(2, '0')}
            </b>
          ) : (
            <BellRingingIcon size={24} weight="fill" />
          )}
        </span>
        <div>
          <p className={`alert-title tone-${tone}`} role="status">
            {left ? t('reminderIn', { n: Math.ceil(left / 60) }) : t('reminderNow')}
          </p>
          <h2 dir="auto">{e.title}</h2>
          <p className="muted small">{[range(e.start, endOf(e)), e.location].filter(Boolean).join(' · ')}</p>
        </div>
      </div>
      <p className="chips">
        {visit ? (
          <CategoryPill category={cats.get(visit.categoryId)} detail={visit.categoryDetail} />
        ) : (
          <KindPill kind={e.meeting ? undefined : e.kind} />
        )}
        {e.urgent && <UrgentPill />}
        {missing && (
          <Pill tone="urgent" icon={FileDashedIcon}>
            {t('speechMissing')}
          </Pill>
        )}
      </p>
      {speech && (
        <Button wide icon={BookOpenTextIcon} onClick={() => onRead(speech)}>
          {t('speechRead')}
        </Button>
      )}
      <div className="remind-acts">
        {left > 5 * 60 && (
          <Button kind="ghost" onClick={onSnooze}>
            {t('reminderSnooze')}
          </Button>
        )}
        <Button kind={speech ? 'outline' : 'primary'} onClick={onDone}>
          {t('reminderOk')}
        </Button>
      </div>
    </article>
  );
}

// ---- What just happened ---------------------------------------------------------

function useNews(show: (b: Banner) => void, arrive: (v: Visit) => void) {
  const i18n = useI18n();
  const { t, dayTime, pick } = i18n;
  const { api, office } = useSession();
  const user = useUser();
  const act = useAct();
  const ring = useRing();
  const cats = useVisitorCategories().byId;
  const available = useAvailable();
  const chief = isPrincipal(user.role);
  const scope = `${user.uid}/${office}`;

  useChanges(useVisits().data, scope, (v, before) => {
    if (before || !chief || v.status !== 'waiting') return;
    const c = cats.get(v.categoryId);
    const special = c?.alert === 'special';
    // Unavailable: only VIP and urgent arrivals come through.
    if (!special && !v.urgent && !available) return;
    if (special) return arrive(v);
    if (v.urgent) ring('urgent');
    show({
      id: v.id,
      icon: SignInIcon,
      tone: v.urgent ? 'urgent' : 'accent',
      title: t('arrivalTitle', {
        category: v.categoryDetail || (c ? pick(c.nameFr, c.nameAr) : ''),
      }),
      body: [v.visitorName, v.organisation].filter(Boolean).join(' · '),
      seconds: v.urgent ? 60 : 10,
      act: {
        label: t('admit'),
        icon: SignInIcon,
        run: () => void act(() => api.admit(v)),
      },
    });
  });

  useChanges(useNotices().data, scope, (n, before) => {
    if (before || n.read) return;
    const speech = n.kind === 'speechAdded' || n.kind === 'speechMissing';
    // The rest of what changed waits in the bell.
    if (!speech && !n.urgent) return;
    const missing = n.kind === 'speechMissing';
    if (missing || n.urgent) ring('urgent');
    else if (!chief) ring('update');
    show({
      id: missing ? `speech-${n.appointmentId}` : n.id,
      icon: missing ? FileDashedIcon : speech ? FilePdfIcon : CalendarBlankIcon,
      tone: missing || n.urgent ? 'urgent' : 'ok',
      title: t(missing ? 'speechMissing' : speech ? 'navSpeeches' : 'navAgenda'),
      body: noticeText(n, i18n),
      seconds: missing || n.urgent ? 40 : 12,
      to: speech ? '/speeches' : '/agenda',
    });
  });

  useChanges(useFolders().data, scope, (f, before) => {
    if (before || !chief || f.status !== 'waiting' || f.hostId !== office || f.priority !== 'veryUrgent') return;
    ring('urgent');
    show({
      id: f.id,
      icon: SignatureIcon,
      tone: 'urgent',
      title: t('alertFolderVeryUrgent'),
      body: `${f.subject} · ${pick(f.fromNameFr, f.fromNameAr)}`,
      seconds: 40,
      to: `/folders?id=${f.id}`,
    });
  });

  useChanges(useAudiences().data, scope, (r, before) => {
    if (before || r.status !== 'pending' || r.kind !== 'meeting' || !r.urgent) return;
    ring('urgent');
    show({
      id: r.id,
      icon: UsersFourIcon,
      tone: 'urgent',
      title: t('urgentMeetingRequest'),
      body: `${r.fromName} · ${r.subject}`,
      seconds: 40,
      to: `/audiences?id=${r.id}`,
    });
  });

  // The person called in answers.
  useChanges(useSummons().data, scope, (s, before) => {
    if (!before || before.status === s.status || (!chief && !isDesk(user.role))) return;
    if (s.toDesk ? !chief : s.toPersonId === user.personId) return;
    if (s.status !== 'coming' && s.status !== 'delayed' && s.status !== 'unavailable') return;
    const [word, tone, icon] = summonState(s);
    ring('update');
    show({
      id: `${s.id}-${s.status}`,
      icon,
      tone,
      title: t('summonReplyTitle'),
      body: t('summonReplyBody', {
        name: s.toName,
        status: t(word, { minutes: s.etaMinutes ?? 10 }),
      }),
      seconds: 10,
    });
  });

  useChanges(useMyInstructions().data, user.uid, (i, before) => {
    const back = before?.status === 'done' && i.status === 'inProgress';
    if (!back && (before || i.status !== 'sent')) return;
    const urgent = i.priority === 'urgent';
    ring(urgent ? 'urgent' : 'update');
    show({
      id: `${i.id}-${i.status}`,
      icon: ClipboardTextIcon,
      tone: urgent ? 'urgent' : 'accent',
      title: back
        ? t('instructionUpdateAlert')
        : t('newInstructionAlert', {
            head: t(i.hostId === 'sg' ? 'headSg' : 'headMinister'),
          }),
      body: [instructionName(i, i18n), back && i.reviewNote && t('sentBackLabel', { note: i.reviewNote })]
        .filter(Boolean)
        .join(' · '),
      seconds: 20,
      to: chief ? '/me' : '/',
    });
  });

  const now = useNow();
  useChanges(useMyMeetings().data, user.uid, (m, before) => {
    if (endOf(m) <= now || isMeetingLive(m, now)) return;
    const moved = before && !m.cancelled && (before.start.getTime() !== m.start.getTime() || before.minutes !== m.minutes);
    const title =
      !before && !m.cancelled
        ? 'meetingInvitation'
        : before && !before.cancelled && m.cancelled
          ? 'meetingCancelledAlert'
          : moved
            ? 'meetingMovedAlert'
            : null;
    if (!title) return;
    ring(m.urgent ? 'urgent' : 'update');
    show({
      id: `${m.id}-${title}-${m.start.getTime()}`,
      icon: UsersFourIcon,
      tone: m.cancelled || m.urgent ? 'urgent' : 'accent',
      title: t(title),
      body: [m.title, dayTime(m.start), m.location].filter(Boolean).join(' · '),
      seconds: 20,
      to: chief ? '/me' : '/',
    });
  });

  useMissing('minister', show);
  useMissing('sg', show);
}

/** Half an hour before, the speech has not come: the desk and its writers. */
function useMissing(office: OfficeId, show: (b: Banner) => void) {
  const { t, dayTime } = useI18n();
  const user = useUser();
  const now = useNow();
  const ring = useRing();
  const reads = useRightsTo(office);
  const events = useSpeechEvents(office).data;
  const [told, setTold] = useState<ReadonlySet<string>>(new Set());
  const late =
    reads && !isPrincipal(user.role)
      ? events?.find(({ event: e, speech }) => {
          const left = (e.start.getTime() - now.getTime()) / minute;
          return !speech && left >= 0 && left <= speechLead && !told.has(e.id);
        })?.event
      : undefined;
  const latest = useRef<() => void>(() => {});
  useEffect(() => {
    latest.current = () => {
      if (!late) return;
      setTold((s) => new Set([...s, late.id]));
      ring('urgent');
      show({
        id: `speech-${late.id}`,
        icon: FileDashedIcon,
        tone: 'urgent',
        title: t('speechMissing'),
        body: t('noticeSpeechMissing', {
          event: late.title ?? '',
          when: dayTime(late.start),
        }),
        seconds: 60,
        to: '/speeches',
      });
    };
  });
  const id = late?.id;
  useEffect(() => {
    if (id) latest.current();
  }, [id]);
}
const useRightsTo = (office: OfficeId) => useRights().reads.includes(office);
