import type { Icon } from "../ui/glyph";
import {
  AirplaneTiltIcon,
  BriefcaseIcon,
  CaretRightIcon,
  ChatsCircleIcon,
  MagnifyingGlassIcon,
  MegaphoneSimpleIcon,
  PhoneIcon,
  SealCheckIcon,
  ShieldCheckIcon,
  UserCircleDashedIcon,
  UserCirclePlusIcon,
  UserFocusIcon,
  UsersFourIcon,
  UsersThreeIcon,
} from "../ui/icons";
import { useState } from "react";
import { useNavigate } from "react-router";
import { useCallEngine } from "../app/calls";
import {
  useDirectorates,
  useOrgans,
  usePeople,
  usePresence,
  useStaffCategories,
} from "../app/data";
import {
  type OpenPost,
  openPosts,
  type Organ,
  type Person,
  type Presence,
} from "../data/models";
import { useI18n } from "../i18n";
import { useOpened } from "../lib/media";
import { matches } from "../lib/search";
import {
  BoxTitle,
  Dialog,
  Empty,
  Loaded,
  Portrait,
  presenceKey,
  type Tone,
  FactBox,
} from "../ui/kit";
import { More } from "../ui/Split";
import { PageHeader } from "../ui/tools";
import { useMayCall } from "./calls";
import { OrganCard } from "./OrgansPage";
import { SummonDialog, useMaySummon } from "./summons";

const seatsOf = (posts: OpenPost[]) => posts.reduce((n, o) => n + o.seats, 0);

/** The chip of the bodies under supervision, beside the staff's categories. */
const organsId = "organs";

export function DirectoryPage() {
  const { t } = useI18n();
  const live = usePeople();
  return (
    <>
      <PageHeader
        title={t("directoryTitle")}
        subtitle={t("directorySubtitle")}
      />
      <Loaded live={live}>
        {(all) => (
          <People
            everyone={all}
            all={all.filter((p) => p.role !== "minister" && p.active !== false)}
          />
        )}
      </Loaded>
    </>
  );
}

