import type { Icon } from '../ui/glyph';
import { SwipeRow } from '../ui/Swipe';
import {
  ArrowBendUpLeftIcon,
  CalendarBlankIcon,
  CaretRightIcon,
  CheckCircleIcon,
  CheckIcon,
  ClipboardTextIcon,
  PaperPlaneTiltIcon,
  ProhibitIcon,
  FlagBannerIcon,
  HourglassMediumIcon,
  SealCheckIcon,
  MicrophoneIcon,
  WarningIcon,
} from '../ui/icons';
import { type ReactNode, useState } from 'react';
import { useNow } from '../app/clock';
import { usePeople } from '../app/data';
import { useSession } from '../app/session';
import { instructionName, useOfficeName } from '../app/words';
import type { VoiceNote } from '../data/api';
import { type Instruction, type InstructionStatus, isInstructionLate, isInstructionOpen, recordingsOf } from '../data/models';
import { useI18n } from '../i18n';
import { useMedia } from '../lib/media';
import { dateValue, fromValues } from '../lib/time';
import { Button, Chips, Dialog, Fact, Field, Pill, Portrait, Tile, type Tone, useAct, useSubmit, FactBox } from '../ui/kit';
import { NoteDialog } from '../ui/NoteDialog';
import { PeoplePicker, useColleagues } from '../ui/PeoplePicker';
import { clockOf } from './calls';
import { InstructionVoice, VoiceBox } from './voice';
import { MomentField } from '../ui/moment';

const statuses: Record<InstructionStatus, [string, Tone, Icon]> = {
  sent: ['insSent', 'progress', PaperPlaneTiltIcon],
  acknowledged: ['insAcknowledged', 'info', CheckIcon],
  inProgress: ['insInProgress', 'info', HourglassMediumIcon],
  blocked: ['insBlocked', 'urgent', WarningIcon],
  done: ['insDone', 'accent', CheckCircleIcon],
  validated: ['insValidated', 'ok', SealCheckIcon],
  cancelled: ['insCancelled', 'muted', ProhibitIcon],
};
/** Where an instruction stands: one word, one colour, one icon. */
export function instructionLook(i: Instruction): { word: string; tone: Tone; icon: Icon } {
  const [word, tone, icon] = statuses[i.status];
  return { word, tone, icon };
}
const priorities: Record<Instruction['priority'], [string, Tone]> = {
  normal: ['priorityNormal', 'muted'],
  high: ['priorityHigh', 'accent'],
  urgent: ['priorityUrgent', 'urgent'],
};

/** How long the recordings last together, or null when nothing was spoken. */
const spokenFor = (i: Instruction) => {
  const all = recordingsOf(i);
  return all.length ? clockOf(all.reduce((sum, r) => sum + r.seconds, 0) * 1000) : null;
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
  const officeName = useOfficeName();
  const person = usePeople().data?.find((p) => p.id === i.toPersonId);
  return (
    <div className="person-line">
      {mine ? <Tile icon={ClipboardTextIcon} tone={statuses[i.status][1]} /> : <Portrait person={person} name={i.toName} />}
      <div>
        <b dir="auto">{mine ? officeName(i.fromName) : i.toName}</b>
      </div>
    </div>
  );
}

