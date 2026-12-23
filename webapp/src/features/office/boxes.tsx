import { facts } from '../../lib/facts';
import { type CSSProperties, type ReactNode, useState } from 'react';
import { Link } from 'react-router';
import { useNow } from '../../app/clock';
import {
  useAppointments,
  useInstructions,
  useMeetings,
  useModules,
  useToday,
  useVisitorCategories,
  useVisits,
} from '../../app/data';
import { useCallTargets, useUpcoming } from '../../app/entrusted';
import { useSession } from '../../app/session';
import { instructionName } from '../../app/words';
import { type Instruction, isInstructionLate, isInstructionOpen, type SharedEvent } from '../../data/models';
import { useI18n } from '../../i18n';
import type { OfficeBox } from '../../lib/board';
import { addDays, monthGridStart, sameDay } from '../../lib/time';
import type { Icon } from '../../ui/glyph';
import {
  ArmchairIcon,
  BellRingingIcon,
  CalendarBlankIcon,
  CalendarCheckIcon,
  CalendarStarIcon,
  CaretRightIcon,
  CheckCircleIcon,
  ClipboardTextIcon,
  ClockIcon,
  MicrophoneIcon,
  SealCheckIcon,
  SunHorizonIcon,
  UserCircleIcon,
} from '../../ui/icons';
import { Button, categoryIcon, categoryTone, Dialog, Square, Tile, type Tone, useAct } from '../../ui/kit';
import { useHijri } from '../../ui/tools';
import { Shrunk, useRoom, WholeRows } from '../../ui/WholeRows';
import { AppointmentDetail } from '../agenda/AppointmentDetail';
import { CallTargets } from '../BringIn';
import { DecideList, useDecideItems } from '../Decide';
import { lookOf } from '../events';
import { type DayRow, DayRowFace, dayRowClass, NowCard, useDayRows, useProgramme } from '../home';
import { InstructionDetail, instructionLook, NewInstruction } from '../instructions';
import { MeetingDetail } from '../meetings/meeting';
import { EventSheet } from '../speeches/SpeechesPage';
import { VisitSheet } from '../VisitorsPage';
import { VisitorPhoto } from '../vip';

/** Each box's name, what it is for, its colour and its icon. */
export const boxLooks: Record<OfficeBox, { name: string; about: string; tone: Tone; icon: Icon }> = {
  now: { name: 'boxNow', about: 'boxNowAbout', tone: 'progress', icon: UserCircleIcon },
  decide: { name: 'homeDecide', about: 'boxDecideAbout', tone: 'instructions', icon: CheckCircleIcon },
  today: { name: 'boxToday', about: 'boxTodayAbout', tone: 'agenda', icon: CalendarBlankIcon },
  waiting: { name: 'navVisitors', about: 'boxWaitingAbout', tone: 'waiting', icon: ArmchairIcon },
  people: { name: 'bringIn', about: 'boxPeopleAbout', tone: 'people', icon: BellRingingIcon },
  voice: { name: 'voiceInstruction', about: 'boxVoiceAbout', tone: 'progress', icon: MicrophoneIcon },
  clock: { name: 'boxClock', about: 'boxClockAbout', tone: 'muted', icon: ClockIcon },
  next: { name: 'boxNext', about: 'boxNextAbout', tone: 'agenda', icon: CalendarCheckIcon },
  month: { name: 'boxMonth', about: 'boxMonthAbout', tone: 'agenda', icon: CalendarStarIcon },
  instructions: { name: 'boxInstructions', about: 'boxInstructionsAbout', tone: 'instructions', icon: ClipboardTextIcon },
};

/** False for a box whose module the ministry switched off. */
export function useBoxAvailable(): (b: OfficeBox) => boolean {
  const on = useModules()('instructions');
  const people = useCallTargets().length > 0;
  return (b) => (b === 'voice' || b === 'instructions' ? on : b === 'people' ? people : true);
}

