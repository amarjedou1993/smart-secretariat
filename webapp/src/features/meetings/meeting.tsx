import {
  BuildingsIcon,
  CheckIcon,
  CircleIcon,
  ClockIcon,
  HourglassIcon,
  type Icon,
  MapPinIcon,
  PencilSimpleIcon,
  PlusIcon,
  PresentationIcon,
  ProhibitIcon,
  QuestionIcon,
  SealCheckIcon,
  TrashIcon,
  UserSwitchIcon,
  XIcon,
} from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useOrgans, usePeople } from '../../app/data';
import { useSession, useUser } from '../../app/session';
import { useOfficeName } from '../../app/words';
import { sharedMeeting } from '../../data/events';
import { endOf, isMeetingLive, type Meeting, type MeetingInvitee, type MeetingResponse, type Organ, type Person } from '../../data/models';
import { handlesAudiences } from '../../data/roles';
import { useI18n } from '../../i18n';
import { Button, Dialog, Fact, Pill, Portrait, type Tone, useAct } from '../../ui/kit';
import { NoteDialog } from '../../ui/NoteDialog';
import { UrgentPill } from '../events';
import { SpeechBox } from '../speeches/speech';
import { DecisionDialog } from './DecisionDialog';
import { MeetingEditor } from './MeetingEditor';

const answers: Record<MeetingResponse, [string, Tone, Icon]> = {
  present: ['responsePresent', 'ok', CheckIcon],
  represented: ['responseRepresented', 'info', UserSwitchIcon],
  absent: ['responseAbsent', 'urgent', XIcon],
  pending: ['responsePending', 'muted', HourglassIcon],
};
const order = Object.keys(answers) as MeetingResponse[];

export const monogram = (o: Organ) =>
  o.shortName?.trim() ||
  o.nameFr
    .split(/\s+/)
    .filter((w) => w.length > 3)
    .slice(0, 3)
    .map((w) => w[0].toUpperCase())
    .join('');

function State({ meeting: m }: { meeting: Meeting }) {
  const { t } = useI18n();
  const now = useNow();
  if (m.cancelled) return <Pill icon={ProhibitIcon}>{t('meetingCancelled')}</Pill>;
  if (isMeetingLive(m, now)) {
    return (
      <Pill tone="ok" icon={CircleIcon}>
        {t('liveNow')}
      </Pill>
    );
  }
  return m.closedAt ? (
    <Pill tone="accent" icon={SealCheckIcon}>
      {t('meetingClosed')}
    </Pill>
  ) : null;
}

/** A calendar leaf: the month, then the day in large figures. */
function Leaf({ meeting: m }: { meeting: Meeting }) {
  const { lang } = useI18n();
  const month = new Intl.DateTimeFormat(lang === 'ar' ? 'ar-u-nu-latn-ca-gregory' : 'fr-FR', { month: 'short' });
  return (
    <span className={`leaf ${m.cancelled ? '' : 'on'}`} aria-hidden>
      <small>{month.format(m.start)}</small>
      <b>{m.start.getDate()}</b>
    </span>
  );
}

/** Who, with the answer as a dot of its colour. */
const Face = ({ invitee: i, person }: { invitee: MeetingInvitee; person?: Person }) => (
  <span className={`face tone-${answers[i.response][1]}`}>
    <Portrait person={person} name={i.name} />
    <i aria-hidden />
  </span>
);

function Faces({ meeting: m }: { meeting: Meeting }) {
  const { t } = useI18n();
  const people = usePeople().data ?? [];
  const shown = m.invitees.slice(0, 6);
  return (
    <div className="faces">
      <span className="stack-faces" aria-hidden>
        {shown.map((i) => (
          <Face key={i.personId} invitee={i} person={people.find((p) => p.id === i.personId)} />
        ))}
        {m.invitees.length > shown.length && <small>+{m.invitees.length - shown.length}</small>}
      </span>
      <ul className="tally">
        {order.map((r) => {
          const n = m.invitees.filter((i) => i.response === r).length;
          const [word, tone, I] = answers[r];
          return (
            n > 0 && (
              <li key={r} className={`tone-${tone}`} title={t(word)}>
                <I size={16} weight="bold" aria-hidden />
                {n} <span className="sr">{t(word)}</span>
              </li>
            )
          );
        })}
      </ul>
    </div>
  );
}

