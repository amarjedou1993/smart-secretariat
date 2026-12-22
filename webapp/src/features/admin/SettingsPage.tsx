import type { Icon } from "../../ui/glyph";
import {
  BankIcon,
  LockSimpleIcon,
  MapPinIcon,
  PlusIcon,
  SpeakerHighIcon,
  SquaresFourIcon,
  StarAndCrescentIcon,
  UsersFourIcon,
  XIcon,
} from "../../ui/icons";
import { type ReactNode, useState } from "react";
import { useNow } from "../../app/clock";
import { useSettings } from "../../app/data";
import { useSession } from "../../app/session";
import {
  type AppModule,
  appModules,
  type AppSettings,
} from "../../data/models";
import { useI18n } from "../../i18n";
import { hijriLabel } from "../../lib/time";
import { Button, Chips, Field, SwitchRow, useSubmit } from "../../ui/kit";
import { PageHeader } from "../../ui/tools";
import { moduleBody, moduleLook, moduleName } from "./modules";
import { MomentField } from "../../ui/moment";

const packs: Record<string, readonly AppModule[]> = {
  packEssential: [],
  packCabinet: ["audiences", "instructions", "folders"],
  packFull: appModules,
};
type Section = "modules" | "protocol" | "ministry" | "meetings" | "voice";

const clockOf = (m: number) =>
  `${String(Math.floor(m / 60)).padStart(2, "0")}:${String(m % 60).padStart(2, "0")}`;
const minutesOf = (v: string) =>
  Number(v.slice(0, 2)) * 60 + Number(v.slice(3, 5));

/**
 * What holds for the whole installation. Nothing reaches the tablets by a
 * mistaken tap: a change waits for « Enregistrer ».
 */
export function SettingsPage() {
  const { t, lang } = useI18n();
  const { api } = useSession();
  const now = useNow();
  const saved = useSettings();
  const [draft, setDraft] = useState<Partial<AppSettings>>({});
  const [section, setSection] = useState<Section>("modules");
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(() => {
    setDraft({});
    setTried(false);
  });
  const s = { ...saved, ...draft };
  const same = (k: keyof AppSettings) =>
    JSON.stringify(s[k]) === JSON.stringify(saved[k]);
  const set = (change: Partial<AppSettings>) =>
    setDraft({ ...draft, ...change });
  const changed = (Object.keys(draft) as (keyof AppSettings)[]).filter(
    (k) => !same(k),
  );
  const nameMissing = !s.ministryFr.trim() || !s.ministryAr.trim();
  const prayerWrong = s.prayerEnd <= s.prayerStart;

  function save() {
    setTried(true);
    if (nameMissing) return setSection("ministry");
    if (prayerWrong) return setSection("protocol");
    void submit(
      () =>
        api.saveSettings(
          Object.fromEntries(
            changed.map((k) => [k, s[k]]),
          ) as Partial<AppSettings>,
        ),
      t("settingsSaved"),
    );
  }

  const sections: Record<
    Section,
    { icon: Icon; title: string; hint?: string; body: () => ReactNode }
  > = {
    modules: {
      icon: SquaresFourIcon,
      title: "settingsModules",
      hint: "settingsModulesHint",
      body: () => (
        <Modules
          off={s.modulesOff}
          onChange={(modulesOff) => set({ modulesOff })}
        />
      ),
    },
    protocol: {
      icon: StarAndCrescentIcon,
      title: "settingsProtocol",
      hint: "settingsProtocolHint",
      body: () => (
        <div className="form">
          <fieldset className="field">
            <legend>{t("fridayPrayer")}</legend>
            <div className="two">
              <MomentField
                label={t("prayerFrom")}
                time={clockOf(s.prayerStart)}
                onTime={(v) => set({ prayerStart: minutesOf(v) })}
              />
              <MomentField
                label={t("prayerTo")}
                time={clockOf(s.prayerEnd)}
                error={prayerWrong ? t("webErrEnd") : undefined}
                onTime={(v) => set({ prayerEnd: minutesOf(v) })}
              />
            </div>
          </fieldset>
          <div>
            <Chips
              label={t("hijriAdjust")}
              value={s.hijriAdjust}
              options={[-2, -1, 0, 1, 2].map((d) => ({
                value: d,
                label: (
                  <span dir="ltr">
                    {d > 0 ? `+${d}` : d < 0 ? `−${-d}` : 0}
                  </span>
                ),
              }))}
              onChange={(hijriAdjust) => set({ hijriAdjust })}
            />
            <p
              className="muted"
              style={{ marginBlockStart: 8, fontSize: "0.875rem" }}
            >
              {t("hijriAdjustHint", {
                date: hijriLabel(now, lang, s.hijriAdjust),
              })}
            </p>
          </div>
        </div>
      ),
    },
    ministry: {
      icon: BankIcon,
      title: "settingsMinistry",
      hint: "settingsMinistryHint",
      body: () => (
        <div className="form">
          <Field
            label={t("ministryFrLabel")}
            value={s.ministryFr}
            maxLength={80}
            error={
              tried && !s.ministryFr.trim() ? t("errMinistryName") : undefined
            }
            onChange={(ministryFr) => set({ ministryFr })}
          />
          <Field
            label={t("ministryArLabel")}
            value={s.ministryAr}
            maxLength={80}
            error={
              tried && !s.ministryAr.trim() ? t("errMinistryName") : undefined
            }
            onChange={(ministryAr) => set({ ministryAr })}
          />
        </div>
      ),
    },
    meetings: {
      icon: UsersFourIcon,
      title: "settingsMeetings",
      body: () => (
        <div className="form">
          <Places
            places={
              s.rooms.length
                ? s.rooms
                : [t("webRoomMinister"), t("webRoomCabinet")]
            }
            onChange={(rooms) => set({ rooms })}
          />
          <Chips
            label={t("reminderLabel")}
            value={s.reminderMinutes}
            options={[5, 10, 15, 30].map((m) => ({
              value: m,
              label: t("minutesShort", { count: m }),
            }))}
            onChange={(reminderMinutes) => set({ reminderMinutes })}
          />
        </div>
      ),
    },
    voice: {
      icon: SpeakerHighIcon,
      title: "settingsVoice",
      body: () => (
        <div className="form">
          <SwitchRow
            label={t("voiceLabel")}
            hint={t("voiceHint")}
            on={s.voice}
            onChange={(voice) => set({ voice })}
          />
        </div>
      ),
    },
  };
  const shown = sections[section];
  return (
    <>
      <PageHeader title={t("navSettings")} subtitle={t("settingsSubtitle")} />
      <div className="settings">
        <nav className="section-chips" aria-label={t("webSections")}>
          <ul className="chips">
            {(Object.keys(sections) as Section[])
              .filter(
                (k) => k !== "protocol" || !s.modulesOff.includes("protocol"),
              )
              .map((k) => {
                const I = sections[k].icon;
                return (
                  <li key={k}>
                    <button
                      type="button"
                      className="chip"
                      aria-current={k === section}
                      onClick={() => setSection(k)}
                    >
                      <I
                        size={18}
                        weight={k === section ? "fill" : undefined}
                        aria-hidden
                      />
                      {t(sections[k].title)}
                    </button>
                  </li>
                );
              })}
          </ul>
        </nav>
        <div>
          <section>
            <div className="lead">
              <h2>{t(shown.title)}</h2>
              {shown.hint && <p>{t(shown.hint)}</p>}
            </div>
            {shown.body()}
          </section>
          {changed.length > 0 && (
            <div
              className="savebar"
              role="region"
              aria-label={t("settingsUnsavedShort")}
            >
              <p role="status">{t("settingsUnsavedShort")}</p>
              <Button
                kind="ghost"
                onClick={() => {
                  setDraft({});
                  setTried(false);
                }}
              >
                {t("cancel")}
              </Button>
              <Button busy={busy} onClick={save}>
                {t("save")}
              </Button>
            </div>
          )}
        </div>
      </div>
    </>
  );
}