function Facts({ instruction: i, pill }: { instruction: Instruction; pill?: boolean }) {
  const { t, dayTime } = useI18n();
  const late = isInstructionLate(i, useNow());
  const [word, tone] = priorities[i.priority];
  const spoken = spokenFor(i);
  return (
    <p className="facts" style={{ alignItems: 'center', marginBlockStart: 10 }}>
      {pill && <InstructionPill instruction={i} />}
      {spoken && <Fact icon={MicrophoneIcon}>{spoken}</Fact>}
      {i.priority !== 'normal' && (
        <Fact icon={FlagBannerIcon} tone={tone} filled>
          {t(word)}
        </Fact>
      )}
      {i.dueAt && (
        <Fact icon={CalendarBlankIcon} tone={late ? 'urgent' : undefined} dark>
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
  const { t, shortDue } = i18n;
  const { api } = useSession();
  const act = useAct();
  const phone = useMedia('(max-width: 599px)');
  const [returning, setReturning] = useState(false);
  const person = usePeople().data?.find((p) => p.id === i.toPersonId);
  const late = isInstructionLate(i, useNow());
  const report = !mine && i.status === 'done';
  const spoken = spokenFor(i);
  const quick: ReactNode = report ? (
    <Button icon={CheckIcon} onClick={() => void act(() => api.validateInstruction(i), t('insValidated'))}>
      {t('validate')}
    </Button>
  ) : mine && i.status === 'sent' ? (
    <Button icon={CheckIcon} onClick={() => void act(() => api.reportInstruction(i, 'acknowledged', ''))}>
      {t('acknowledge')}
    </Button>
  ) : null;
  const title = (
    <h3 dir="auto">
      <button type="button" aria-current={on || undefined} onClick={onOpen}>
        {instructionName(i, i18n)}
      </button>
    </h3>
  );
  const old = i.status === 'validated' || i.status === 'cancelled' ? clearTask(i) : undefined;
  // The state says something the section does not.
  const pill = mine || ['blocked', 'cancelled'].includes(i.status);
  if (phone && !mine) {
    // One row of a list, as in a mail box.
    return (
      <SwipeRow as="article" className="item-card mail" clear={old}>
        <Portrait person={person} name={i.toName} />
        <div>
          <p className="from">
            <span className="clip" dir="auto">
              {i.toName}
            </span>
            {i.dueAt && <time className={late ? 'tone-urgent' : ''}>{shortDue(i.dueAt)}</time>}
          </p>
          {title}
          {(pill || spoken || i.priority !== 'normal') && (
            <p className="chips">
              {pill && <InstructionPill instruction={i} />}
              {i.priority !== 'normal' && (
                <Pill tone={priorities[i.priority][1]} dot>
                  {t(priorities[i.priority][0])}
                </Pill>
              )}
              {spoken && <Pill icon={MicrophoneIcon}>{spoken}</Pill>}
            </p>
          )}
          {quick && (
            <div className="acts">
              {quick}
              <Button kind="soft" onClick={() => setReturning(true)}>
                {t('sendBack')}
              </Button>
            </div>
          )}
        </div>
        {returning && <SendBack instruction={i} onClose={() => setReturning(false)} />}
      </SwipeRow>
    );
  }
  return (
    <SwipeRow as="article" className={`item-card ${on ? 'on' : ''}`} clear={old}>
      <Who instruction={i} mine={mine} />
      {title}
      <Facts instruction={i} pill={pill} />
      {quick && (
        <div className="acts">
          {quick}
          <CaretRightIcon size={18} className="flip muted" aria-hidden />
        </div>
      )}
    </SwipeRow>
  );
}

/** A task that is over can be swiped away; it comes back if reopened. */
export const clearTask = (i: Instruction) => ({ kind: 'task' as const, id: i.id, at: i.updatedAt ?? i.createdAt });

type Asking = 'inProgress' | 'blocked' | 'done' | 'back';

export function InstructionDetail({ instruction: i, mine }: { instruction: Instruction; mine?: boolean }) {
  const i18n = useI18n();
  const { t } = i18n;
  const { api } = useSession();
  const act = useAct();
  const [asking, setAsking] = useState<Asking | null>(null);
  const open = isInstructionOpen(i);
  const head = t(i.hostId === 'sg' ? 'headSg' : 'headMinister');
  return (
    <div>
      <div className="who-line">
        <Who instruction={i} mine={mine} />
        <InstructionPill instruction={i} />
      </div>
      <h3 dir="auto" className="detail-title">
        {instructionName(i, i18n)}
      </h3>
      <Facts instruction={i} />
      <InstructionVoice instruction={i} />
      <FactBox
        facts={[
          [t('instructionDetails'), i.details],
          [t('progressNoteTitle'), i.progressNote],
        ]}
      />
      {i.reviewNote && i.status === 'inProgress' && (
        <p className="note tone-urgent" style={{ marginBlockStart: 14 }}>
          <ArrowBendUpLeftIcon size={18} className="flip" aria-hidden />
          <span dir="auto">{t('sentBackLabel', { note: i.reviewNote })}</span>
        </p>
      )}
      <div className="detail-acts row">
        {!mine && i.status === 'done' && (
          <>
            <Button icon={CheckIcon} onClick={() => void act(() => api.validateInstruction(i), t('insValidated'))}>
              {t('validate')}
            </Button>
            <Button kind="outline" icon={ArrowBendUpLeftIcon} flip onClick={() => setAsking('back')}>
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
        <SendBack instruction={i} onClose={() => setAsking(null)} />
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

function SendBack({ instruction: i, onClose }: { instruction: Instruction; onClose: () => void }) {
  const { t } = useI18n();
  const { api } = useSession();
  return (
    <NoteDialog
      title={t('sendBackTitle')}
      label={t('reason')}
      action={t('sendBack')}
      icon={ArrowBendUpLeftIcon}
      onSend={(note) => api.sendBackInstruction(i, note)}
      onClose={onClose}
    />
  );
}

export function NewInstruction({
  spoken,
  preset,
  onClose,
}: {
  /** « Instruction vocale »: the microphone first, writing is optional. */
  spoken?: boolean;
  /** Understood from a spoken order, to be finished by hand. */
  preset?: { title: string; to: string[]; urgent: boolean; due: Date | null };
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api, office } = useSession();
  const now = useNow();
  const people = useColleagues();
  const [title, setTitle] = useState(preset?.title ?? '');
  const [details, setDetails] = useState('');
  const [to, setTo] = useState<string[]>(preset?.to ?? []);
  const [priority, setPriority] = useState<Instruction['priority']>(preset?.urgent ? 'urgent' : 'normal');
  const [due, setDue] = useState(preset?.due ? dateValue(preset.due) : '');
  const [voices, setVoices] = useState<VoiceNote[]>([]);
  const [recording, setRecording] = useState(false);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);
  // Rare: a browser that records heavier than it was asked to.
  const heavy = voices.some((v) => v.data.length > api.maxFileBytes);
  const nothing = !title.trim() && !voices.length;
  const send = () => {
    setTried(true);
    if (nothing || !to.length || recording || heavy) return;
    void submit(
      () =>
        api
          .sendInstruction(office, {
            to: people.filter((p) => to.includes(p.id)),
            title,
            details,
            voices,
            priority,
            dueAt: due ? fromValues(due, '17:00') : null,
          })
          .then(() => {}),
      t('instructionSent'),
    );
  };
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
        <Button busy={busy} disabled={recording} onClick={send}>
          {t('send')}
        </Button>
      }
    >
      <div className="form">
        <div>
          <VoiceBox notes={voices} onChange={setVoices} onRecording={setRecording} large={spoken} />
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
        {spoken && picker}
        <Field
          label={t(spoken || voices.length ? 'instructionTitleOptional' : 'instructionTitle')}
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
        <MomentField label={t('dueDate')} min={dateValue(now)} optional date={due} onDate={setDue} />
      </div>
    </Dialog>
  );
}
