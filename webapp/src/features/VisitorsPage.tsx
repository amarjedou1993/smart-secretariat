import { facts } from '../lib/facts';
import {
  ArrowDownIcon,
  ArrowUpIcon,
  CalendarPlusIcon,
  CheckIcon,
  ArmchairIcon,
  DotsThreeIcon,
  SignInIcon,
  SignOutIcon,
  UserPlusIcon,
  UsersIcon,
  ArrowsDownUpIcon,
  CalendarBlankIcon,
  SunHorizonIcon,
  DotsSixVerticalIcon,
  CheckCircleIcon,
} from '../ui/icons';
import { type ReactNode, useRef, useState } from 'react';
import { Link } from 'react-router';
import { useNow } from '../app/clock';
import { useAvailable, useTodayAppointments, useVisitorCategories, useVisits } from '../app/data';
import { useSession, useUser } from '../app/session';
import { useHead } from '../app/words';
import type { Visit } from '../data/models';
import { ticketOf } from '../data/queue';
import { canManageAgenda, canReceiveVisitors } from '../data/roles';
import { useI18n } from '../i18n';
import { useMedia } from '../lib/media';
import {
  BoxTitle,
  Button,
  categoryIcon,
  CategoryPill,
  categoryTone,
  Dialog,
  Empty,
  Loaded,
  Menu,
  Pill,
  useAct,
  FactBox,
} from '../ui/kit';
import { SwipeRow, useKept } from '../ui/Swipe';
import { PageHeader } from '../ui/tools';
import { AppointmentEditor } from './agenda/AppointmentEditor';
import { UrgentPill } from './events';
import { Availability } from './home';
import { VisitDialog } from './VisitDialog';
import { DelegationBox, DelegationPill, VisitorPhoto } from './vip';

/** Waiting longer than this is shown in red. */
const longWait = 30 * 60_000;

export function VisitorsPage() {
  const { t } = useI18n();
  const live = useVisits();
  const user = useUser();
  const [adding, setAdding] = useState(false);
  return (
    <>
      <PageHeader
        title={t('visitorsTitle')}
        subtitle={t('visitorsSubtitle')}
        action={
          canReceiveVisitors(user.role)
            ? {
                icon: UserPlusIcon,
                label: t('registerVisitor'),
                onClick: () => setAdding(true),
              }
            : undefined
        }
      />
      <Loaded live={live}>
        {(day) => (
          <div className="hall">
            <WithHost inside={day.filter((v) => v.status === 'withHost')} />
            <Queue day={day} />
            <div className="hall-side">
              <Received done={day.filter((v) => v.status === 'done')} />
              <Expected day={day} />
            </div>
          </div>
        )}
      </Loaded>
      {adding && <VisitDialog day={live.data ?? []} onClose={() => setAdding(false)} />}
    </>
  );
}

function WithHost({ inside }: { inside: Visit[] }) {
  const { t, waited } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const now = useNow();
  const head = useHead();
  const on = useAvailable();
  const phone = useMedia('(max-width: 599px)');
  return (
    <section className={`box with-host ${inside.length ? 'busy' : ''}`}>
      <div className="with-top">
        <h2 className="group-title">
          <i aria-hidden />
          {t('withMinister', { head })}
        </h2>
        <Availability />
      </div>
      {inside.length
        ? inside.map((v) => (
            <div key={v.id} className="with-one">
              <b dir="auto">{v.visitorName}</b>
              <span className="muted">
                {t('homeInAudienceSince', {
                  time: waited(v.admittedAt ?? now, now),
                })}
              </span>
              <Button kind="outline" icon={CheckIcon} onClick={() => void act(() => api.finish(v))}>
                {t('finishVisit')}
              </Button>
            </div>
          ))
        : !(phone && on) && (
            <b className="nobody">
              {t(on ? 'nobodyWithMinister' : 'ministerUnavailableLine', {
                head,
              })}
            </b>
          )}
    </section>
  );
}

interface Drag {
  id: string;
  from: number;
  to: number;
  dy: number;
  /** The space the lifted row leaves, gap included. */
  size: number;
}

