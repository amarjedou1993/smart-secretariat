import { MagnifyingGlassIcon, MegaphoneSimpleIcon, PhoneIcon, UsersIcon, UsersThreeIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useCallEngine } from '../app/calls';
import { useDirectorates, usePeople, usePresence, useStaffCategories } from '../app/data';
import type { Person } from '../data/models';
import { useI18n } from '../i18n';
import { useOpened } from '../lib/media';
import { matches } from '../lib/search';
import { Button, Dialog, Empty, Loaded, Pill, Portrait, presenceKey, BoxTitle } from '../ui/kit';
import { PageHeader } from '../ui/tools';
import { useMayCall } from './calls';
import { SummonDialog, useMaySummon } from './summons';

export function DirectoryPage() {
  const { t } = useI18n();
  const live = usePeople();
  return (
    <>
      <PageHeader back title={t('directoryTitle')} subtitle={t('directorySubtitle')} />
      <Loaded live={live}>
        {(all) => <People all={all.filter((p) => p.role !== 'minister' && p.active !== false)} />}
      </Loaded>
    </>
  );
}

function People({ all }: { all: Person[] }) {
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
  const [calling, setCalling] = useState<Person | null>(null);
  const sector = (p: Person) => {
    const d = directorates.find((x) => x.id === p.directorateId);
    return d ? pick(d.nameFr, d.nameAr) : '';
  };
  const found = all.filter(
    (p) =>
      (!only || p.categoryId === only) &&
      matches(query.trim(), p.fullName, p.titleFr, p.titleAr, p.extension, sector(p)),
  );
  const groups = categories
    .map((c) => ({ c, people: found.filter((p) => p.categoryId === c.id) }))
    .filter((g) => g.people.length);
  return (
    <>
      <div className="toolbar">
        <label className="search" style={{ flex: '1 1 300px', maxWidth: 460 }}>
          <span className="sr">{t('filterSearchPeople')}</span>
          <MagnifyingGlassIcon size={19} weight="bold" aria-hidden />
          <input
            className="input"
            type="search"
            placeholder={t('filterSearchPeople')}
            maxLength={80}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
        </label>
        <div className="chips" role="group" aria-label={t('categoryLabel')}>
          <button type="button" className="chip" aria-pressed={!only} onClick={() => setOnly(null)}>
            {t('allCategories')}
          </button>
          {categories
            .filter((c) => all.some((p) => p.categoryId === c.id))
            .map((c) => (
              <button
                key={c.id}
                type="button"
                className="chip"
                aria-pressed={only === c.id}
                onClick={() => setOnly(only === c.id ? null : c.id)}
              >
                {pick(c.nameFr, c.nameAr)}
              </button>
            ))}
        </div>
      </div>
      <p className="sr" role="status">
        {t('peopleCount', { count: found.length })}
      </p>
      {groups.length ? (
        groups.map(({ c, people }) => (
          <section key={c.id} className="box">
            <div className="box-head">
              <BoxTitle icon={UsersThreeIcon} tone="people">{pick(c.nameFr, c.nameAr)}</BoxTitle>
              <span className="count">{people.length}</span>
            </div>
            <div className="people">
              {people.map((p) => (
                <button key={p.id} type="button" className="inner person" onClick={() => open(p.id)}>
                  <Portrait person={p} name={p.fullName} presence={presence[p.id]} />
                  <b dir="auto">{p.fullName}</b>
                  <small>{pick(p.titleFr, p.titleAr)}</small>
                </button>
              ))}
            </div>
          </section>
        ))
      ) : (
        <div className="box">
          <Empty icon={UsersIcon}>{t('noResults')}</Empty>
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
