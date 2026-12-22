import type { Icon } from "../../ui/glyph";
import {
  ArrowRightIcon,
  ClipboardTextIcon,
  DeviceTabletIcon,
  PlusIcon,
  ShieldIcon,
  ToggleRightIcon,
  UsersIcon,
} from "../../ui/icons";
import { useState } from "react";
import { Link } from "react-router";
import { useNow } from "../../app/clock";
import {
  useAccounts,
  useAudit,
  useDevices,
  useLastBackup,
  useSettings,
} from "../../app/data";
import { useUser } from "../../app/session";
import { appModules, type Device, isOnline } from "../../data/models";
import { useI18n } from "../../i18n";
import { sameDay } from "../../lib/time";
import { FigureTile } from "../../ui/figures";
import { BoxTitle, Button, Empty, Loaded, type Tone } from "../../ui/kit";
import { PageHeader } from "../../ui/tools";
import { greeting } from "../home";
import { CreateAccount } from "./CreateAccount";
import { useSeen } from "./DevicesPage";
import { LogRow } from "./log";
import { moduleName } from "./modules";

/** The super-admin's first look: is everything running, and who did what. */
export function AdminHome() {
  const i18n = useI18n();
  const { t, ar, hm, shortDay } = i18n;
  const now = useNow();
  const user = useUser();
  const accounts = useAccounts().data;
  const deviceList = useDevices();
  const devices = deviceList.data;
  const log = useAudit();
  const backup = useLastBackup();
  const off = useSettings().modulesOff;
  const [creating, setCreating] = useState(false);

  const waiting = accounts?.filter(
    (a) =>
      a.kind === "device" &&
      (a.codeWaits ??
        (a.enrolmentCode && !devices?.some((d) => d.id === a.uid))),
  ).length;
  const quiet = devices?.filter((d) => !isOnline(d, now)) ?? [];
  const online = (devices?.length ?? 0) - quiet.length;
  const names = off.map((m) => t(moduleName[m])).join(", ");
  return (
    <>
      <PageHeader
        home
        title={`${greeting(i18n, now)}${ar ? "،" : ","} ${user.displayName}`}
        subtitle={t("webAdminSubtitle")}
      />
      <section className="tiles four" aria-label={t("today")}>
        <Stat
          to="/admin/accounts"
          icon={UsersIcon}
          tone="progress"
          n={accounts?.length ?? "–"}
          label={t("webActiveAccounts")}
          hint={
            waiting
              ? t("webAwaitingCode", { count: waiting })
              : t("webAllActive")
          }
        />
        <Stat
          to="/admin/devices"
          icon={DeviceTabletIcon}
          tone="waiting"
          n={devices ? `${online} / ${devices.length}` : "–"}
          label={t("webDevicesOnline")}
          hint={
            !devices?.length
              ? t("webNoDevice")
              : !quiet.length
                ? t("webAllOnline")
                : quiet.length === 1
                  ? t("webOffline", { names: quiet[0].name })
                  : t("webOfflineCount", { count: quiet.length })
          }
        />
        <Stat
          to="/admin/settings"
          icon={ToggleRightIcon}
          tone="people"
          n={`${appModules.length - off.length} / ${appModules.length}`}
          label={t("webModulesOn")}
          hint={
            !off.length
              ? t("webAllActive")
              : off.length > 2
                ? t("webModulesOffCount", { count: off.length })
                : t(off.length > 1 ? "webModulesOff" : "webModuleOff", {
                    names,
                  })
          }
        />
        <Stat
          icon={ShieldIcon}
          tone="ok"
          n={backup ? hm(backup) : "–"}
          label={t("webLastBackup")}
          hint={
            backup
              ? sameDay(backup, now)
                ? t("webBackupToday")
                : shortDay(backup)
              : t("webBackupNone")
          }
        />
      </section>
      <div className="admin-cols">
        <section className="part">
          <div className="box-head">
            <BoxTitle icon={ClipboardTextIcon} tone="instructions">
              {t("webActivity")}
            </BoxTitle>
            <Link className="link end" to="/admin/audit">
              {t("webFullLog")}
              <ArrowRightIcon size={15} className="flip" aria-hidden />
            </Link>
          </div>
          <div className="box">
            <Loaded live={log}>
              {(all) =>
                all.length ? (
                  <ul className="inner rows log">
                    {all.slice(0, 6).map((e) => (
                      <LogRow key={e.id} entry={e} />
                    ))}
                  </ul>
                ) : (
                  <Empty icon={ClipboardTextIcon}>{t("auditEmpty")}</Empty>
                )
              }
            </Loaded>
          </div>
        </section>
        <section className="part">
          <div className="box-head">
            <BoxTitle icon={DeviceTabletIcon} tone="waiting">
              {t("navDevices")}
            </BoxTitle>
            {!!devices?.length && (
              <span className="count end" dir="ltr">
                {online} / {devices.length}
              </span>
            )}
          </div>
          <div className="box">
            <Loaded live={deviceList}>
              {(all) =>
                all.length ? (
                  <ul className="inner rows posts">
                    {[...all.filter((d) => isOnline(d, now)), ...quiet]
                      .slice(-5)
                      .map((d) => (
                        <Post key={d.id} device={d} />
                      ))}
                  </ul>
                ) : (
                  <Empty icon={DeviceTabletIcon}>{t("devicesEmpty")}</Empty>
                )
              }
            </Loaded>
            <Button wide icon={PlusIcon} onClick={() => setCreating(true)}>
              {t("addAccount")}
            </Button>
          </div>
        </section>
      </div>
      {creating && <CreateAccount onClose={() => setCreating(false)} />}
    </>
  );
}

function Post({ device: d }: { device: Device }) {
  const seen = useSeen()(d);
  return (
    <li>
      <span className={`lamp ${seen.on ? "" : "off"}`} aria-hidden />
      <span>
        <b>
          <bdi>{d.name}</bdi>
        </b>
        <small>{seen.text}</small>
      </span>
    </li>
  );
}

function Stat({
  hint,
  n,
  ...tile
}: {
  icon: Icon;
  tone: Tone;
  n: number | string;
  label: string;
  hint: string;
  to?: string;
}) {
  return (
    <FigureTile {...tile} value={<bdi dir="ltr">{n}</bdi>}>
      <small>{hint}</small>
    </FigureTile>
  );
}
