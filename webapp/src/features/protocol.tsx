import type { Icon } from "../ui/glyph";
import { FlagBannerIcon, SparkleIcon, StarAndCrescentIcon } from "../ui/icons";
import { useSettings } from "../app/data";
import {
  type ProtocolDay,
  type ProtocolKind,
  protocolOn,
} from "../data/protocol";
import { useI18n } from "../i18n";
import type { Tone } from "../ui/kit";

export const protocolIcon: Record<ProtocolKind, Icon> = {
  holiday: StarAndCrescentIcon,
  nationalDay: FlagBannerIcon,
  observance: SparkleIcon,
};
export const protocolTone: Record<ProtocolKind, Tone> = {
  holiday: "accent",
  nationalDay: "info",
  observance: "violet",
};
export const protocolKindKey: Record<ProtocolKind, string> = {
  holiday: "protocolKindHoliday",
  nationalDay: "protocolKindNational",
  observance: "protocolKindObservance",
};

/** « Fête nationale · Sénégal », « Aïd el-Fitr ». */
export function useProtocolTitle() {
  const { t, pick } = useI18n();
  return (d: ProtocolDay) => {
    const name = pick(d.nameFr, d.nameAr);
    return d.kind === "nationalDay"
      ? t("protocolNationalDay", { country: name })
      : name;
  };
}

/** What the ministry marks on [day]; nothing on an ordinary one. */
export function ProtocolLine({ day }: { day: Date }) {
  const title = useProtocolTitle();
  const events = protocolOn(day, useSettings());
  if (!events.length) return null;
  return (
    <ul className="protocol-line">
      {events.map(({ day: d }) => {
        const I = protocolIcon[d.kind];
        return (
          <li key={d.id} className={`pill soft tone-${protocolTone[d.kind]}`}>
            <I size={14} aria-hidden />
            <span className="clip">{title(d)}</span>
          </li>
        );
      })}
    </ul>
  );
}

/** Under a date being chosen: allowed, but worth a second look. */
export function HolidayNote({ start }: { start?: Date | null }) {
  const { t, pick } = useI18n();
  const s = useSettings();
  const holiday =
    start && protocolOn(start, s).find((e) => e.day.kind === "holiday")?.day;
  if (!holiday) return null;
  return (
    <p className="note tone-accent" role="status">
      <StarAndCrescentIcon size={18} aria-hidden />
      {t("holidayWarning", { name: pick(holiday.nameFr, holiday.nameAr) })}
    </p>
  );
}
