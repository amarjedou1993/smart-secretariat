import type { Icon } from "../ui/glyph";
import {
  AirplaneTiltIcon,
  BellIcon,
  ConfettiIcon,
  FlagIcon,
  HandshakeIcon,
  UserIcon,
  UsersFourIcon,
  WarningCircleIcon,
} from "../ui/icons";
import { isVisit } from "../data/events";
import type { Appointment, EventKind, VisitorCategory } from "../data/models";
import { type I18n, useI18n } from "../i18n";
import {
  categoryIcon,
  CategoryPill,
  categoryTone,
  Field,
  Pill,
  Segmented,
  SwitchRow,
  type Tone,
} from "../ui/kit";

/** The words and the icon of what the head of an office goes to. */
export const kinds: Record<EventKind, [string, Icon]> = {
  visit: ["kindVisit", UserIcon],
  mission: ["kindMission", AirplaneTiltIcon],
  protocol: ["kindProtocol", FlagIcon],
  ceremony: ["kindCeremony", ConfettiIcon],
  outsideMeeting: ["kindOutsideMeeting", HandshakeIcon],
};
export const meetingKind: [string, Icon] = ["kindMeeting", UsersFourIcon];

export interface Look {
  name: string;
  icon: Icon;
  tone: Tone;
}
/**
 * What an appointment is, in one word, one icon and one colour: the visitor's
 * category, or the kind of event, which has a colour of its own.
 */
export function lookOf(
  a: Appointment,
  c: VisitorCategory | undefined,
  { t, pick }: I18n,
): Look {
  if (isVisit(a)) {
    return {
      name: a.categoryDetail || (c ? pick(c.nameFr, c.nameAr) : ""),
      icon: categoryIcon(c),
      tone: categoryTone(c),
    };
  }
  const [word, icon] = kinds[a.kind!];
  return { name: t(word), icon, tone: "info" };
}

/** undefined: a meeting. */
export function KindPill({ kind }: { kind?: EventKind }) {
  const { t } = useI18n();
  const [word, icon] = kind ? kinds[kind] : meetingKind;
  return (
    <Pill tone={kind && kind !== "visit" ? "info" : "muted"} icon={icon}>
      {t(word)}
    </Pill>
  );
}
export function UrgentPill() {
  const { t } = useI18n();
  return (
    <Pill tone="urgent" icon={WarningCircleIcon}>
      {t("urgentPill")}
    </Pill>
  );
}
/** The category or the kind, and « Urgent » when it is. */
export function AppointmentPill({
  appointment: a,
  category,
}: {
  appointment: Appointment;
  category?: VisitorCategory;
}) {
  return (
    <>
      {isVisit(a) ? (
        <CategoryPill category={category} detail={a.categoryDetail} />
      ) : (
        <KindPill kind={a.kind!} />
      )}
      {a.urgent && <UrgentPill />}
    </>
  );
}

/** « Normale | Urgente », the same everywhere something can be urgent. */
export function UrgencyChoice({
  urgent,
  onChange,
}: {
  urgent: boolean;
  onChange: (urgent: boolean) => void;
}) {
  const { t } = useI18n();
  return (
    <div className="field">
      <span className="label" aria-hidden>
        {t("urgencyLabel")}
      </span>
      <Segmented
        wide
        label={t("urgencyLabel")}
        value={urgent ? "urgent" : "normal"}
        onChange={(v) => onChange(v === "urgent")}
        options={[
          { value: "normal", label: t("urgencyNormal"), icon: BellIcon },
          {
            value: "urgent",
            label: t("urgencyUrgent"),
            icon: WarningCircleIcon,
          },
        ]}
      />
    </div>
  );
}
/** « Autre »: who, exactly? */
export function CategoryDetail({
  value,
  onChange,
}: {
  value: string;
  onChange: (v: string) => void;
}) {
  const { t } = useI18n();
  return (
    <Field
      label={t("categoryDetailLabel")}
      placeholder={t("categoryDetailHint")}
      maxLength={60}
      autoComplete="off"
      value={value}
      onChange={onChange}
    />
  );
}
export function SpeechSwitch({
  on,
  onChange,
}: {
  on: boolean;
  onChange: (on: boolean) => void;
}) {
  const { t } = useI18n();
  return (
    <SwitchRow
      label={t("speechWanted")}
      hint={t("speechWantedHint")}
      on={on}
      onChange={onChange}
    />
  );
}