function People({ everyone, all }: { everyone: Person[]; all: Person[] }) {
  const { t, pick } = useI18n();
  const presence = usePresence();
  const categories = useStaffCategories().data ?? [];
  const directorates = useDirectorates().data ?? [];
  const [query, setQuery] = useState("");
  const [only, setOnly] = useState<string | null>(null);
  const [opened, open] = useOpened();
  const current = all.find((p) => p.id === opened);
  const may = useMaySummon();
  const mayCall = useMayCall();
  const { engine } = useCallEngine();
  const go = useNavigate();
  const organs = useOrgans().data ?? [];
  const [calling, setCalling] = useState<Person | null>(null);
  const sector = (p: Person) => {
    const d = directorates.find((x) => x.id === p.directorateId);
    return d ? pick(d.nameFr, d.nameAr) : "";
  };
  const services = (p: Person) =>
    directorates.find((x) => x.id === p.directorateId)?.services ?? [];
  const matching = all.filter((p) =>
    matches(
      query.trim(),
      p.fullName,
      p.titleFr,
      p.titleAr,
      p.extension,
      sector(p),
    ),
  );
  const found = matching.filter((p) => !only || p.categoryId === only);
  const posts = openPosts(directorates, everyone).filter((o) =>
    matches(
      query.trim(),
      o.post.titleFr,
      o.post.titleAr,
      pick(o.directorate.nameFr, o.directorate.nameAr),
    ),
  );
  const groups = categories
    .filter((c) => !only || c.id === only)
    .map((c) => ({
      c,
      people: found.filter((p) => p.categoryId === c.id),
      open: posts.filter((o) => o.post.categoryId === c.id),
    }))
    .filter((g) => g.people.length || g.open.length);
  const wanted = (list: Organ[]) =>
    list.filter((o) =>
      matches(query.trim(), o.nameFr, o.nameAr, o.shortName, o.headName),
    );
  const bodies = wanted(organs);
  const showBodies =
    bodies.length > 0 && (only === organsId || (!!query.trim() && !only));
  const chip = (id: string | null, label: string, count: number) => (
    <button
      key={id ?? "all"}
      type="button"
      className="chip"
      aria-pressed={only === id}
      onClick={() => setOnly(only === id ? null : id)}
    >
      {label}
      <span className="chip-count">{count}</span>
    </button>
  );
  return (
    <>
      <label className="search page-search">
        <span className="sr">{t("filterSearchPeople")}</span>
        <MagnifyingGlassIcon size={20} aria-hidden />
        <input
          className="input"
          type="search"
          placeholder={t("searchHint")}
          maxLength={80}
          value={query}
          onChange={(e) => setQuery(e.target.value)}
        />
      </label>
      <div
        className="chips line-chips"
        role="group"
        aria-label={t("categoryLabel")}
      >
        {chip(null, t("allCategories"), matching.length + seatsOf(posts))}
        {organs.length > 0 && chip(organsId, t("organsTitle"), bodies.length)}
        {categories
          .filter(
            (c) =>
              all.some((p) => p.categoryId === c.id) ||
              posts.some((o) => o.post.categoryId === c.id),
          )
          .map((c) =>
            chip(
              c.id,
              pick(c.nameFr, c.nameAr),
              matching.filter((p) => p.categoryId === c.id).length +
                seatsOf(posts.filter((o) => o.post.categoryId === c.id)),
            ),
          )}
      </div>
      <p className="sr" role="status">
        {t("peopleCount", { count: found.length })}
      </p>
      {groups.map(({ c, people, open: free }) => (
        <section key={c.id} className="people-group">
          {people.length > 0 ? (
            <div className="part">
              <div className="box-head">
                <BoxTitle {...rankLook(c.id)}>
                  {pick(c.nameFr, c.nameAr)}
                </BoxTitle>
                <span className="count">{people.length + seatsOf(free)}</span>
              </div>
              <div className="box contacts">
                <ul>
                  {people.map((p) => (
                    <li key={p.id} className="contact-row">
                      <button type="button" onClick={() => open(p.id)}>
                        <Portrait person={p} name={p.fullName} />
                        <span>
                          <b dir="auto">{p.fullName}</b>
                          <small>{pick(p.titleFr, p.titleAr)}</small>
                          <PresenceLine presence={presence[p.id]} />
                        </span>
                      </button>
                      {mayCall(p) ? (
                        <button
                          type="button"
                          className="call-round"
                          aria-label={`${t("callAction")} ${p.fullName}`}
                          title={t("callAction")}
                          onClick={() => void engine.start(p.id, p.fullName)}
                        >
                          <span>
                            <PhoneIcon size={18} weight="fill" aria-hidden />
                          </span>
                        </button>
                      ) : (
                        <CaretRightIcon
                          size={16}
                          className="flip chevron"
                          aria-hidden
                        />
                      )}
                    </li>
                  ))}
                </ul>
              </div>
            </div>
          ) : (
            <h2 className="group-title">
              {pick(c.nameFr, c.nameAr)}{" "}
              <span className="count">{seatsOf(free)}</span>
            </h2>
          )}
          {free.length > 0 && (
            <div className="part">
              <div className="box-head">
                <BoxTitle icon={UserCirclePlusIcon} tone="muted">
                  {t("postsToConfirm", { count: seatsOf(free) })}
                </BoxTitle>
              </div>
              <div className="box open-posts">
                <More
                  items={free}
                  size={4}
                  row={(o) => <OpenPostRow key={o.post.id} open={o} />}
                />
              </div>
            </div>
          )}
        </section>
      ))}
      {showBodies && (
        <section className="people-group">
          <h2 className="group-title">
            {t("organsTitle")} <span className="count">{bodies.length}</span>
          </h2>
          <div className="quick">
            {bodies.map((o) => (
              <OrganCard
                key={o.id}
                organ={o}
                onOpen={() => void go(`/organs?id=${o.id}`)}
              />
            ))}
          </div>
        </section>
      )}
      {!groups.length && !showBodies && (
        <div className="box">
          <Empty icon={UserFocusIcon}>{t("noResults")}</Empty>
        </div>
      )}
      {current && (
        <Dialog
          narrow
          title={t("directoryTitle")}
          untitled
          onClose={() => open(null)}
        >
          <div className="profile">
            <Portrait person={current} name={current.fullName} />
            <h3 dir="auto">{current.fullName}</h3>
            <p>{pick(current.titleFr, current.titleAr)}</p>
            {presence[current.id] && (
              <span
                className={`pill soft tone-${presenceTone[presence[current.id]]}`}
              >
                <i className="pill-dot" aria-hidden />
                {t(presenceKey(presence[current.id]))}
              </span>
            )}
          </div>
          {(may(current) || mayCall(current)) && (
            <div className="round-acts">
              {mayCall(current) && (
                <button
                  type="button"
                  className="tone-ok"
                  onClick={() => {
                    open(null);
                    void engine.start(current.id, current.fullName);
                  }}
                >
                  <PhoneIcon size={24} weight="fill" aria-hidden />
                  {t("callAction")}
                </button>
              )}
              {may(current) && (
                <button
                  type="button"
                  className="tone-instructions"
                  onClick={() => setCalling(current)}
                >
                  <MegaphoneSimpleIcon size={24} weight="fill" aria-hidden />
                  {t("summon")}
                </button>
              )}
            </div>
          )}
          <FactBox
            facts={[
              [t("directorateLabel"), sector(current)],
              [t("officeLabel"), current.office],
              [t("extensionLabel"), current.extension],
            ]}
          />
          {services(current).length > 0 && (
            <FactBox
              title={t("servicesTitle")}
              count={services(current).length}
            >
              <ul>
                {services(current).map((x) => (
                  <li key={x.nameFr}>{pick(x.nameFr, x.nameAr)}</li>
                ))}
              </ul>
            </FactBox>
          )}
        </Dialog>
      )}
      {calling && (
        <SummonDialog person={calling} onClose={() => setCalling(null)} />
      )}
    </>
  );
}

