import {
  ArrowBendUpLeftIcon,
  CalendarBlankIcon,
  CaretRightIcon,
  ChatCircleTextIcon,
  CheckCircleIcon,
  CheckIcon,
  ClipboardTextIcon,
  ClockCountdownIcon,
  FlagBannerIcon,
  HandPalmIcon,
  HourglassMediumIcon,
  type Icon,
  PaperPlaneTiltIcon,
  SealCheckIcon,
  MicrophoneIcon,
  WarningIcon,
  XIcon,
} from '@phosphor-icons/react';
import { type ReactNode, useState } from 'react';
import { useNow } from '../app/clock';
import { usePeople } from '../app/data';
import { useSession } from '../app/session';
import { instructionName, useOfficeName } from '../app/words';
import type { VoiceNote } from '../data/api';
import { type Instruction, type InstructionStatus, isInstructionLate, isInstructionOpen } from '../data/models';
import { useI18n } from '../i18n';
import { dateValue, fromValues } from '../lib/time';
import { Button, Chips, Dialog, Fact, Field, Pill, Portrait, Tile, type Tone, useAct, useSubmit } from '../ui/kit';
import { NoteDialog } from '../ui/NoteDialog';
import { PeoplePicker, useColleagues } from '../ui/PeoplePicker';
import { clockOf } from './calls';
import { InstructionVoice, VoiceBox } from './voice';

const statuses: Record<InstructionStatus, [string, Tone, Icon]> = {
  sent: ['insSent', 'muted', ClockCountdownIcon],
  acknowledged: ['insAcknowledged', 'info', CheckIcon],
  inProgress: ['insInProgress', 'accent', HourglassMediumIcon],
  blocked: ['insBlocked', 'urgent', HandPalmIcon],
  done: ['insDone', 'ok', CheckCircleIcon],
  validated: ['insValidated', 'ok', SealCheckIcon],
  cancelled: ['insCancelled', 'muted', XIcon],
};
const priorities: Record<Instruction['priority'], [string, Tone]> = {
  normal: ['priorityNormal', 'muted'],
  high: ['priorityHigh', 'accent'],
  urgent: ['priorityUrgent', 'urgent'],
};

export function InstructionPill({ instruction: i }: { instruction: Instruction }) {
  const { t } = useI18n();
  const late = isInstructionLate(i, useNow());
  const [word, tone, icon] = late ? (['late', 'urgent', WarningIcon] as const) : statuses[i.status];
  return (
    <Pill tone={tone} icon={icon}>
      {t(word)}
    </Pill>
  );
}

/** Who received it, or, for that person, who sent it. */
function Who({ instruction: i, mine }: { instruction: Instruction; mine?: boolean }) {
  const { pick } = useI18n();
  const officeName = useOfficeName();
  const person = usePeople().data?.find((p) => p.id === i.toPersonId);
  return (
    <div className="person-line">
      {mine ? (
        <Tile icon={ClipboardTextIcon} tone={statuses[i.status][1]} />
      ) : (
        <Portrait person={person} name={i.toName} />
      )}
      <div>
        <b dir="auto">{mine ? officeName(i.fromName) : i.toName}</b>
        {!mine && person && <small>{pick(person.titleFr, person.titleAr)}</small>}
      </div>
    </div>
  );
}

function Facts({ instruction: i }: { instruction: Instruction }) {
  const { t, dayTime } = useI18n();
  const late = isInstructionLate(i, useNow());
  const [word, tone] = priorities[i.priority];
  return (
    <p className="facts" style={{ alignItems: 'center', marginBlockStart: 10 }}>
      <InstructionPill instruction={i} />
      {i.voice && <Fact icon={MicrophoneIcon}>{clockOf((i.voiceSeconds ?? 0) * 1000)}</Fact>}
      {i.priority !== 'normal' && (
        <Fact icon={FlagBannerIcon} tone={tone}>
          {t(word)}
        </Fact>
      )}
      {i.dueAt && (
        <Fact icon={CalendarBlankIcon} tone={late ? 'urgent' : undefined}>
          {t('dueOn', { when: dayTime(i.dueAt) })}
        </Fact>
      )}
    </p>
  );
}

