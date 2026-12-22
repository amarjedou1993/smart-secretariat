import type { Icon } from "../ui/glyph";
import {
  BellIcon,
  CaretDownIcon,
  CrownIcon,
  FlagIcon,
  MegaphoneSimpleIcon,
  PhoneIcon,
  SignatureIcon,
  SpeakerHighIcon,
  SpeakerSlashIcon,
  UsersFourIcon,
  WarningCircleIcon,
} from "../ui/icons";
import { useState } from "react";
import { useSounds } from "../app/entrusted";
import { useSession, useUser } from "../app/session";
import {
  type AlertType,
  alertTypes,
  type SoundName,
  soundNames,
} from "../data/models";
import { useI18n } from "../i18n";
import { hush, play } from "../lib/sounds";
import { Chips, Dialog, Tile, useAct } from "../ui/kit";

const alerts: Record<AlertType, [string, Icon]> = {
  vip: ["alertVip", CrownIcon],
  urgent: ["alertUrgent", WarningCircleIcon],
  meeting: ["alertMeeting", UsersFourIcon],
  protocol: ["alertProtocol", FlagIcon],
  summons: ["alertSummons", MegaphoneSimpleIcon],
  call: ["alertCall", PhoneIcon],
  folder: ["alertFolder", SignatureIcon],
  update: ["alertUpdate", BellIcon],
};
const names: Record<SoundName, string> = {
  soft: "soundSoft",
  crystal: "soundCrystal",
  marimba: "soundMarimba",
  carillon: "soundCarillon",
  strings: "soundStrings",
  call: "soundCall",
  urgent: "soundUrgent",
  silent: "soundSilent",
};

/** One line per kind of alert. A tap opens its sounds; each plays as it is chosen. */
export function SoundSettings({ onClose }: { onClose: () => void }) {
  const { t } = useI18n();
  const { api } = useSession();
  const { uid } = useUser();
  const act = useAct();
  const sounds = useSounds();
  const [open, setOpen] = useState<AlertType | null>(null);
  const close = () => {
    hush();
    onClose();
  };
  return (
    <Dialog title={t("soundsTitle")} onClose={close}>
      <p className="muted">{t("soundsSubtitle")}</p>
      <ul className="sounds">
        {alertTypes.map((a) => {
          const [word, icon] = alerts[a];
          return (
            <li key={a} className="inner">
              <button
                type="button"
                aria-expanded={open === a}
                onClick={() => setOpen(open === a ? null : a)}
              >
                <Tile icon={icon} />
                <span>
                  <b>{t(word)}</b>
                  <small>{t(names[sounds[a]])}</small>
                </span>
                <CaretDownIcon size={18} className="muted" aria-hidden />
              </button>
              {open === a && (
                <Chips
                  hideLabel
                  label={t("soundsOf", { alert: t(word) })}
                  value={sounds[a]}
                  onChange={(s) => {
                    play(s);
                    void act(() => api.saveSounds(uid, { ...sounds, [a]: s }));
                  }}
                  options={soundNames.map((s) => ({
                    value: s,
                    label: t(names[s]),
                    icon: s === "silent" ? SpeakerSlashIcon : SpeakerHighIcon,
                  }))}
                />
              )}
            </li>
          );
        })}
      </ul>
    </Dialog>
  );
}