function Queue({ day }: { day: Visit[] }) {
  const { t } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const [drag, setDrag] = useState<Drag | null>(null);
  /** The order just dropped, until the server confirms it. */
  const [order, setOrder] = useState<string[] | null>(null);
  const list = useRef<HTMLOListElement>(null);
  const waiting = day.filter((v) => v.status === 'waiting');
  const shown =
    order?.length === waiting.length && waiting.every((v) => order.includes(v.id))
      ? order.map((id) => waiting.find((v) => v.id === id)!)
      : waiting;

  async function move(v: Visit, to: number) {
    const ids = shown.map((x) => x.id).filter((id) => id !== v.id);
    ids.splice(to, 0, v.id);
    setOrder(ids);
    await act(() => api.moveVisit(shown, v, to), t('webMoved', { name: v.visitorName, n: to + 1 }));
    setOrder(null);
  }

  function lift(e: React.PointerEvent<HTMLElement>, v: Visit, from: number) {
    if (e.button !== 0 || shown.length < 2) return;
    const boxes = [...list.current!.children].map((li) => li.getBoundingClientRect());
    const handle = e.currentTarget;
    handle.setPointerCapture(e.pointerId);
    const startY = e.clientY;
    const size = boxes[from].height + 10;
    let to = from;
    let moved = false;
    const onMove = (m: PointerEvent) => {
      const dy = m.clientY - startY;
      // A press is not a move until it travels.
      if (!moved && Math.abs(dy) < 5) return;
      moved = true;
      const middle = boxes[from].top + boxes[from].height / 2 + dy;
      to = boxes.filter((b, i) => i !== from && b.top + b.height / 2 < middle).length;
      setDrag({ id: v.id, from, to, dy, size });
    };
    const end = (drop: boolean) => () => {
      handle.removeEventListener('pointermove', onMove);
      setDrag(null);
      if (moved) {
        const quiet = (c: MouseEvent) => c.stopPropagation();
        window.addEventListener('click', quiet, { capture: true, once: true });
        setTimeout(() => window.removeEventListener('click', quiet, { capture: true }), 50);
      }
      if (drop && to !== from) void move(v, to);
    };
    const up = end(true);
    const cancel = end(false);
    handle.addEventListener('pointermove', onMove);
    handle.addEventListener('pointerup', up, { once: true });
    handle.addEventListener('pointercancel', cancel, { once: true });
    handle.addEventListener(
      'lostpointercapture',
      () => {
        handle.removeEventListener('pointerup', up);
        handle.removeEventListener('pointercancel', cancel);
      },
      { once: true },
    );
  }

  const shift = (i: number, v: Visit): React.CSSProperties | undefined => {
    if (!drag) return;
    if (v.id === drag.id) return { transform: `translateY(${drag.dy}px)` };
    if (i > drag.from && i <= drag.to) return { transform: `translateY(${-drag.size}px)` };
    if (i < drag.from && i >= drag.to) return { transform: `translateY(${drag.size}px)` };
    return { transform: 'none' };
  };

  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={ArmchairIcon} tone="waiting">
          {t('waitingNow')}
        </BoxTitle>
        {shown.length > 1 && (
          <span className="muted end drag-hint">
            <ArrowsDownUpIcon size={16} aria-hidden />
            {t('dragToReorder')}
          </span>
        )}
        <span className="count">{shown.length}</span>
      </div>
      <div className="box queue-box">
        {shown.length ? (
          <ol className="queue" ref={list}>
            {shown.map((v, i) => (
              <li
                key={v.id}
                style={shift(i, v)}
                className={`visitor ${i === 0 ? 'focus-card' : 'inner'} ${drag ? (drag.id === v.id ? 'dragging' : 'shift') : ''}`}
              >
                <VisitorRow
                  visit={v}
                  day={day}
                  index={i}
                  last={i === shown.length - 1}
                  onLift={(e) => lift(e, v, i)}
                  onMove={(to) => void move(v, to)}
                />
              </li>
            ))}
          </ol>
        ) : (
          <Empty icon={ArmchairIcon}>{t('emptyQueue')}</Empty>
        )}
      </div>
    </section>
  );
}

