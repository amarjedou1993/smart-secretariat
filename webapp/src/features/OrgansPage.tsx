import {
  BuildingsIcon,
  CaretRightIcon,
  PencilSimpleIcon,
  PhoneIcon,
  PlusIcon,
  XIcon,
} from "../ui/icons";
import { useState } from "react";
import { useOrgans } from "../app/data";
import { useSession, useUser } from "../app/session";
import type { OrganDraft } from "../data/api";
import type { MeetingGuest, Organ } from "../data/models";
import { canManageDirectory } from "../data/roles";
import { useI18n } from "../i18n";
import { useOpened } from "../lib/media";
import {
  Button,
  Dialog,
  Empty,
  Field,
  FieldGroup,
  Loaded,
  Portrait,
  SwitchRow,
  useSubmit,
  FactBox,
} from "../ui/kit";
import { PageHeader } from "../ui/tools";
import { monogram } from "./meetings/meeting";

/** The head, then the other contacts. */
const peopleOf = (o: Organ): MeetingGuest[] => [
  ...(o.headName
    ? [{ name: o.headName, title: o.headTitle, phone: o.phone }]
    : []),
  ...(o.contacts ?? []),
];

/** Bodies under the ministry's supervision, and whom to call there. */
export function OrgansPage() {
  const { t, pick } = useI18n();
  const live = useOrgans();
  const manage = canManageDirectory(useUser().role);
  const [opened, open] = useOpened();
  const [editing, setEditing] = useState<Organ | "new" | null>(null);
  const current = live.data?.find((o) => o.id === opened);
  return (
    <>
      <PageHeader
        title={t("organsTitle")}
        subtitle={t("organsSubtitle")}
        action={
          manage
            ? {
                icon: PlusIcon,
                label: t("addOrgan"),
                onClick: () => setEditing("new"),
              }
            : undefined
        }
      />
      <Loaded live={live}>
        {(all) =>
          all.length ? (
            <section className="box">
              <div className="organs">
                {all.map((o) => (
                  <OrganCard key={o.id} organ={o} onOpen={() => open(o.id)} />
                ))}
              </div>
            </section>
          ) : (
            <div className="box">
              <Empty icon={BuildingsIcon}>{t("noOrgans")}</Empty>
            </div>
          )
        }
      </Loaded>
      {current && !editing && (
        <Dialog
          narrow
          untitled
          title={pick(current.nameFr, current.nameAr)}
          onClose={() => open(null)}
          foot={
            manage && (
              <Button
                kind="outline"
                icon={PencilSimpleIcon}
                onClick={() => setEditing(current)}
              >
                {t("edit")}
              </Button>
            )
          }
        >
          <div className="profile">
            <span className="mono-tile" aria-hidden>
              {monogram(current)}
            </span>
            <h3>{pick(current.nameFr, current.nameAr)}</h3>
            <p dir="auto">{pick(current.nameAr, current.nameFr)}</p>
          </div>
          {peopleOf(current).length > 0 ? (
            <FactBox>
              <ul className="invitees">
                {peopleOf(current).map((g, i) => (
                  <li key={i}>
                    <div className="person-line">
                      <Portrait name={g.name} />
                      <div>
                        <b dir="auto">{g.name}</b>
                        <small dir="auto">{g.title}</small>
                      </div>
                    </div>
                    {g.phone && (
                      <a
                        className="link"
                        href={`tel:${g.phone.replace(/[^\d+]/g, "")}`}
                        dir="ltr"
                      >
                        <PhoneIcon size={16} aria-hidden />
                        {g.phone}
                      </a>
                    )}
                  </li>
                ))}
              </ul>
            </FactBox>
          ) : (
            <p className="muted centre">{t("organPeople", { count: 0 })}</p>
          )}
        </Dialog>
      )}
      {editing && (
        <OrganEditor
          existing={editing === "new" ? undefined : editing}
          onClose={() => setEditing(null)}
        />
      )}
    </>
  );
}