/** What a box shows, whatever its size. */
export const boxContent: Record<OfficeBox, () => ReactNode> = {
  now: () => <NowCard fill />,
  decide: DecideBox,
  today: TodayBox,
  waiting: WaitingBox,
  people: PeopleBox,
  voice: VoiceBox,
  clock: ClockBox,
  next: NextBox,
  month: MonthBox,
  instructions: InstructionsBox,
};

// ---- Frame -------------------------------------------------------------------

/** More lines than any box has room for. */
const most = 14;

/** The title of a box, in its subject's colour, then what it holds. The title opens the page behind it. */
function Titled({
  box,
  count,
  label,
  page,
  children,
}: {
  box: OfficeBox;
  count?: number;
  label?: string;
  page?: string;
  children: ReactNode;
}) {
  const { t } = useI18n();
  const { tone, icon, name } = boxLooks[box];
  const word = label ?? t(name);
  const title = (
    <>
      <Square icon={icon} tone={tone} />
      <Shrunk inline>{word}</Shrunk>
      {!!count && <small>{count}</small>}
      {page && <CaretRightIcon size={14} className="flip" aria-hidden />}
    </>
  );
  return (
    <>
      <h2 className={`bx-title tone-${tone}`}>
        {page ? (
          <Link to={page} title={t('boardOpen', { name: word })}>
            {title}
          </Link>
        ) : (
          <span>{title}</span>
        )}
      </h2>
      <div className="bx-body">{children}</div>
    </>
  );
}

const Nothing = ({ icon: I, children }: { icon: Icon; children: ReactNode }) => (
  <p className="bx-none">
    <i aria-hidden>
      <I size={24} />
    </i>
    {children}
  </p>
);

/** Something at the start, two lines of words, something at the end. */
function Line({
  lead,
  title,
  detail,
  late,
  onOpen,
  children,
}: {
  lead: ReactNode;
  title: string;
  detail: (string | null | undefined | false)[];
  late?: boolean;
  onOpen: () => void;
  children?: ReactNode;
}) {
  return (
    <li className="bx-line">
      <button type="button" onClick={onOpen}>
        {lead}
        <span>
          <b className="clip" dir="auto">
            {title}
          </b>
          <small className={`clip ${late ? 'late' : ''}`}>{facts(detail)}</small>
        </span>
      </button>
      {children}
    </li>
  );
}

// ---- Boxes -------------------------------------------------------------------

function DecideBox() {
  const { t } = useI18n();
  const { office } = useSession();
  const items = useDecideItems();
  return (
    <Titled box="decide" count={items.length} page="/decide">
      {items.length ? (
        // The SG's button says more (« to the Minister »): it goes under the words sooner.
        <div className={`bx-decide ${office === 'sg' ? 'long' : ''}`}>
          <DecideList whole items={items.slice(0, most)} />
        </div>
      ) : (
        <Nothing icon={SealCheckIcon}>{t('homeDecideNone')}</Nothing>
      )}
    </Titled>
  );
}

function TodayBox() {
  const { t } = useI18n();
  const now = useNow();
  const { rows } = useDayRows();
  const { all } = useProgramme();
  const meetings = useMeetings().data ?? [];
  const [opened, setOpened] = useState<DayRow | null>(null);
  // What is over leaves the room to what is ahead.
  const ahead = rows.filter((r) => r.end > now);
  const appointment = opened && !opened.meeting && all.find((a) => a.id === opened.id);
  const meeting = opened?.meeting && meetings.find((m) => m.id === opened.id);
  const close = () => setOpened(null);
  return (
    <Titled box="today" count={ahead.length} page="/agenda">
      {ahead.length ? (
        <WholeRows className="day-list dots-line">
          {ahead.slice(0, most).map((r) => (
            <li key={r.id}>
              <button type="button" className={dayRowClass(r)} onClick={() => setOpened(r)}>
                <DayRowFace row={r} />
              </button>
            </li>
          ))}
        </WholeRows>
      ) : (
        <Nothing icon={SunHorizonIcon}>{t(rows.length ? 'homeCalmFree' : 'homeTodayEmpty')}</Nothing>
      )}
      {appointment && <AppointmentDetail appointment={appointment} onClose={close} />}
      {meeting && (
        <Dialog title={t('webMeeting')} onClose={close}>
          <MeetingDetail meeting={meeting} />
        </Dialog>
      )}
    </Titled>
  );
}