function Modules({
  off,
  onChange,
}: {
  off: AppModule[];
  onChange: (off: AppModule[]) => void;
}) {
  const { t } = useI18n();
  const isOn = (m: AppModule) => !off.includes(m);
  const pack = Object.keys(packs).find((p) =>
    appModules.every((m) => isOn(m) === packs[p].includes(m)),
  );
  return (
    <>
      <div className="form">
        <Chips
          hideLabel
          label={t("settingsModules")}
          value={pack ?? "packCustom"}
          options={[...Object.keys(packs), ...(pack ? [] : ["packCustom"])].map(
            (p) => ({ value: p, label: t(p) }),
          )}
          onChange={(p) =>
            packs[p] &&
            onChange(appModules.filter((m) => !packs[p].includes(m)))
          }
        />
        <p className="page-hint">
          <LockSimpleIcon size={16} aria-hidden />
          {t("moduleCore")}
        </p>
      </div>
      <div className="box rows modules">
        {appModules.map((m) => (
          <SwitchRow
            key={m}
            icon={moduleLook[m][0]}
            tone={moduleLook[m][1]}
            label={t(moduleName[m])}
            hint={t(moduleBody(m))}
            on={isOn(m)}
            onChange={(on) =>
              onChange(appModules.filter((x) => (x === m ? !on : !isOn(x))))
            }
          />
        ))}
      </div>
    </>
  );
}

function Places({
  places,
  onChange,
}: {
  places: string[];
  onChange: (p: string[]) => void;
}) {
  const { t } = useI18n();
  const [name, setName] = useState("");
  const add = () => {
    const n = name.trim();
    if (!n || places.includes(n)) return;
    onChange([...places, n]);
    setName("");
  };
  return (
    <div className="field">
      <span className="label">{t("roomsLabel")}</span>
      <p className="muted" style={{ fontSize: "0.875rem" }}>
        {t("roomsHint")}
      </p>
      <ul className="places">
        {places.map((p) => (
          <li key={p} className="inner">
            <MapPinIcon size={17} aria-hidden />
            <span dir="auto">{p}</span>
            {places.length > 1 && (
              <button
                type="button"
                className="dots"
                aria-label={t("webRemove", { name: p })}
                onClick={() => onChange(places.filter((x) => x !== p))}
              >
                <XIcon size={16} aria-hidden />
              </button>
            )}
          </li>
        ))}
      </ul>
      <form
        style={{ display: "flex", gap: 10, alignItems: "end" }}
        onSubmit={(e) => {
          e.preventDefault();
          add();
        }}
      >
        <div style={{ flex: 1 }}>
          <Field
            label={t("roomName")}
            value={name}
            maxLength={60}
            onChange={setName}
          />
        </div>
        <Button
          kind="outline"
          type="submit"
          icon={PlusIcon}
          style={{ minHeight: 50 }}
        >
          {t("webAdd")}
        </Button>
      </form>
    </div>
  );
}