export function MeetingCard({
  meeting: m,
  mine,
  on,
  onOpen,
}: {
  meeting: Meeting;
  /** In one's own space: the answer is given on the card. */
  mine?: boolean;
  on?: boolean;
  onOpen: () => void;
}) {
  const { t, range, longDay } = useI18n();
  const now = useNow();
  const user = useUser();
  const organs = (useOrgans().data ?? []).filter((o) => m.organIds?.includes(o.id));
  const me = m.invitees.find((i) => i.personId === user.personId);
  const live = isMeetingLive(m, now);
  const over = !live && endOf(m) <= now;
  return (
    <article className={`item-card ${on ? 'on' : ''} ${live ? 'live' : ''} ${over || m.cancelled ? 'past' : ''}`}>
      <div className="top">
        <Leaf meeting={m} />
        <div>
          <p className="chips">
            <State meeting={m} />
            {m.urgent && !m.cancelled && <UrgentPill />}
          </p>
          <h3 dir="auto" className={m.cancelled ? 'struck' : ''}>
            <button type="button" aria-current={on || undefined} onClick={onOpen}>
              {m.title}
            </button>
          </h3>
          <p className="place">
            <span className="sr">{longDay(m.start)}</span>
            <time>{range(m.start, endOf(m))}</time>
            {m.location && <span dir="auto">{m.location}</span>}
            {organs.length > 0 && (
              <b>
                <BuildingsIcon size={15} weight="bold" aria-hidden />
                {organs.map(monogram).join(' · ')}
              </b>
            )}
          </p>
        </div>
      </div>
      <Faces meeting={m} />
      {mine && me && !over && !m.cancelled && <AnswerBar meeting={m} me={me} />}
      {!mine && me && !over && !m.cancelled && me.response === 'pending' && (
        <p className="facts" style={{ marginBlockStart: 10 }}>
          <Fact icon={QuestionIcon} tone="accent">
            {t('yourAnswer')}
          </Fact>
        </p>
      )}
    </article>
  );
}

/** The invitee's three answers. */
function AnswerBar({ meeting: m, me }: { meeting: Meeting; me: MeetingInvitee }) {
  const { t } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const [asking, setAsking] = useState(false);
  return (
    <div className="answer" role="group" aria-label={t('yourAnswer')}>
      <p className="kicker tone-accent">{t('yourAnswer')}</p>
      <div>
        {(['present', 'represented', 'absent'] as const).map((r) => {
          const [word, , I] = answers[r];
          const on = me.response === r;
          return (
            <button
              key={r}
              type="button"
              className="chip"
              aria-pressed={on}
              onClick={() => (r === 'represented' ? setAsking(true) : void act(() => api.answerMeeting(m, r)))}
            >
              {on && <I size={16} weight="bold" aria-hidden />}
              {t(word)}
            </button>
          );
        })}
      </div>
      {me.response === 'represented' && me.delegate && (
        <p className="muted" dir="auto">
          {t('representedBy', { name: me.delegate })}
        </p>
      )}
      {asking && (
        <NoteDialog
          title={t('responseRepresented')}
          label={t('delegateHint')}
          required={t('webErrDelegate')}
          action={t('save')}
          icon={UserSwitchIcon}
          onSend={(name) => api.answerMeeting(m, 'represented', name)}
          onClose={() => setAsking(false)}
        />
      )}
    </div>
  );
}