function WaitingBox() {
  const { t, pick, waited } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const day = useVisits().data ?? [];
  const [opened, setOpened] = useState<string | null>(null);
  const waiting = day.filter((v) => v.status === 'waiting');
  const current = waiting.find((v) => v.id === opened);
  return (
    <Titled box="waiting" count={waiting.length} page="/visitors">
      {waiting.length ? (
        <WholeRows>
          {waiting.slice(0, most).map((v) => {
            const c = cats.get(v.categoryId);
            return (
              <Line
                key={v.id}
                lead={v.photo ? <VisitorPhoto photo={v.photo} /> : <Tile icon={categoryIcon(c)} tone={categoryTone(c)} />}
                title={v.visitorName}
                detail={[waited(v.arrivedAt, now), v.categoryDetail || (c && pick(c.nameFr, c.nameAr))]}
                onOpen={() => setOpened(v.id)}
              >
                <Button
                  kind="outline"
                  aria-label={facts([t('admit'), v.visitorName])}
                  onClick={() => void act(() => api.admit(v))}
                >
                  {t('admit')}
                </Button>
              </Line>
            );
          })}
        </WholeRows>
      ) : (
        <Nothing icon={ArmchairIcon}>{t('boxWaitingNone')}</Nothing>
      )}
      {current && <VisitSheet visit={current} day={day} onClose={() => setOpened(null)} />}
    </Titled>
  );
}

function PeopleBox() {
  const n = useCallTargets().length;
  const [ref, { width, height }] = useRoom<HTMLDivElement>();
  // One under the other while they fit, else side by side.
  const beside = width >= 220 * n;
  const list = !beside && height >= n * 80;
  const columns = beside ? n : list ? 1 : Math.max(2, Math.min(n, 4, Math.floor(width / 84)));
  return (
    <Titled box="people">
      <div ref={ref} className={`bx-people ${beside || list ? '' : 'small'}`}>
        <CallTargets columns={columns} />
      </div>
    </Titled>
  );
}

function VoiceBox() {
  const { t } = useI18n();
  const [speaking, setSpeaking] = useState(false);
  return (
    <>
      <button type="button" className="bx-voice" onClick={() => setSpeaking(true)}>
        <span className="mic" aria-hidden>
          <MicrophoneIcon weight="fill" />
        </span>
        <span className="words">
          <b>{t('voiceInstruction')}</b> <small>{t('voiceInstructionHint')}</small>
        </span>
      </button>
      {speaking && <NewInstruction spoken onClose={() => setSpeaking(false)} />}
    </>
  );
}

/** The time in the largest letters the box can hold. */
function ClockBox() {
  const { hm, longDay } = useI18n();
  const now = useNow();
  const hijri = useHijri()(now);
  return (
    <div className="bx-clock">
      <p>
        {/* A drawing, so that the hour always fits its box, enlarged screens included. */}
        <time dateTime={now.toISOString()}>
          <svg viewBox="0 0 100 38" direction="ltr">
            <text x="50" y="19" dy="0.36em" textAnchor="middle">
              {hm(now)}
            </text>
          </svg>
        </time>
      </p>
      <div>
        <b className="clip">{longDay(now)}</b>
        {hijri && <small className="clip">{hijri}</small>}
      </div>
    </div>
  );
}

