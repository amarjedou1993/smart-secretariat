import {
  ArrowDownIcon,
  ArrowUpIcon,
  CameraIcon,
  CheckIcon,
  MagnifyingGlassIcon,
  PencilSimpleIcon,
  PlusIcon,
  TagIcon,
  TrashIcon,
  UserIcon,
  UserPlusIcon,
  UsersIcon,
  UsersThreeIcon,
  XIcon,
} from "../../ui/icons";
import { useRef, useState } from "react";
import { useNow } from "../../app/clock";
import {
  useAllPeople,
  useDirectorates,
  useModules,
  usePhotoRequests,
  useStaffCategories,
} from "../../app/data";
import { useSession } from "../../app/session";
import type { PersonDraft } from "../../data/api";
import { openPosts, type Person, type StaffCategory } from "../../data/models";
import { useI18n } from "../../i18n";
import { portraitOf } from "../../lib/image";
import { matches } from "../../lib/search";
import {
  BoxTitle,
  Button,
  Dialog,
  Empty,
  Field,
  FieldGroup,
  Loaded,
  Portrait,
  Segmented,
  SwitchRow,
  useAct,
  useSubmit,
} from "../../ui/kit";
import { More } from "../../ui/Split";
import { PageHeader } from "../../ui/tools";
import { Select } from "../../ui/select";

/** Where the secretariat keeps the directory: people, portraits, categories. */
export function ManageDirectory() {
  const { t } = useI18n();
  const [tab, setTab] = useState<"people" | "categories">("people");
  return (
    <>
      <PageHeader
        back
        title={t("navManageDirectory")}
        subtitle={t("manageSubtitle")}
      />
      <Photos />
      <div className="toolbar">
        <Segmented
          label={t("navManageDirectory")}
          value={tab}
          onChange={setTab}
          options={[
            { value: "people", label: t("peopleTab") },
            { value: "categories", label: t("categoriesTab") },
          ]}
        />
      </div>
      {tab === "people" ? <People /> : <Categories />}
    </>
  );
}

/** New portraits people sent, to accept or not. */
function Photos() {
  const { t, pick, waited } = useI18n();
  const { api } = useSession();
  const now = useNow();
  const act = useAct();
  const requests = usePhotoRequests().data ?? [];
  const people = useAllPeople().data ?? [];
  if (!requests.length) return null;
  return (
    <section className="part" style={{ marginBlockEnd: "var(--gap)" }}>
      <div className="box-head">
        <BoxTitle icon={CameraIcon} tone="instructions">
          {t("webPhotosToApprove")}
        </BoxTitle>
        <span className="count">{requests.length}</span>
      </div>
      <div className="box">
        <ul className="photos">
          {requests.map((r) => {
            const person = people.find((p) => p.id === r.personId);
            return (
              <li key={r.personId} className="inner photo-ask">
                <Portrait
                  person={{ ...person, photoUrl: r.photo } as Person}
                  name={r.personName}
                />
                <div>
                  <b dir="auto">{r.personName}</b>
                  <small>
                    {[
                      person && pick(person.titleFr, person.titleAr),
                      waited(r.requestedAt, now),
                    ]
                      .filter(Boolean)
                      .join(" · ")}
                  </small>
                  <div className="acts">
                    <Button
                      icon={CheckIcon}
                      onClick={() =>
                        void act(() => api.approvePhoto(r), t("saved"))
                      }
                    >
                      {t("approve")}
                    </Button>
                    <Button
                      kind="ghost"
                      icon={XIcon}
                      onClick={() => void act(() => api.rejectPhoto(r))}
                    >
                      {t("reject")}
                    </Button>
                  </div>
                </div>
              </li>
            );
          })}
        </ul>
      </div>
    </section>
  );
}