export function MeetingDetail({ meeting: m }: { meeting: Meeting }) {
  const { t, pick, longDay, range, dayTime, ar } = useI18n();
  const { api } = useSession();
  const user = useUser();
  const now = useNow();
  const act = useAct();
  const officeName = useOfficeName();
  const people = usePeople().data ?? [];
  const organs = (useOrgans().data ?? []).filter((o) => m.organIds?.includes(o.id));
  const [open, setOpen] = useState<'edit' | 'decide' | 'cancel' | null>(null);
  const close = () => setOpen(null);
  const manage = handlesAudiences(user.role);
  const me = m.invitees.find((i) => i.personId === user.personId);
  const started = m.start <= now;
  const over = endOf(m) <= now;
  const points = (m.agenda ?? '').split('\n').filter((p) => p.trim());
  const decisions = m.decisions ?? [];
  const editable = manage && !m.closedAt && !m.cancelled;
  return (
    <div>
      <p className="chips">
        <State meeting={m} />
        {m.urgent && !m.cancelled && <UrgentPill />}
      </p>
      <h3 dir="auto" className="detail-title">
        {m.title}
      </h3>
      <ul className="lines">
        <li>
          <ClockIcon size={18} weight="bold" aria-hidden />
          {longDay(m.start)}
          {ar ? '، ' : ', '}
          {range(m.start, endOf(m))}
        </li>
        {m.location && (
          <li>
            <MapPinIcon size={18} weight="bold" aria-hidden />
            <span dir="auto">{m.location}</span>
          </li>
        )}
        {m.createdBy && (
          <li>
            <PresentationIcon size={18} weight="bold" aria-hidden />
            {t('chairedBy', { name: officeName(m.createdBy) })}
          </li>
        )}
        {organs.length > 0 && (
          <li>
            <BuildingsIcon size={18} weight="bold" aria-hidden />
            {organs.map((o) => pick(o.nameFr, o.nameAr)).join(' · ')}
          </li>
        )}
      </ul>
      {me && !over && !m.cancelled && <AnswerBar meeting={m} me={me} />}
      {!m.cancelled && <SpeechBox event={sharedMeeting(m)} />}
      {points.length > 0 && (
        <section className="sect">
          <h4 className="kicker">{t('agendaSection')}</h4>
          <ol className="points">
            {points.map((p, i) => (
              <li key={i} dir="auto">
                {p}
              </li>
            ))}
          </ol>
        </section>
      )}
      <section className="sect">
        <h4 className="kicker">
          {t('participants')} <span>{m.invitees.length}</span>
        </h4>
        <ul className="invitees">
          {m.invitees.map((i) => {
            const [word, tone, icon] = answers[i.response];
            return (
              <li key={i.personId}>
                <div className="person-line">
                  <Face invitee={i} person={people.find((p) => p.id === i.personId)} />
                  <div>
                    <b dir="auto">{i.name}</b>
                    <small>
                      {i.response === 'represented' && i.delegate
                        ? t('representedBy', { name: i.delegate })
                        : pick(i.titleFr, i.titleAr)}
                    </small>
                  </div>
                </div>
                <Pill tone={tone} icon={icon}>
                  {t(word)}
                </Pill>
              </li>
            );
          })}
        </ul>
      </section>
      {m.guests?.length > 0 && (
        <section className="sect">
          <h4 className="kicker">{t('outsideGuests')}</h4>
          <ul className="invitees">
            {m.guests.map((g, i) => (
              <li key={i}>
                <div className="person-line">
                  <Portrait name={g.name} />
                  <div>
                    <b dir="auto">{g.name}</b>
                    <small dir="auto">{[g.title, g.phone].filter(Boolean).join(' · ')}</small>
                  </div>
                </div>
              </li>
            ))}
          </ul>
          <p className="muted" style={{ fontSize: '0.8125rem', marginBlockStart: 8 }}>
            {t('outsideHint')}
          </p>
        </section>
      )}
      {!m.cancelled && (started || decisions.length > 0) && (
        <section className="sect">
          <h4 className="kicker">{t('decisions')}</h4>
          {decisions.length ? (
            <ul className="decisions">
              {decisions.map((d) => (
                <li key={d.id} className="inner">
                  <CheckIcon size={18} weight="bold" aria-hidden />
                  <div>
                    <p dir="auto">{d.text}</p>
                    <small>
                      {[
                        d.personName,
                        d.dueAt && t('dueOn', { when: dayTime(d.dueAt) }),
                        d.instructionId && t('sentAsInstruction'),
                      ]
                        .filter(Boolean)
                        .join(' · ')}
                    </small>
                  </div>
                  {editable && (
                    <button
                      type="button"
                      className="dots"
                      aria-label={t('webRemove', { name: d.text })}
                      onClick={() => void act(() => api.removeDecision(m, d.id))}
                    >
                      <TrashIcon size={18} weight="bold" aria-hidden />
                    </button>
                  )}
                </li>
              ))}
            </ul>
          ) : (
            <p className="muted">{t('noDecisions')}</p>
          )}
        </section>
      )}
      {editable && (
        <div className="detail-acts">
          {started && (
            <>
              <Button wide icon={PlusIcon} onClick={() => setOpen('decide')}>
                {t('addDecision')}
              </Button>
              <Button wide kind="outline" icon={SealCheckIcon} onClick={() => void act(() => api.closeMeeting(m), t('meetingClosed'))}>
                {t('closeMinutes')}
              </Button>
            </>
          )}
          {!over && (
            <>
              <Button wide kind={started ? 'ghost' : 'outline'} icon={PencilSimpleIcon} onClick={() => setOpen('edit')}>
                {t('edit')}
              </Button>
              <Button wide kind="danger" onClick={() => setOpen('cancel')}>
                {t('cancelMeeting')}
              </Button>
            </>
          )}
        </div>
      )}
      {open === 'edit' && <MeetingEditor existing={m} onClose={close} />}
      {open === 'decide' && <DecisionDialog meeting={m} onClose={close} />}
      {open === 'cancel' && (
        <Dialog
          narrow
          title={t('cancelMeeting')}
          onClose={close}
          foot={
            <>
              <Button kind="ghost" onClick={close}>
                {t('back')}
              </Button>
              <Button
                kind="danger"
                onClick={() => {
                  close();
                  void act(() => api.cancelMeeting(m), t('meetingCancelled'));
                }}
              >
                {t('cancelMeeting')}
              </Button>
            </>
          }
        >
          <p>{t('cancelMeetingConfirm', { title: m.title })}</p>
        </Dialog>
      )}
    </div>
  );
}