function NextBox() {
  const { t, range, weekday } = useI18n();
  const { office } = useSession();
  const tomorrow = addDays(useToday(), 1);
  const [opened, setOpened] = useState<SharedEvent | null>(null);
  const events = (useUpcoming(office).data ?? []).filter((e) => e.title && e.start >= tomorrow);
  return (
    <Titled box="next" count={events.length} page="/agenda">
      {events.length ? (
        <WholeRows>
          {events.slice(0, most).map((e) => (
            <Line
              key={`${e.meeting ? 'm' : 'a'}${e.id}`}
              lead={
                <time className="bx-day" dateTime={e.start.toISOString()}>
                  <small>{weekday(e.start)}</small>
                  <b>{e.start.getDate()}</b>
                </time>
              }
              title={e.title!}
              detail={[range(e.start, new Date(e.start.getTime() + e.minutes * 60_000)), e.location]}
              onOpen={() => setOpened(e)}
            />
          ))}
        </WholeRows>
      ) : (
        <Nothing icon={CalendarBlankIcon}>{t('boxNextNone')}</Nothing>
      )}
      {opened && <EventSheet event={opened} onClose={() => setOpened(null)} />}
    </Titled>
  );
}

function InstructionsBox() {
  const i18n = useI18n();
  const { t } = i18n;
  const now = useNow();
  const [opened, setOpened] = useState<string | null>(null);
  // Late, then blocked, then by date.
  const rank = (i: Instruction) => (isInstructionLate(i, now) ? 0 : i.status === 'blocked' ? 1 : 2);
  const open = (useInstructions().data ?? [])
    .filter(isInstructionOpen)
    .sort((a, b) => rank(a) - rank(b) || (a.dueAt?.getTime() ?? Infinity) - (b.dueAt?.getTime() ?? Infinity) || 0);
  const current = open.find((i) => i.id === opened);
  return (
    <Titled box="instructions" count={open.length} page="/instructions">
      {open.length ? (
        <WholeRows>
          {open.slice(0, most).map((i) => {
            const late = isInstructionLate(i, now);
            const look = instructionLook(i);
            return (
              <Line
                key={i.id}
                lead={<Tile icon={look.icon} tone={late ? 'urgent' : look.tone} />}
                title={instructionName(i, i18n)}
                detail={[t(late ? 'late' : look.word), i.toName]}
                late={late}
                onOpen={() => setOpened(i.id)}
              />
            );
          })}
        </WholeRows>
      ) : (
        <Nothing icon={ClipboardTextIcon}>{t('boxInstructionsNone')}</Nothing>
      )}
      {current && (
        <Dialog title={t('instructionTitle')} onClose={() => setOpened(null)}>
          <InstructionDetail instruction={current} />
        </Dialog>
      )}
    </Titled>
  );
}

/** The month with a dot under the busy days, today on a red disc. */
function MonthBox() {
  const i18n = useI18n();
  const { t, month, dayMark, longDay } = i18n;
  const today = useToday();
  const cats = useVisitorCategories().byId;
  const first = monthGridStart(today);
  const items = (useAppointments(first, 42).data ?? []).filter((a) => a.status !== 'cancelled');
  const days = Array.from({ length: 42 }, (_, i) => addDays(first, i));
  const weeks = days[35].getMonth() === today.getMonth() ? 6 : days[28].getMonth() === today.getMonth() ? 5 : 4;
  return (
    <Titled box="month" label={month(today)} page="/agenda">
      <div className="bx-month" role="img" aria-label={t('boxMonthAbout')} style={{ '--weeks': weeks } as CSSProperties}>
        {days.slice(0, 7).map((d) => (
          <small key={d.getDay()}>{dayMark(d)}</small>
        ))}
        {days.slice(0, weeks * 7).map((d) =>
          // Other months stay blank, as on Apple's month widget.
          d.getMonth() !== today.getMonth() ? (
            <span key={d.getTime()} />
          ) : (
            <span key={d.getTime()} title={longDay(d)} className={sameDay(d, today) ? 'today' : undefined}>
              <b>{d.getDate()}</b>
              <i>
                {items
                  .filter((a) => sameDay(a.start, d))
                  .slice(0, 3)
                  .map((a) => (
                    <i key={a.id} className={`tone-${lookOf(a, cats.get(a.categoryId), i18n).tone}`} />
                  ))}
              </i>
            </span>
          ),
        )}
      </div>
    </Titled>
  );
}