function People() {
  const { t, pick } = useI18n();
  const live = useAllPeople();
  const categories = useStaffCategories().data ?? [];
  const directorates = useDirectorates().data ?? [];
  const [query, setQuery] = useState("");
  const [editing, setEditing] = useState<Person | "new" | null>(null);
  const nameOf = (
    list: { id: string; nameFr: string; nameAr: string }[],
    id?: string | null,
  ) => {
    const x = list.find((i) => i.id === id);
    return x ? pick(x.nameFr, x.nameAr) : "";
  };
  return (
    <>
      <div className="toolbar">
        <label className="search" style={{ flex: "1 1 260px", maxWidth: 460 }}>
          <span className="sr">{t("filterSearchPeople")}</span>
          <MagnifyingGlassIcon size={19} aria-hidden />
          <input
            className="input"
            type="search"
            maxLength={80}
            placeholder={t("filterSearchPeople")}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
        </label>
        <Button icon={UserPlusIcon} onClick={() => setEditing("new")}>
          {t("addPerson")}
        </Button>
      </div>
      <Loaded live={live}>
        {(all) => {
          const found = all.filter(
            (p) =>
              p.role !== "minister" &&
              matches(
                query.trim(),
                p.fullName,
                p.titleFr,
                p.titleAr,
                nameOf(directorates, p.directorateId),
              ),
          );
          return (
            <section className="part">
              <div className="box-head">
                <BoxTitle icon={UsersThreeIcon} tone="people">
                  {t("peopleTab")}
                </BoxTitle>
                <span className="count">{found.length}</span>
              </div>
              <div className="box">
                {found.length ? (
                  <div className="inner rows">
                    <More
                      key={query}
                      size={12}
                      items={found}
                      row={(p) => (
                        <button
                          key={p.id}
                          type="button"
                          className={`manage-row ${p.active === false ? "off" : ""}`}
                          onClick={() => setEditing(p)}
                        >
                          <span className="person-line">
                            <Portrait person={p} name={p.fullName} />
                            <span>
                              <b dir="auto">{p.fullName}</b>
                              <small>{pick(p.titleFr, p.titleAr)}</small>
                            </span>
                          </span>
                          <small className="cell">
                            {nameOf(categories, p.categoryId)}
                          </small>
                          <small className="cell">
                            {nameOf(directorates, p.directorateId)}
                          </small>
                          <small className="cell">
                            {t(
                              p.active === false
                                ? "statusHidden"
                                : "statusVisible",
                            )}
                          </small>
                          <PencilSimpleIcon
                            size={18}
                            className="muted"
                            aria-label={t("edit")}
                          />
                        </button>
                      )}
                    />
                  </div>
                ) : (
                  <Empty icon={UsersIcon}>{t("noResults")}</Empty>
                )}
              </div>
            </section>
          );
        }}
      </Loaded>
      {editing && (
        <PersonEditor
          existing={editing === "new" ? undefined : editing}
          onClose={() => setEditing(null)}
        />
      )}
    </>
  );
}