export function InstructionCard({
  instruction: i,
  mine,
  on,
  onOpen,
}: {
  instruction: Instruction;
  mine?: boolean;
  on?: boolean;
  onOpen: () => void;
}) {
  const i18n = useI18n();
  const { t } = i18n;
  const { api } = useSession();
  const act = useAct();
  const quick: ReactNode =
    !mine && i.status === 'done' ? (
      <Button icon={CheckIcon} onClick={() => void act(() => api.validateInstruction(i), t('insValidated'))}>
        {t('validate')}
      </Button>
    ) : mine && i.status === 'sent' ? (
      <Button icon={CheckIcon} onClick={() => void act(() => api.reportInstruction(i, 'acknowledged', ''))}>
        {t('acknowledge')}
      </Button>
    ) : null;
  return (
    <article className={`item-card ${on ? 'on' : ''}`}>
      <div className="top">
        <div>
          <Who instruction={i} mine={mine} />
          <h3 dir="auto" style={{ marginBlockStart: 12 }}>
            <button type="button" aria-current={on || undefined} onClick={onOpen}>
              {instructionName(i, i18n)}
            </button>
          </h3>
        </div>
        <CaretRightIcon size={18} weight="bold" className="flip muted" aria-hidden />
      </div>
      <Facts instruction={i} />
      {quick && <div className="acts">{quick}</div>}
    </article>
  );
}

type Asking = 'inProgress' | 'blocked' | 'done' | 'back';

export function InstructionDetail({ instruction: i, mine }: { instruction: Instruction; mine?: boolean }) {
  const i18n = useI18n();
  const { t, dayTime } = i18n;
  const { api } = useSession();
  const act = useAct();
  const [asking, setAsking] = useState<Asking | null>(null);
  const open = isInstructionOpen(i);
  const head = t(i.hostId === 'sg' ? 'headSg' : 'headMinister');
  return (
    <div>
      <Who instruction={i} mine={mine} />
      <h3 dir="auto" className="detail-title">
        {instructionName(i, i18n)}
      </h3>
      {i.voice && (
        <div style={{ marginBlockStart: 12 }}>
          <InstructionVoice instruction={i} />
        </div>
      )}
      {i.details && (
        <p className="muted pre" dir="auto">
          {i.details}
        </p>
      )}
      <Facts instruction={i} />
      <p className="muted" style={{ fontSize: '0.875rem', marginBlockStart: 12 }}>
        {t('requestedAt', { when: dayTime(i.createdAt) })}
      </p>
      {i.reviewNote && i.status === 'inProgress' && (
        <p className="note tone-urgent" style={{ marginBlockStart: 14 }}>
          <ArrowBendUpLeftIcon size={18} weight="bold" className="flip" aria-hidden />
          <span dir="auto">{t('sentBackLabel', { note: i.reviewNote })}</span>
        </p>
      )}
      {i.progressNote && (
        <p className={`note tone-${statuses[i.status][1]}`} style={{ marginBlockStart: 14 }}>
          <ChatCircleTextIcon size={18} weight="bold" aria-hidden />
          <span dir="auto">{i.progressNote}</span>
        </p>
      )}
      <div className="detail-acts">
        {!mine && i.status === 'done' && (
          <>
            <Button wide icon={CheckIcon} onClick={() => void act(() => api.validateInstruction(i), t('insValidated'))}>
              {t('validate')}
            </Button>
            <Button wide kind="outline" icon={ArrowBendUpLeftIcon} flip onClick={() => setAsking('back')}>
              {t('sendBack')}
            </Button>
          </>
        )}
        {!mine && open && (
          <Button wide kind="danger" onClick={() => void act(() => api.withdrawInstruction(i), t('insCancelled'))}>
            {t('withdrawInstruction')}
          </Button>
        )}
        {mine && i.status === 'sent' && (
          <Button wide icon={CheckIcon} onClick={() => void act(() => api.reportInstruction(i, 'acknowledged', ''))}>
            {t('acknowledge')}
          </Button>
        )}
        {mine && open && i.status !== 'sent' && (
          <>
            <Button wide icon={CheckIcon} onClick={() => setAsking('done')}>
              {t('webMarkDone')}
            </Button>
            {i.status !== 'inProgress' && (
              <Button wide kind="outline" onClick={() => setAsking('inProgress')}>
                {t('markInProgress')}
              </Button>
            )}
            {i.status !== 'blocked' && (
              <Button wide kind="ghost" onClick={() => setAsking('blocked')}>
                {t('markBlocked')}
              </Button>
            )}
          </>
        )}
      </div>
      {asking === 'back' ? (
        <NoteDialog
          title={t('sendBackTitle')}
          label={t('reason')}
          action={t('sendBack')}
          icon={ArrowBendUpLeftIcon}
          onSend={(note) => api.sendBackInstruction(i, note)}
          onClose={() => setAsking(null)}
        />
      ) : (
        asking && (
          <NoteDialog
            title={t(asking === 'blocked' ? 'blockedReason' : 'progressNoteTitle')}
            label={t('progressNoteHint', { head })}
            action={t(statuses[asking][0])}
            icon={statuses[asking][2]}
            onSend={(note) => api.reportInstruction(i, asking, note)}
            onClose={() => setAsking(null)}
          />
        )
      )}
    </div>
  );
}

