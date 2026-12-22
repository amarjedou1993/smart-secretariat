import {
  BriefcaseIcon,
  MagnifyingGlassIcon,
  MegaphoneSimpleIcon,
  PhoneIcon,
  SignOutIcon,
  UserCircleDashedIcon,
  UserCirclePlusIcon,
  UserFocusIcon,
  UsersThreeIcon,
} from '@phosphor-icons/react';
import { useState } from 'react';
import { useNavigate } from 'react-router';
import { useCallEngine } from '../app/calls';
import { useDirectorates, useOrgans, usePeople, usePresence, useStaffCategories } from '../app/data';
import { type OpenPost, openPosts, type Organ, type Person, type Presence } from '../data/models';
import { useI18n } from '../i18n';
import { useOpened } from '../lib/media';
import { matches } from '../lib/search';
import { BoxTitle, Button, Dialog, Empty, Loaded, Pill, Portrait, presenceKey } from '../ui/kit';
import { More } from '../ui/Split';
import { PageHeader } from '../ui/tools';
import { useMayCall } from './calls';
import { OrganCard } from './OrgansPage';
import { SummonDialog, useMaySummon } from './summons';

const seatsOf = (posts: OpenPost[]) => posts.reduce((n, o) => n + o.seats, 0);

/** The chip of the bodies under supervision, beside the staff's categories. */
const organsId = 'organs';

export function DirectoryPage() {
  const { t } = useI18n();
  const live = usePeople();
  return (
    <>
      <PageHeader title={t('directoryTitle')} subtitle={t('directorySubtitle')} />
      <Loaded live={live}>
        {(all) => <People everyone={all} all={all.filter((p) => p.role !== 'minister' && p.active !== false)} />}
      </Loaded>
    </>
  );
}

