import { MicrophoneIcon } from "../ui/icons";
import { useState } from "react";
import { useModules } from "../app/data";
import { useI18n } from "../i18n";
import { NewInstruction } from "./instructions";

/**
 * Opens the microphone: a wide button nobody can miss, on the home of the
 * Minister and the SG and at the top of « Instructions ».
 */
export function VoiceCard() {
  const { t } = useI18n();
  const on = useModules()("instructions");
  const [speaking, setSpeaking] = useState(false);
  if (!on) return null;
  return (
    <>
      <button
        type="button"
        className="box voice-card tone-instructions"
        onClick={() => setSpeaking(true)}
      >
        <span className="mic" aria-hidden>
          <MicrophoneIcon weight="fill" />
        </span>
        <span className="words">
          <b>{t("voiceInstruction")}</b>{" "}
          <small>{t("voiceInstructionHint")}</small>
        </span>
        {/* A voice, drawn: says « speak » before a word is read. */}
        <span className="wave" aria-hidden>
          {[12, 24, 16, 32, 20, 8].map((h) => (
            <i key={h} style={{ height: h }} />
          ))}
        </span>
      </button>
      {speaking && <NewInstruction spoken onClose={() => setSpeaking(false)} />}
    </>
  );
}