/** A post of the official structure, until the ministry names who holds it. */
function OpenPostRow({
  open: { post, directorate, seats },
}: {
  open: OpenPost;
}) {
  const { pick } = useI18n();
  return (
    <div className="open-post">
      <UserCircleDashedIcon size={32} aria-hidden />
      <div>
        <b>{pick(post.titleFr, post.titleAr)}</b>
        <small>{pick(directorate.nameFr, directorate.nameAr)}</small>
      </div>
      {seats > 1 && (
        <span className="muted" dir="ltr">
          × {seats}
        </span>
      )}
    </div>
  );
}

/** A rank's colour and icon, from the subjects the app already uses. */
const rankLook = (id: string): { icon: Icon; tone: Tone } =>
  (
    ({
      sg: { icon: SealCheckIcon, tone: "folders" },
      director: { icon: UsersThreeIcon, tone: "people" },
      deputy: { icon: UsersFourIcon, tone: "progress" },
      adviser: { icon: ChatsCircleIcon, tone: "instructions" },
      mission: { icon: AirplaneTiltIcon, tone: "agenda" },
      inspection: { icon: ShieldCheckIcon, tone: "waiting" },
    }) as Record<string, { icon: Icon; tone: Tone }>
  )[id] ?? { icon: BriefcaseIcon, tone: "people" };

const presenceTone: Record<Presence, Tone> = {
  office: "ok",
  meeting: "accent",
  away: "urgent",
};

/** « Au bureau » under a name: a dot and a word, no pill. */
function PresenceLine({ presence }: { presence?: Presence }) {
  const { t } = useI18n();
  if (!presence) return null;
  return (
    <span className={`presence-line tone-${presenceTone[presence]}`}>
      <i aria-hidden />
      {t(presenceKey(presence))}
    </span>
  );
}