/** Who this visitor is, and what for. */
export function VisitSheet({
  visit: v,
  day,
  onGive,
  onClose,
}: {
  visit: Visit;
  day: Visit[];
  onGive?: () => void;
  onClose: () => void;
}) {
  const { t, hm, waited } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const now = useNow();
  const category = useVisitorCategories().byId.get(v.categoryId);
  return (
    <Dialog
      narrow
      title={v.visitorName}
      onClose={onClose}
      foot={
        <>
          <Button
            icon={SignInIcon}
            flip
            onClick={() => {
              onClose();
              void act(() => api.admit(v));
            }}
          >
            {t('admit')}
          </Button>
          {onGive && (
            <Button
              kind="soft"
              icon={CalendarPlusIcon}
              onClick={() => {
                onClose();
                onGive();
              }}
            >
              {t('giveAppointment')}
            </Button>
          )}
          <Button
            kind="soft"
            onClick={() => {
              onClose();
              void act(() => api.leave(v));
            }}
          >
            {t('visitorLeft')}
          </Button>
        </>
      }
    >
      <VisitorPhoto photo={v.photo} />
      <p className="chips">
        <CategoryPill category={category} detail={v.categoryDetail} />
        {v.urgent && <UrgentPill />}
        {!v.appointmentId && <Pill>{t('withoutAppointment')}</Pill>}
      </p>
      <FactBox
        facts={[
          [t('arrivedAt', { time: hm(v.arrivedAt) }), waited(v.arrivedAt, now)],
          ['N°', ticketOf(v, day)],
          [t('organisationLabel'), v.organisation],
          [t('subjectLabel'), v.purpose],
        ]}
      />
      <DelegationBox members={v.delegation} />
    </Dialog>
  );
}

function VisitorRow({
  visit: v,
  day,
  index,
  last,
  onLift,
  onMove,
}: {
  visit: Visit;
  day: Visit[];
  index: number;
  last: boolean;
  onLift: (e: React.PointerEvent<HTMLElement>) => void;
  onMove: (to: number) => void;
}) {
  const { t, hm, pick, waited } = useI18n();
  const { api } = useSession();
  const user = useUser();
  const act = useAct();
  const now = useNow();
  const category = useVisitorCategories().byId.get(v.categoryId);
  const [giving, setGiving] = useState(false);
  const first = index === 0;
  const kind = v.categoryDetail || (category && pick(category.nameFr, category.nameAr));
  const [shown, setShown] = useState(false);
  // Its dots also lift the row; a press that did not move opens the menu.
  const menu = (icon: ReactNode, lift?: (e: React.PointerEvent<HTMLElement>) => void) => (
    <Menu
      label={v.visitorName}
      items={[
        ...(first
          ? []
          : [
              {
                label: t('admit'),
                icon: SignInIcon,
                onPick: () => void act(() => api.admit(v)),
              },
            ]),
        ...(first
          ? []
          : [
              {
                label: t('moveUp'),
                icon: ArrowUpIcon,
                onPick: () => onMove(index - 1),
              },
            ]),
        ...(last
          ? []
          : [
              {
                label: t('moveDown'),
                icon: ArrowDownIcon,
                onPick: () => onMove(index + 1),
              },
            ]),
        ...(canManageAgenda(user.role)
          ? [
              {
                label: t('giveAppointment'),
                icon: CalendarPlusIcon,
                onPick: () => setGiving(true),
              },
            ]
          : []),
        {
          label: t('visitorLeft'),
          icon: SignOutIcon,
          danger: true,
          onPick: () => void act(() => api.leave(v)),
        },
      ]}
      button={(p) => (
        <button
          type="button"
          className={`dots ${lift ? 'grip' : ''}`}
          aria-label={facts([t('webMore'), v.visitorName])}
          onPointerDown={lift}
          {...p}
        >
          {icon}
        </button>
      )}
    />
  );
  return (
    <>
      <button
        type="button"
        className={`rank ${v.photo ? 'with-photo' : ''}`}
        aria-label={t('queuePosition', { n: index + 1 })}
        title={t('dragToReorder')}
        onPointerDown={onLift}
        onKeyDown={(e) => {
          if (e.key === 'ArrowUp' && !first) onMove(index - 1);
          else if (e.key === 'ArrowDown' && !last) onMove(index + 1);
          else return;
          e.preventDefault();
        }}
      >
        <VisitorPhoto photo={v.photo} badge={index + 1} />
      </button>
      <div className="who">
        <h3 dir="auto">
          <button type="button" onClick={() => setShown(true)}>
            {v.visitorName}
          </button>
        </h3>
        <p className="org">
          {facts([v.organisation, kind])}
          {v.urgent && <UrgentPill />}
          <DelegationPill members={v.delegation} />
        </p>
      </div>
      <div className="wait">
        <b className={now.getTime() - v.arrivedAt.getTime() >= longWait ? 'long' : ''}>{waited(v.arrivedAt, now)}</b>
        <time dateTime={v.arrivedAt.toISOString()}>{hm(v.arrivedAt)}</time>
      </div>
      {first ? (
        <>
          <button type="button" className="dots grip" tabIndex={-1} aria-hidden title={t('dragToReorder')} onPointerDown={onLift}>
            <DotsSixVerticalIcon size={22} />
          </button>
          <div className="acts">
            <Button icon={SignInIcon} flip onClick={() => void act(() => api.admit(v))}>
              {t('admit')}
            </Button>
            {menu(<DotsThreeIcon size={24} aria-hidden />)}
          </div>
        </>
      ) : (
        menu(<DotsSixVerticalIcon size={22} aria-hidden />, onLift)
      )}
      {shown && (
        <VisitSheet
          visit={v}
          day={day}
          onGive={canManageAgenda(user.role) ? () => setGiving(true) : undefined}
          onClose={() => setShown(false)}
        />
      )}
      {giving && (
        <AppointmentEditor
          preset={{
            visitorName: v.visitorName,
            organisation: v.organisation ?? '',
            categoryId: v.categoryId,
            subject: v.purpose ?? '',
            categoryDetail: v.categoryDetail ?? '',
            urgent: !!v.urgent,
          }}
          onClose={() => setGiving(false)}
        />
      )}
    </>
  );
}