function PersonEditor({
  existing: p,
  onClose,
}: {
  existing?: Person;
  onClose: () => void;
}) {
  const { t, pick } = useI18n();
  const { api } = useSession();
  const categories = useStaffCategories().data ?? [];
  const directorates = useDirectorates().data ?? [];
  const everyone = useAllPeople().data ?? [];
  // The posts still free, and the one this person already holds.
  const posts = openPosts(
    directorates,
    everyone.filter((x) => x.id !== p?.id),
  );
  const sgOffice = useModules()("sgOffice");
  const { busy, submit } = useSubmit(onClose);
  const input = useRef<HTMLInputElement>(null);
  const [tried, setTried] = useState(false);
  const [bad, setBad] = useState(false);
  const [d, setDraft] = useState<PersonDraft>({
    fullName: p?.fullName ?? "",
    titleFr: p?.titleFr ?? "",
    titleAr: p?.titleAr ?? "",
    categoryId: p?.categoryId ?? "",
    directorateId: p?.directorateId ?? null,
    postId: p?.postId ?? null,
    photoUrl: p?.photoUrl ?? null,
    office: p?.office ?? "",
    extension: p?.extension ?? "",
    active: p?.active ?? true,
    attachedTo: p?.attachedTo ?? null,
  });
  const set = (change: Partial<PersonDraft>) =>
    setDraft((x) => ({ ...x, ...change }));
  const missing = (v: string, word: string) =>
    tried && !v.trim() ? t(word) : undefined;
  /** The official post brings its title, its category and its directorate. */
  const pickPost = (id: string) => {
    const o = posts.find((x) => x.post.id === id);
    set(
      o
        ? {
            postId: id,
            titleFr: o.post.titleFr,
            titleAr: o.post.titleAr,
            categoryId: o.post.categoryId,
            directorateId: o.directorate.id,
          }
        : { postId: null },
    );
  };
  const pickPhoto = async (file?: File) => {
    if (!file) return;
    const photoUrl = await portraitOf(file);
    setBad(!photoUrl);
    if (photoUrl) set({ photoUrl });
  };
  const save = () => {
    setTried(true);
    if (
      !d.fullName.trim() ||
      !d.titleFr.trim() ||
      !d.titleAr.trim() ||
      !d.categoryId
    )
      return;
    void submit(() => api.savePerson(d, p), t("saved"));
  };
  return (
    <Dialog
      title={t(p ? "editPerson" : "addPerson")}
      onClose={onClose}
      foot={
        <Button busy={busy} onClick={save}>
          {t("save")}
        </Button>
      }
    >
      <div className="form">
        <div className="photo-edit">
          <Portrait
            key={d.photoUrl}
            person={{ ...p, photoUrl: d.photoUrl } as Person}
            name={d.fullName}
            icon={d.fullName.trim() ? undefined : UserIcon}
          />
          <div className="chips">
            <Button
              kind="outline"
              icon={CameraIcon}
              onClick={() => input.current?.click()}
            >
              {t("choosePhoto")}
            </Button>
            {d.photoUrl && (
              <Button kind="ghost" onClick={() => set({ photoUrl: null })}>
                {t("removePhoto")}
              </Button>
            )}
          </div>
          <input
            ref={input}
            type="file"
            hidden
            accept="image/*"
            onChange={(e) => {
              void pickPhoto(e.target.files?.[0]);
              e.target.value = "";
            }}
          />
        </div>
        {bad && (
          <p className="err" role="alert">
            {t("photoError")}
          </p>
        )}
        <FieldGroup>
          <Field
            label={t("fullNameLabel")}
            maxLength={120}
            value={d.fullName}
            error={missing(d.fullName, "errFullName")}
            onChange={(fullName) => set({ fullName })}
          />
          {posts.length > 0 && (
            <Select
              label={t("postLabel")}
              value={d.postId ?? ""}
              onChange={pickPost}
              options={[
                { value: "", label: t("noneOption") },
                ...posts.map(({ post }) => ({
                  value: post.id,
                  label: pick(post.titleFr, post.titleAr),
                })),
              ]}
            />
          )}
          <Field
            label={t("titleFrLabel")}
            maxLength={160}
            value={d.titleFr}
            error={missing(d.titleFr, "errTitleFr")}
            onChange={(titleFr) => set({ titleFr })}
          />
          <Field
            label={t("titleArLabel")}
            maxLength={160}
            value={d.titleAr}
            error={missing(d.titleAr, "errTitleAr")}
            onChange={(titleAr) => set({ titleAr })}
          />
        </FieldGroup>
        <FieldGroup>
          <Select
            label={t("categoryLabel")}
            value={d.categoryId}
            error={missing(d.categoryId, "errCategory")}
            onChange={(categoryId) => set({ categoryId })}
            options={categories.map((c) => ({
              value: c.id,
              label: pick(c.nameFr, c.nameAr),
            }))}
          />
          <Select
            label={t("directorateLabel")}
            value={d.directorateId ?? ""}
            onChange={(v) => set({ directorateId: v || null })}
            options={[
              { value: "", label: t("noneOption") },
              ...directorates.map((c) => ({
                value: c.id,
                label: pick(c.nameFr, c.nameAr),
              })),
            ]}
          />
          <Field
            label={t("officeLabel")}
            maxLength={40}
            value={d.office ?? ""}
            onChange={(office) => set({ office })}
          />
          <Field
            label={t("extensionLabel")}
            type="tel"
            maxLength={20}
            value={d.extension ?? ""}
            onChange={(extension) => set({ extension })}
          />
        </FieldGroup>
        {sgOffice && p?.role === "adviser" && (
          <SwitchRow
            label={t("attachedSg")}
            hint={t("attachedSgHint")}
            on={d.attachedTo === "sg"}
            onChange={(on) => set({ attachedTo: on ? "sg" : null })}
          />
        )}
        {p && (
          <SwitchRow
            label={t("statusVisible")}
            hint={t("webPersonHide")}
            on={d.active !== false}
            onChange={(active) => set({ active })}
          />
        )}
      </div>
    </Dialog>
  );
}

