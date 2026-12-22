import {
  ArrowDownIcon,
  ArrowUpIcon,
  CalendarPlusIcon,
  CheckIcon,
  CouchIcon,
  DotsThreeIcon,
  SignInIcon,
  SignOutIcon,
  UserPlusIcon,
  CheckCircleIcon,
} from '@phosphor-icons/react';
import { useRef, useState } from 'react';
import { useNow } from '../app/clock';
import { useAvailable, useVisitorCategories, useVisits } from '../app/data';
import { useSession, useUser } from '../app/session';
import { useHead } from '../app/words';
import type { Visit } from '../data/models';
import { ticketOf } from '../data/queue';
import { canManageAgenda, canReceiveVisitors } from '../data/roles';
import { useI18n } from '../i18n';
import { Button, CategoryPill, Empty, Loaded, Menu, useAct, BoxTitle } from '../ui/kit';
import { PageHeader } from '../ui/tools';
import { AppointmentEditor } from './agenda/AppointmentEditor';
import { UrgentPill } from './events';
import { Availability } from './home';
import { VisitDialog } from './VisitDialog';

/** Waiting longer than this is shown in red. */
const longWait = 30 * 60_000;

export function VisitorsPage() {
  const { t } = useI18n();
  const live = useVisits();
  const user = useUser();
  const [adding, setAdding] = useState(false);
  return (
    <>
      <PageHeader title={t('visitorsTitle')} subtitle={t('visitorsSubtitle')} />
      <Loaded live={live}>
        {(day) => (
          <>
            <div className="toolbar" style={{ alignItems: 'stretch' }}>
              {canReceiveVisitors(user.role) && (
                <Button tall icon={UserPlusIcon} onClick={() => setAdding(true)}>
                  {t('registerVisitor')}
                </Button>
              )}
              <WithHost inside={day.filter((v) => v.status === 'withHost')} />
            </div>
            <Queue day={day} />
            <Received done={day.filter((v) => v.status === 'done')} />
          </>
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
  return (
    <section className="box with-host">
      <h2 className="kicker">{t('withMinister', { head })}</h2>
      <Availability />
      {inside.length ? (
        inside.map((v) => (
          <span key={v.id} style={{ display: 'contents' }}>
            <b dir="auto">{v.visitorName}</b>
            <span className="muted">{t('homeInAudienceSince', { time: waited(v.admittedAt ?? now, now) })}</span>
            <Button kind="outline" icon={CheckIcon} onClick={() => void act(() => api.finish(v))}>
              {t('finishVisit')}
            </Button>
          </span>
        ))
      ) : (
        <b>{t(on ? 'nobodyWithMinister' : 'ministerUnavailableLine', { head })}</b>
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
    const onMove = (m: PointerEvent) => {
      const dy = m.clientY - startY;
      const middle = boxes[from].top + boxes[from].height / 2 + dy;
      to = boxes.filter((b, i) => i !== from && b.top + b.height / 2 < middle).length;
      setDrag({ id: v.id, from, to, dy, size });
    };
    const end = (drop: boolean) => () => {
      handle.removeEventListener('pointermove', onMove);
      setDrag(null);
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
    <section className="box">
      <div className="box-head">
        <BoxTitle icon={CouchIcon} tone="waiting">{t('waitingNow')}</BoxTitle>
        {shown.length > 0 && <span className="count">{shown.length}</span>}
        {shown.length > 1 && <span className="muted end drag-hint">{t('dragToReorder')}</span>}
      </div>
      {shown.length ? (
        <ol className="queue" ref={list}>
          {shown.map((v, i) => (
            <li
              key={v.id}
              style={shift(i, v)}
              className={`visitor ${i === 0 ? 'focus-card' : 'inner'} ${
                drag ? (drag.id === v.id ? 'dragging' : 'shift') : ''
              }`}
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
        <Empty icon={CouchIcon}>{t('emptyQueue')}</Empty>
      )}
    </section>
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
  return (
    <>
      <button
        type="button"
        className="rank"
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
        {index + 1}
      </button>
      <div className="who">
        {first && <p className="kicker tone-accent">{t('queueFirst')}</p>}
        <h3 dir="auto">{v.visitorName}</h3>
        {v.organisation && (
          <p className="org" dir="auto">
            {v.organisation}
          </p>
        )}
        <p className="short org" dir="auto">
          {[v.organisation, kind].filter(Boolean).join(' · ')}
        </p>
        <p className="chips">
          <CategoryPill category={category} detail={v.categoryDetail} gold={first} />
          {v.urgent && <UrgentPill />}
          {!v.appointmentId && <span className="pill">{t('withoutAppointment')}</span>}
        </p>
        {v.purpose && (
          <p className="why" dir="auto">
            {v.purpose}
          </p>
        )}
      </div>
      <div className="wait">
        <b className={now.getTime() - v.arrivedAt.getTime() >= longWait ? 'long' : ''}>{waited(v.arrivedAt, now)}</b>
        <small>
          <span className="arrival">
            {t('arrivedAt', { time: hm(v.arrivedAt) })} · N° {ticketOf(v, day)}
          </span>
          <time className="short">{hm(v.arrivedAt)}</time>
        </small>
      </div>
      <Button kind={first ? 'primary' : 'outline'} icon={SignInIcon} flip onClick={() => void act(() => api.admit(v))}>
        {t('admit')}
      </Button>
      <Menu
        label={v.visitorName}
        items={[
          ...(first ? [] : [{ label: t('admit'), icon: SignInIcon, onPick: () => void act(() => api.admit(v)) }]),
          ...(first ? [] : [{ label: t('moveUp'), icon: ArrowUpIcon, onPick: () => onMove(index - 1) }]),
          ...(last ? [] : [{ label: t('moveDown'), icon: ArrowDownIcon, onPick: () => onMove(index + 1) }]),
          ...(canManageAgenda(user.role)
            ? [{ label: t('giveAppointment'), icon: CalendarPlusIcon, onPick: () => setGiving(true) }]
            : []),
          {
            label: t('visitorLeft'),
            icon: SignOutIcon,
            danger: true,
            onPick: () => void act(() => api.leave(v)),
          },
        ]}
        button={(p) => (
          <button type="button" className="dots" aria-label={`${t('webMore')} · ${v.visitorName}`} {...p}>
            <DotsThreeIcon size={24} weight="bold" aria-hidden />
          </button>
        )}
      />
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

function Received({ done }: { done: Visit[] }) {
  const { t, pick, hm } = useI18n();
  const cats = useVisitorCategories().byId;
  return (
    <section className="box">
      <div className="box-head">
        <BoxTitle icon={CheckCircleIcon} tone="ok">{t('receivedToday')}</BoxTitle>
        {done.length > 0 && <span className="count">{done.length}</span>}
      </div>
      {done.length ? (
        <ul className="inner rows">
          {done.map((v) => {
            const c = cats.get(v.categoryId);
            return (
              <li key={v.id} className="received">
                <CheckIcon size={18} weight="bold" aria-hidden />
                <span>
                  <b dir="auto">{v.visitorName}</b>{' '}
                  <span className="muted">
                    {[v.categoryDetail || (c && pick(c.nameFr, c.nameAr)), v.organisation].filter(Boolean).join(' · ')}
                  </span>
                </span>
                <time className="end">{hm(v.admittedAt ?? v.arrivedAt)}</time>
              </li>
            );
          })}
        </ul>
      ) : (
        <p className="inner received muted">{t('receivedNone')}</p>
      )}
    </section>
  );
}