function People({ everyone, all }: { everyone: Person[]; all: Person[] }) {
  const { t, pick } = useI18n();
  const presence = usePresence();
  const categories = useStaffCategories().data ?? [];
  const directorates = useDirectorates().data ?? [];
  const [query, setQuery] = useState('');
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
    return d ? pick(d.nameFr, d.nameAr) : '';
  };
  const matching = all.filter((p) => matches(query.trim(), p.fullName, p.titleFr, p.titleAr, p.extension, sector(p)));
  const found = matching.filter((p) => !only || p.categoryId === only);
  const posts = openPosts(directorates, everyone).filter((o) =>
    matches(query.trim(), o.post.titleFr, o.post.titleAr, pick(o.directorate.nameFr, o.directorate.nameAr)),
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
    list.filter((o) => matches(query.trim(), o.nameFr, o.nameAr, o.shortName, o.headName));
  const bodies = wanted(organs);
  const showBodies = bodies.length > 0 && (only === organsId || (!!query.trim() && !only));
  const chip = (id: string | null, label: string, count: number) => (
    <button
      key={id ?? 'all'}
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
        <span className="sr">{t('filterSearchPeople')}</span>
        <MagnifyingGlassIcon size={20} weight="bold" aria-hidden />
        <input
          className="input"
          type="search"
          placeholder={t('searchHint')}
          maxLength={80}
          value={query}
          onChange={(e) => setQuery(e.target.value)}
        />
      </label>
      <div className="chips line-chips" role="group" aria-label={t('categoryLabel')}>
        {chip(null, t('allCategories'), matching.length + seatsOf(posts))}
        {organs.length > 0 && chip(organsId, t('organsTitle'), bodies.length)}
        {categories
          .filter((c) => all.some((p) => p.categoryId === c.id) || posts.some((o) => o.post.categoryId === c.id))
          .map((c) => chip(
              c.id,
              pick(c.nameFr, c.nameAr),
              matching.filter((p) => p.categoryId === c.id).length + seatsOf(posts.filter((o) => o.post.categoryId === c.id)),
            ))}
      </div>
      <p className="sr" role="status">
        {t('peopleCount', { count: found.length })}
      </p>
      {groups.map(({ c, people, open: free }) => (
        <section key={c.id} className="people-group">
          <h2 className="group-title">
            {pick(c.nameFr, c.nameAr)} <span className="count">{people.length + seatsOf(free)}</span>
          </h2>
          {people.length > 0 && (
            <ul className="people">
              {people.map((p) => (
                <li key={p.id}>
                  <button type="button" className="person" onClick={() => open(p.id)}>
                    <Photo person={p} presence={presence[p.id]} />
                    <b className="clip" dir="auto">{p.fullName}</b>
                    <span className="clip">{pick(p.titleFr, p.titleAr)}</span>
                    <small className="clip">{sector(p) || '\u00a0'}</small>
                  </button>
                </li>
              ))}
            </ul>
          )}
          {free.length > 0 && (
            <div className="box open-posts">
              <div className="box-head">
                <BoxTitle icon={UserCirclePlusIcon} tone="muted">
                  {t('postsToConfirm', { count: seatsOf(free) })}
                </BoxTitle>
              </div>
              <More items={free} size={4} row={(o) => <OpenPostRow key={o.post.id} open={o} />} />
            </div>
          )}
        </section>
      ))}
      {showBodies && (
        <section className="people-group">
          <h2 className="group-title">
            {t('organsTitle')} <span className="count">{bodies.length}</span>
          </h2>
          <div className="quick">
            {bodies.map((o) => (
              <OrganCard key={o.id} organ={o} onOpen={() => void go(`/organs?id=${o.id}`)} />
            ))}
          </div>
        </section>
      )}
      {!groups.length && !showBodies && (
        <div className="box">
          <Empty icon={UserFocusIcon}>{t('noResults')}</Empty>
        </div>
      )}
      {current && (
        <Dialog
          narrow
          title={t('directoryTitle')}
          onClose={() => open(null)}
          foot={
            (may(current) || mayCall(current)) && (
              <>
                {mayCall(current) && (
                  <Button
                    kind="ghost"
                    icon={PhoneIcon}
                    onClick={() => {
                      open(null);
                      void engine.start(current.id, current.fullName);
                    }}
                  >
                    {t('callAction')}
                  </Button>
                )}
                {may(current) && (
                  <Button icon={MegaphoneSimpleIcon} onClick={() => setCalling(current)}>
                    {t('summon')}
                  </Button>
                )}
              </>
            )
          }
        >
          <div className="profile">
            <Portrait person={current} name={current.fullName} presence={presence[current.id]} />
            <h3>{current.fullName}</h3>
            <p className="muted">{pick(current.titleFr, current.titleAr)}</p>
            <p style={{ marginBlockStart: 8 }}>
              <Pill>{t(presenceKey(presence[current.id]))}</Pill>
            </p>
            <div className="contact">
              <div className="inner">
                <small>{t('officeLabel')}</small>
                <b>{current.office || '–'}</b>
              </div>
              <div className="inner">
                <small>{t('extensionLabel')}</small>
                <b>{current.extension || '–'}</b>
              </div>
              {sector(current) && (
                <div className="inner" style={{ gridColumn: '1 / -1' }}>
                  <small>{t('directorateLabel')}</small>
                  <b>{sector(current)}</b>
                </div>
              )}
            </div>
          </div>
        </Dialog>
      )}
      {calling && <SummonDialog person={calling} onClose={() => setCalling(null)} />}
    </>
  );
}

/** A post of the official structure, until the ministry names who holds it. */
function OpenPostRow({ open: { post, directorate, seats } }: { open: OpenPost }) {
  const { pick } = useI18n();
  return (
    <div className="open-post">
      <UserCircleDashedIcon size={32} weight="bold" aria-hidden />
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

/** The portrait fills the card; the extension and the presence lie on it. */
function Photo({ person: p, presence }: { person: Person; presence?: Presence }) {
  const { t } = useI18n();
  const PresenceIcon = presence && { office: BriefcaseIcon, meeting: UsersThreeIcon, away: SignOutIcon }[presence];
  return (
    <span className="photo">
      <Portrait person={p} name={p.fullName} />
      {p.extension && (
        <span className="on-photo ext">
          <PhoneIcon size={14} weight="fill" aria-hidden />
          <span className="sr">{t('extensionLabel')}</span> {p.extension}
        </span>
      )}
      {presence && PresenceIcon && (
        <span className={`on-photo presence ${presence}`}>
          <PresenceIcon size={14} weight="fill" aria-hidden />
          {t(presenceKey(presence))}
        </span>
      )}
    </span>
  );
}