function Categories() {
  const { t } = useI18n();
  const { api } = useSession();
  const act = useAct();
  const list = useStaffCategories().data ?? [];
  const people = useAllPeople().data ?? [];
  const [editing, setEditing] = useState<StaffCategory | null>(null);
  const swap = (a: StaffCategory, b: StaffCategory) =>
    void act(() =>
      api.saveStaffCategories([
        { ...a, order: b.order },
        { ...b, order: a.order },
      ]),
    );
  const next = Math.max(-1, ...list.map((c) => c.order)) + 1;
  return (
    <>
      <div className="toolbar">
        <Button
          icon={PlusIcon}
          onClick={() =>
            setEditing({ id: "", nameFr: "", nameAr: "", order: next })
          }
        >
          {t("addCategory")}
        </Button>
      </div>
      <section className="part">
        <div className="box-head">
          <BoxTitle icon={TagIcon} tone="waiting">
            {t("categoriesTab")}
          </BoxTitle>
          <span className="count">{list.length}</span>
        </div>
        <div className="box">
          <ul className="inner rows">
            {list.map((c, i) => {
              const used = people.filter((p) => p.categoryId === c.id).length;
              return (
                <li key={c.id} className="cat-row">
                  <div>
                    <b>{c.nameFr}</b>
                    <small lang="ar" dir="rtl">
                      {c.nameAr}
                    </small>
                    <small>{t("peopleCount", { count: used })}</small>
                  </div>
                  <button
                    type="button"
                    className="dots"
                    disabled={!i}
                    aria-label={`${t("moveUp")} · ${c.nameFr}`}
                    onClick={() => swap(c, list[i - 1])}
                  >
                    <ArrowUpIcon size={18} aria-hidden />
                  </button>
                  <button
                    type="button"
                    className="dots"
                    disabled={i === list.length - 1}
                    aria-label={`${t("moveDown")} · ${c.nameFr}`}
                    onClick={() => swap(c, list[i + 1])}
                  >
                    <ArrowDownIcon size={18} aria-hidden />
                  </button>
                  <button
                    type="button"
                    className="dots"
                    aria-label={`${t("edit")} · ${c.nameFr}`}
                    onClick={() => setEditing(c)}
                  >
                    <PencilSimpleIcon size={18} aria-hidden />
                  </button>
                  <button
                    type="button"
                    className="dots"
                    disabled={used > 0}
                    title={used ? t("categoryInUse") : undefined}
                    aria-label={`${t("deleteCategory")} · ${c.nameFr}`}
                    onClick={() =>
                      void act(
                        () => api.deleteStaffCategory(c.id),
                        t("saved"),
                        () => api.saveStaffCategories([c]),
                      )
                    }
                  >
                    <TrashIcon size={18} aria-hidden />
                  </button>
                </li>
              );
            })}
          </ul>
        </div>
      </section>
      {editing && (
        <CategoryEditor category={editing} onClose={() => setEditing(null)} />
      )}
    </>
  );
}

function CategoryEditor({
  category: c,
  onClose,
}: {
  category: StaffCategory;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api } = useSession();
  const { busy, submit } = useSubmit(onClose);
  const [nameFr, setFr] = useState(c.nameFr);
  const [nameAr, setAr] = useState(c.nameAr);
  const [tried, setTried] = useState(false);
  return (
    <Dialog
      narrow
      title={t(c.id ? "editCategory" : "addCategory")}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() => {
            setTried(true);
            if (nameFr.trim() && nameAr.trim())
              void submit(
                () => api.saveStaffCategories([{ ...c, nameFr, nameAr }]),
                t("saved"),
              );
          }}
        >
          {t("save")}
        </Button>
      }
    >
      <div className="form">
        <Field
          label={t("nameFrLabel")}
          maxLength={60}
          value={nameFr}
          onChange={setFr}
          error={tried && !nameFr.trim() ? t("errNameFr") : undefined}
        />
        <Field
          label={t("nameArLabel")}
          maxLength={60}
          value={nameAr}
          onChange={setAr}
          error={tried && !nameAr.trim() ? t("errNameAr") : undefined}
        />
      </div>
    </Dialog>
  );
}