const clearVisit = (v: Visit) => ({ kind: 'visit' as const, id: v.id, at: v.admittedAt ?? v.arrivedAt });

function Received({ done: all }: { done: Visit[] }) {
  const done = useKept()(all, clearVisit);
  const { t, pick, hm } = useI18n();
  const cats = useVisitorCategories().byId;
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CheckCircleIcon} tone="ok">
          {t('receivedToday')}
        </BoxTitle>
        <span className="count">{done.length}</span>
      </div>
      <div className="box">
        {done.length ? (
          <ul className="inner rows">
            {done.map((v) => {
              const c = cats.get(v.categoryId);
              return (
                <SwipeRow as="li" key={v.id} className="received" clear={clearVisit(v)}>
                  <CheckIcon size={18} aria-hidden />
                  <span>
                    <b dir="auto">{v.visitorName}</b>{' '}
                    <span className="muted">{facts([v.categoryDetail || (c && pick(c.nameFr, c.nameAr)), v.organisation])}</span>
                  </span>
                  <time className="end">{hm(v.admittedAt ?? v.arrivedAt)}</time>
                </SwipeRow>
              );
            })}
          </ul>
        ) : (
          <p className="inner received muted">
            <UsersIcon size={20} aria-hidden />
            {t('receivedNone')}
          </p>
        )}
      </div>
    </section>
  );
}

/** Who still comes today, and in how long the next one does. */
function Expected({ day }: { day: Visit[] }) {
  const { t, hm, duration } = useI18n();
  const now = useNow();
  const cats = useVisitorCategories().byId;
  const here = new Set(day.map((v) => v.appointmentId).filter(Boolean));
  const next = (useTodayAppointments().data ?? []).filter(
    (a) => a.status === 'scheduled' && a.start > now && (a.kind ?? 'visit') === 'visit' && !here.has(a.id),
  );
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={CalendarBlankIcon} tone="agenda">
          {t('expectedToday')}
        </BoxTitle>
        <span className="count">{next.length}</span>
      </div>
      <div className="box expected">
        {next.length ? (
          <ul className="inner">
            {next.slice(0, 6).map((a, i) => {
              const c = cats.get(a.categoryId);
              const I = categoryIcon(c);
              return (
                <li key={a.id}>
                  <Link to={`/agenda?id=${a.id}`}>
                    <time dateTime={a.start.toISOString()}>{hm(a.start)}</time>
                    <I size={17} className={`tone-${categoryTone(c)}`} aria-hidden />
                    <span>
                      <span className="clip" dir="auto">
                        {a.visitorName}
                      </span>
                      {i === 0 && (
                        <small>
                          {t('expectedIn', {
                            time: duration((a.start.getTime() - now.getTime()) / 60_000),
                          })}
                        </small>
                      )}
                    </span>
                  </Link>
                </li>
              );
            })}
          </ul>
        ) : (
          <p className="inner received muted">
            <SunHorizonIcon size={20} aria-hidden />
            {t('expectedNone')}
          </p>
        )}
      </div>
    </section>
  );
}
