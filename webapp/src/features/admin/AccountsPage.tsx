import {
  CopyIcon,
  DesktopIcon,
  DeviceTabletIcon,
  DotsThreeIcon,
  KeyIcon,
  LockKeyIcon,
  MagnifyingGlassIcon,
  PasswordIcon,
  PlusIcon,
  UserMinusIcon,
  UsersIcon,
} from "../../ui/icons";
import { useState } from "react";
import { useAccounts, usePeople } from "../../app/data";
import { useSession, useUser } from "../../app/session";
import type { Account, Role } from "../../data/models";
import { onlyMySpace, roleKey } from "../../data/roles";
import { useI18n } from "../../i18n";
import { matches } from "../../lib/search";
import {
  Button,
  Dialog,
  Empty,
  Loaded,
  Menu,
  useAct,
  useSubmit,
} from "../../ui/kit";
import { PageHeader } from "../../ui/tools";
import { GrantsDialog } from "./GrantsDialog";
import { CodeDialog, ResetSecret } from "./AccountKeys";
import { CreateAccount } from "./CreateAccount";
import { Select } from "../../ui/select";

export function useRoleOptions() {
  const { t } = useI18n();
  return (Object.keys(roleKey) as Role[]).map((r) => ({
    value: r,
    label: t(roleKey[r]),
  }));
}

/** Who can sign in, on which device, with which role. */
export function AccountsPage() {
  const { t } = useI18n();
  const live = useAccounts();
  const [query, setQuery] = useState("");
  const [creating, setCreating] = useState(false);
  return (
    <>
      <PageHeader title={t("accountsTitle")} subtitle={t("accountsSubtitle")} />
      <div className="toolbar">
        <label className="search" style={{ flex: "0 1 420px" }}>
          <span className="sr">{t("filterSearchAccounts")}</span>
          <MagnifyingGlassIcon size={18} aria-hidden />
          <input
            className="input"
            type="search"
            placeholder={t("filterSearchAccounts")}
            maxLength={80}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
        </label>
        <Button icon={PlusIcon} onClick={() => setCreating(true)}>
          {t("addAccount")}
        </Button>
      </div>
      <section className="box accounts" aria-label={t("accountsTitle")}>
        <Loaded live={live}>
          {(all) => {
            const found = all.filter((a) =>
              matches(query.trim(), a.displayName, a.email, t(roleKey[a.role])),
            );
            return found.length ? (
              <>
                <p className="kicker table-head" aria-hidden>
                  <span>{t("colPerson")}</span>
                  <span>{t("colType")}</span>
                  <span>{t("webCode")}</span>
                  <span>{t("colRole")}</span>
                </p>
                <ul className="inner rows">
                  {found.map((a) => (
                    <AccountRow key={a.uid} account={a} />
                  ))}
                </ul>
              </>
            ) : (
              <Empty icon={UsersIcon}>{t("noResults")}</Empty>
            );
          }}
        </Loaded>
      </section>
      {creating && <CreateAccount onClose={() => setCreating(false)} />}
    </>
  );
}

function AccountRow({ account: a }: { account: Account }) {
  const { t } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const roles = useRoleOptions();
  const [revoking, setRevoking] = useState(false);
  const [granting, setGranting] = useState(false);
  const [resetting, setResetting] = useState(false);
  const [renewed, setRenewed] = useState<Account | null>(null);
  // Only staff are entrusted with more; the offices have it by function.
  const card = usePeople().data?.find((p) => p.id === a.personId);
  const person = onlyMySpace(a.role) ? card : undefined;
  const me = useUser().uid === a.uid;
  const tablet = a.kind === "device";
  const code = a.enrolmentCode;
  return (
    <li className="account">
      <div className="person-line">
        <span className="avatar" aria-hidden>
          {a.initials}
        </span>
        <div>
          <b dir="auto">{a.displayName}</b>
          {a.email && (
            <small>
              <bdi dir="ltr">{a.email}</bdi>
            </small>
          )}
        </div>
      </div>
      <div className="access">
        <span className={`pill ${tablet ? "gold" : ""}`}>
          {tablet ? (
            <DeviceTabletIcon size={15} aria-hidden />
          ) : (
            <DesktopIcon size={15} aria-hidden />
          )}
          {t(tablet ? "accountKindDevice" : "accountKindDashboard")}
        </span>
      </div>
      <span className={`code ${code ? "" : "none"}`} dir="ltr">
        {code ? <span className="sr">{t("webCode")} </span> : null}
        {code ?? "—"}
      </span>
      <div className="role">
        {me ? (
          <span className="self">{t(roleKey[a.role])}</span>
        ) : (
          <Select
            hideLabel
            label={`${t("roleLabel")} · ${a.displayName}`}
            value={a.role}
            options={roles}
            onChange={(role) =>
              void act(
                () => api.setRole(a, role),
                t("webRoleSet", {
                  name: a.displayName,
                  role: t(roleKey[role]),
                }),
                () => api.setRole(a, a.role),
              )
            }
          />
        )}
      </div>
      {me ? (
        <span
          className="muted"
          style={{ textAlign: "center", fontSize: "0.8125rem" }}
        >
          {t("webYou")}
        </span>
      ) : (
        <Menu
          label={a.displayName}
          items={[
            ...(code
              ? [
                  {
                    label: t("webCopyCode"),
                    icon: CopyIcon,
                    onPick: () =>
                      void act(
                        () => navigator.clipboard.writeText(code),
                        t("webCopied"),
                      ),
                  },
                ]
              : []),
            ...(person
              ? [
                  {
                    label: t("grantsTitle"),
                    icon: KeyIcon,
                    onPick: () => setGranting(true),
                  },
                ]
              : []),
            ...(tablet && api.newEnrolmentCode
              ? [
                  {
                    label: t("newEnrolmentCode"),
                    icon: DeviceTabletIcon,
                    onPick: () =>
                      void act(async () =>
                        setRenewed(await api.newEnrolmentCode!(a)),
                      ),
                  },
                ]
              : []),
            ...(api.resetSecret
              ? [
                  {
                    label: t(tablet ? "newPin" : "newPassword"),
                    icon: tablet ? PasswordIcon : LockKeyIcon,
                    onPick: () => setResetting(true),
                  },
                ]
              : []),
            {
              label: t("revoke"),
              icon: UserMinusIcon,
              danger: true,
              onPick: () => setRevoking(true),
            },
          ]}
          button={(p) => (
            <button
              type="button"
              className="dots"
              aria-label={`${t("webMore")} · ${a.displayName}`}
              {...p}
            >
              <DotsThreeIcon size={22} aria-hidden />
            </button>
          )}
        />
      )}
      {granting && person && (
        <GrantsDialog person={person} onClose={() => setGranting(false)} />
      )}
      {resetting && (
        <ResetSecret account={a} onClose={() => setResetting(false)} />
      )}
      {renewed && (
        <CodeDialog account={renewed} onClose={() => setRenewed(null)} />
      )}
      {revoking && <Revoke account={a} onClose={() => setRevoking(false)} />}
    </li>
  );
}

function Revoke({
  account: a,
  onClose,
}: {
  account: Account;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api } = useSession();
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      narrow
      title={t("revoke")}
      onClose={onClose}
      foot={
        <Button
          kind="danger"
          busy={busy}
          onClick={() =>
            void submit(
              () => api.revokeAccount(a),
              t("webRevoked", { name: a.displayName }),
            )
          }
        >
          {t("revoke")}
        </Button>
      }
    >
      <p>{t("revokeConfirm", { name: a.displayName })}</p>
    </Dialog>
  );
}
