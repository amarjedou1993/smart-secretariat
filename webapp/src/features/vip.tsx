import { useId, useRef, useState } from 'react';
import type { Delegate } from '../data/models';
import { useI18n } from '../i18n';
import { portraitOf } from '../lib/image';
import { CameraPlusIcon, UserPlusIcon, UsersThreeIcon, XIcon } from '../ui/icons';
import { Button, FactBox, Field, FieldGroup } from '../ui/kit';
import { photoUrl } from '../ui/photos';

export interface DelegateRow {
  id: number;
  name: string;
  title: string;
}

/** Those with a name; an empty line is nobody. */
export const delegatesOf = (rows: DelegateRow[]): Delegate[] =>
  rows.filter((r) => r.name.trim()).map((r) => ({ name: r.name.trim(), title: r.title.trim() || null }));

/** At the desk, for a VIP or a diplomat: their photo, and who comes with them. */
export function VipFields({
  photo,
  onPhoto,
  rows,
  onRows,
}: {
  photo: string | null;
  onPhoto: (photo: string | null) => void;
  rows: DelegateRow[];
  onRows: (rows: DelegateRow[]) => void;
}) {
  const { t } = useI18n();
  const input = useRef<HTMLInputElement>(null);
  const next = useRef(0);
  const [bad, setBad] = useState(false);
  const id = useId();
  const take = () => input.current?.click();
  const read = async (file?: File) => {
    if (!file) return;
    const taken = await portraitOf(file);
    setBad(!taken);
    if (taken) onPhoto(taken);
  };
  const change = (row: DelegateRow, part: Partial<DelegateRow>) =>
    onRows(rows.map((r) => (r.id === row.id ? { ...r, ...part } : r)));
  return (
    <div className="vip">
      <div className="vip-photo">
        <button type="button" aria-label={t(photo ? 'visitorPhoto' : 'visitorPhotoTake')} onClick={take}>
          {photo ? <img src={photo} alt="" /> : <CameraPlusIcon size={28} aria-hidden />}
        </button>
        <div>
          <b>{t('visitorPhoto')}</b>
          <span>
            <button type="button" className="link" onClick={take}>
              {t(photo ? 'visitorPhotoRetake' : 'visitorPhotoTake')}
            </button>
            {photo && (
              <button type="button" className="link muted" onClick={() => onPhoto(null)}>
                {t('removePhoto')}
              </button>
            )}
          </span>
          {bad && (
            <p className="err" role="alert">
              {t('photoError')}
            </p>
          )}
        </div>
        {/* A tablet at the desk opens its camera; a computer, its files. */}
        <input
          ref={input}
          type="file"
          hidden
          accept="image/*"
          capture="environment"
          onChange={(e) => {
            void read(e.target.files?.[0]);
            e.target.value = '';
          }}
        />
      </div>
      <div className="field" role="group" aria-labelledby={id}>
        <span id={id} className="label">
          {t('delegation')}
        </span>
        <p className="field-hint">{t('delegationHint')}</p>
        {rows.map((r, i) => (
          <div key={r.id} className="companion">
            <FieldGroup>
              <Field
                label={t('delegateName')}
                maxLength={120}
                autoComplete="off"
                autoFocus
                value={r.name}
                onChange={(name) => change(r, { name })}
              />
              <Field
                label={t('delegateTitle')}
                maxLength={120}
                autoComplete="off"
                value={r.title}
                onChange={(title) => change(r, { title })}
              />
            </FieldGroup>
            <button
              type="button"
              className="dots"
              aria-label={t('delegateRemove', { name: r.name.trim() || String(i + 1) })}
              onClick={() => onRows(rows.filter((x) => x.id !== r.id))}
            >
              <XIcon size={18} aria-hidden />
            </button>
          </div>
        ))}
        <span>
          <Button
            kind="outline"
            icon={UserPlusIcon}
            // The server keeps at most fifty.
            disabled={rows.length >= 50}
            onClick={() => onRows([...rows, { id: next.current++, name: '', title: '' }])}
          >
            {t('delegationAdd')}
          </Button>
        </span>
      </div>
    </div>
  );
}

/** How many come with the visitor, in the queue. */
export function DelegationPill({ members }: { members?: Delegate[] | null }) {
  const { t } = useI18n();
  if (!members?.length) return null;
  const words = t('delegationCount', { count: members.length });
  return (
    <span className="with-n" title={words}>
      <UsersThreeIcon size={16} aria-hidden />
      <span aria-hidden>+{members.length}</span>
      <span className="sr">{words}</span>
    </span>
  );
}

/** The same people in the visitor's window: a white box, one line each. */
export function DelegationBox({ members }: { members?: Delegate[] | null }) {
  const { t } = useI18n();
  if (!members?.length) return null;
  return (
    <FactBox title={t('delegation')} count={members.length}>
      <ul>
        {members.map((m, i) => (
          <li key={i} className="delegate-row">
            <bdi>{m.name}</bdi>
            {m.title && <small dir="auto">{m.title}</small>}
          </li>
        ))}
      </ul>
    </FactBox>
  );
}

/** Who comes with the visitor, and what each one does (full-screen alert). */
export function DelegationList({ members }: { members?: Delegate[] | null }) {
  const { t } = useI18n();
  if (!members?.length) return null;
  return (
    <section className="delegation">
      <h4>
        <UsersThreeIcon size={18} aria-hidden />
        {t('delegationCount', { count: members.length })}
      </h4>
      <ul>
        {members.map((m, i) => (
          <li key={i}>
            <bdi>{m.name}</bdi>
            {m.title && (
              <>
                {' · '}
                <bdi>{m.title}</bdi>
              </>
            )}
          </li>
        ))}
      </ul>
    </section>
  );
}

/** The visitor's portrait, when one was taken. */
export function VisitorPhoto({ photo, badge }: { photo?: string | null; badge?: number }) {
  const [broken, setBroken] = useState(false);
  const url = photoUrl(photo);
  if (!url || broken) return badge === undefined ? null : <>{badge}</>;
  return (
    <span className="visitor-photo">
      <img src={url} alt="" onError={() => setBroken(true)} />
      {badge !== undefined && <i>{badge}</i>}
    </span>
  );
}