export function NewInstruction({
  spoken,
  onClose,
}: {
  /** « Instruction vocale »: the microphone first, writing is optional. */
  spoken?: boolean;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api, office } = useSession();
  const now = useNow();
  const people = useColleagues();
  const [title, setTitle] = useState('');
  const [details, setDetails] = useState('');
  const [to, setTo] = useState<string[]>([]);
  const [priority, setPriority] = useState<Instruction['priority']>('normal');
  const [due, setDue] = useState('');
  const [voice, setVoice] = useState<VoiceNote | null>(null);
  const [recording, setRecording] = useState(false);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  // Rare: a browser that records heavier than it was asked to.
  const heavy = !!voice && voice.data.length > api.maxFileBytes;
  const send = () => {
    setTried(true);
    if ((!title.trim() && !voice) || !to.length || recording || heavy) return;
    void submit(
      () =>
        api
          .sendInstruction(office, {
            to: people.filter((p) => to.includes(p.id)),
            title,
            details,
            voice: voice ?? undefined,
            priority,
            dueAt: due ? fromValues(due, '17:00') : null,
          })
          .then(() => {}),
      t('instructionSent'),
    );
  };
  const nothing = !title.trim() && !voice;
  const picker = (
    <PeoplePicker
      label={t('recipients')}
      value={to}
      onChange={setTo}
      error={tried && !to.length ? t('webErrRecipients') : undefined}
    />
  );
  return (
    <Dialog
      title={t(spoken ? 'voiceInstruction' : 'newInstruction')}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button icon={PaperPlaneTiltIcon} busy={busy} disabled={recording} onClick={send}>
            {t('send')}
          </Button>
        </>
      }
    >
      <div className="form">
        {spoken && picker}
        <div>
          <VoiceBox note={voice} onChange={setVoice} onRecording={setRecording} autoStart={spoken} />
          {heavy && (
            <p className="err" role="alert">
              {t('webVoiceTooLong')}
            </p>
          )}
          {tried && spoken && nothing && (
            <p className="err" role="alert">
              {t('webErrVoice')}
            </p>
          )}
        </div>
        <Field
          label={t(spoken || voice ? 'instructionTitleOptional' : 'instructionTitle')}
          placeholder={t('instructionTitleHint')}
          maxLength={200}
          value={title}
          onChange={setTitle}
          error={tried && !spoken && nothing ? t('webErrInstruction') : undefined}
        />
        {!spoken && (
          <>
            <Field multiline label={t('instructionDetails')} maxLength={1000} value={details} onChange={setDetails} />
            {picker}
          </>
        )}
        <Chips
          label={t('priorityLabel')}
          value={priority}
          onChange={setPriority}
          options={(Object.keys(priorities) as Instruction['priority'][]).map((p) => ({
            value: p,
            label: t(priorities[p][0]),
          }))}
        />
        <Field label={t('dueDate')} type="date" min={dateValue(now)} value={due} onChange={setDue} />
      </div>
    </Dialog>
  );
}