export function OrganCard({
  organ: o,
  onOpen,
}: {
  organ: Organ;
  onOpen: () => void;
}) {
  const { t, pick } = useI18n();
  return (
    <button type="button" className="inner organ" onClick={onOpen}>
      <span className="mono-tile" aria-hidden>
        {monogram(o)}
      </span>
      <span>
        <b>{pick(o.nameFr, o.nameAr)}</b>
        <small dir="auto">
          {[o.headName, o.headTitle].filter(Boolean).join(" · ")}
        </small>
        <small>{t("organPeople", { count: peopleOf(o).length })}</small>
      </span>
      <CaretRightIcon size={18} className="flip" aria-hidden />
    </button>
  );
}

function OrganEditor({
  existing: o,
  onClose,
}: {
  existing?: Organ;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api } = useSession();
  const { busy, submit } = useSubmit(onClose);
  const [tried, setTried] = useState(false);
  const [d, setDraft] = useState<OrganDraft>({
    nameFr: o?.nameFr ?? "",
    nameAr: o?.nameAr ?? "",
    shortName: o?.shortName ?? "",
    headName: o?.headName ?? "",
    headTitle: o?.headTitle ?? "",
    phone: o?.phone ?? "",
    contacts: o?.contacts ?? [],
    active: true,
  });
  const set = (change: Partial<OrganDraft>) => setDraft({ ...d, ...change });
  const contact = (i: number, change: Partial<MeetingGuest>) =>
    set({
      contacts: d.contacts.map((c, j) => (j === i ? { ...c, ...change } : c)),
    });
  const text = (
    key: "shortName" | "headName" | "headTitle" | "phone",
    label: string,
    extra = {},
  ) => (
    <Field
      label={t(label)}
      maxLength={120}
      value={d[key] ?? ""}
      onChange={(v) => set({ [key]: v })}
      {...extra}
    />
  );
  return (
    <Dialog
      title={t(o ? "editOrgan" : "addOrgan")}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() => {
            setTried(true);
            if (d.nameFr.trim())
              void submit(() => api.saveOrgan(d, o?.id), t("organSaved"));
          }}
        >
          {t("save")}
        </Button>
      }
    >
      <div className="form">
        <FieldGroup>
          <Field
            label={t("organNameFr")}
            maxLength={160}
            value={d.nameFr}
            onChange={(nameFr) => set({ nameFr })}
            error={tried && !d.nameFr.trim() ? t("errOrganName") : undefined}
          />
          <Field
            label={t("organNameAr")}
            maxLength={160}
            value={d.nameAr}
            onChange={(nameAr) => set({ nameAr })}
          />
          {text("shortName", "organShort")}
          {text("phone", "organPhone", { type: "tel", inputMode: "tel" })}
        </FieldGroup>
        <FieldGroup>
          {text("headName", "organHead")}
          {text("headTitle", "organHeadTitle")}
        </FieldGroup>
        <fieldset className="field">
          <legend>{t("organContacts")}</legend>
          {d.contacts.map((c, i) => (
            <div key={i} className="contact-edit">
              <FieldGroup>
                <Field
                  label={t("contactName")}
                  maxLength={80}
                  value={c.name}
                  onChange={(name) => contact(i, { name })}
                />
                <Field
                  label={t("contactTitle")}
                  maxLength={120}
                  value={c.title ?? ""}
                  onChange={(title) => contact(i, { title })}
                />
                <Field
                  label={t("organPhone")}
                  type="tel"
                  maxLength={30}
                  value={c.phone ?? ""}
                  onChange={(phone) => contact(i, { phone })}
                />
              </FieldGroup>
              <button
                type="button"
                className="dots"
                aria-label={t("webRemove", { name: c.name || String(i + 1) })}
                onClick={() =>
                  set({ contacts: d.contacts.filter((_, j) => j !== i) })
                }
              >
                <XIcon size={18} aria-hidden />
              </button>
            </div>
          ))}
          <Button
            kind="ghost"
            icon={PlusIcon}
            onClick={() => set({ contacts: [...d.contacts, { name: "" }] })}
          >
            {t("addContact")}
          </Button>
        </fieldset>
        {o && (
          <SwitchRow
            label={t("statusVisible")}
            hint={t("webOrganHide")}
            on={d.active}
            onChange={(active) => set({ active })}
          />
        )}
      </div>
    </Dialog>
  );
}
