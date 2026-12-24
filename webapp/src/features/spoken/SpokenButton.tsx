import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useCallEngine } from '../../app/calls';
import { Finder } from '../../app/Finder';
import { useMaySpeak } from '../../app/spoken';
import { useI18n } from '../../i18n';
import type { Order } from '../../lib/spoken/orders';
import { SpeakIcon } from '../../ui/icons';
import { Button } from '../../ui/kit';
import { AppointmentEditor } from '../agenda/AppointmentEditor';
import { TimeDialog } from '../audience';
import { NewInstruction } from '../instructions';
import { useMovable } from './place';
import { SpokenPanel } from './SpokenPanel';

/**
 * « Parler »: one round button over every page of the Minister and the SG.
 * It hears only once pressed.
 */
export function SpokenButton({ inBar }: { /** With its word, in the top bar of the big screen. */ inBar?: boolean }) {
  const { t } = useI18n();
  const may = useMaySpeak();
  const { state: call } = useCallEngine();
  const go = useNavigate();
  const [speaking, setSpeaking] = useState(false);
  /** What the voice began and a form finishes. */
  const [form, setForm] = useState<Order | null>(null);
  if (!may) return null;
  const close = () => setForm(null);
  return (
    <>
      {/* The microphone belongs to the call as long as it lasts. */}
      {!call && inBar && (
        <Button className="spoken-word" icon={SpeakIcon} onClick={() => setSpeaking(true)}>
          {t('spokenOpen')}
        </Button>
      )}
      {!call && !inBar && <Floating label={t('spokenOpen')} onTap={() => setSpeaking(true)} />}
      {speaking && (
        <SpokenPanel
          onClose={() => setSpeaking(false)}
          onGo={(path) => {
            setSpeaking(false);
            void go(path);
          }}
          onForm={(o) => {
            setSpeaking(false);
            setForm(o);
          }}
        />
      )}
      {form?.do === 'add' && (
        <AppointmentEditor
          preset={{
            visitorName: form.name,
            organisation: '',
            categoryId: form.categoryId,
            subject: form.subject,
            urgent: form.urgent,
          }}
          start={form.start ?? form.day ?? undefined}
          onClose={close}
        />
      )}
      {form?.do === 'accept' && <TimeDialog accept request={form.request} onClose={close} />}
      {form?.do === 'dictate' && <NewInstruction spoken onClose={close} />}
      {form?.do === 'instruct' && (
        <NewInstruction
          preset={{ title: form.title, to: form.to.map((p) => p.id), urgent: form.urgent, due: form.due }}
          onClose={close}
        />
      )}
      {form?.do === 'find' && <Finder text={form.text} onClose={close} />}
    </>
  );
}

function Floating({ label, onTap }: { label: string; onTap: () => void }) {
  const { className, ...rest } = useMovable(onTap);
  return (
    <button type="button" className={`spoken-button ${className}`} aria-label={label} title={label} {...rest}>
      <SpeakIcon size={30} aria-hidden />
    </button>
  );
}
