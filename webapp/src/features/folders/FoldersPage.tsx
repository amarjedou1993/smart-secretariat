import { facts } from '../../lib/facts';
import type { Icon } from '../../ui/glyph';
import {
  ArrowUUpLeftIcon,
  CaretRightIcon,
  CheckIcon,
  FileTextIcon,
  LightningIcon,
  PlusIcon,
  SealCheckIcon,
  SignatureIcon,
} from '../../ui/icons';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useFolders } from '../../app/data';
import { useSession, useUser } from '../../app/session';
import { useHead } from '../../app/words';
import { compareFolders, type FolderPriority, isFolderLate, type SignFolder } from '../../data/models';
import { isPrincipal } from '../../data/roles';
import { useI18n } from '../../i18n';
import { useMedia, useOpened } from '../../lib/media';
import { addDays } from '../../lib/time';
import { BoxTitle, Button, Dialog, Empty, Loaded, RoundButton, Segmented, type Tone, useAct } from '../../ui/kit';
import { SwipeRow, useKept } from '../../ui/Swipe';
import { PageHeader } from '../../ui/tools';
import { FolderDetail, FolderFacts, priorityKey, SheetThumb, useDecideFolder } from './folder';
import { FolderEditor } from './FolderEditor';

type Tab = 'sign' | 'back' | 'done';
const levels: [FolderPriority, Icon, Tone][] = [
  ['veryUrgent', LightningIcon, 'agenda'],
  ['urgent', LightningIcon, 'instructions'],
  ['normal', FileTextIcon, 'progress'],
];

export function FoldersPage() {
  const { t } = useI18n();
  const { office } = useSession();
  const live = useFolders();
  const user = useUser();
  const [adding, setAdding] = useState(false);
  const chief = isPrincipal(user.role);
  const phone = useMedia('(max-width: 599px)');
  return (
    <>
      <PageHeader
        back
        title={t('navFolders')}
        subtitle={t('foldersSubtitle')}
        extra={!chief && phone && <RoundButton solid icon={PlusIcon} label={t('folderNew')} onClick={() => setAdding(true)} />}
      />
      <Loaded live={live}>
        {(all) => <Folders key={office} all={all} onAdd={chief || phone ? undefined : () => setAdding(true)} />}
      </Loaded>
      {adding && <FolderEditor onClose={() => setAdding(false)} />}
    </>
  );
}

function Folders({ all, onAdd }: { all: SignFolder[]; onAdd?: () => void }) {
  const { t } = useI18n();
  const { office } = useSession();
  const now = useNow();
  const head = useHead();
  const chief = isPrincipal(useUser().role);
  const [opened, open] = useOpened();
  const narrow = useMedia('(max-width: 1099px)');
  const phone = useMedia('(max-width: 599px)');

  const waiting = all.filter((f) => f.status === 'waiting' && f.hostId === office).sort(compareFolders);
  const back = all.filter((f) => (f.status === 'signed' || f.status === 'returned') && f.hostId === office);
  const monthAgo = addDays(now, -30);
  const done = useKept()(all, clearFolder).filter(
    (f) =>
      (f.status === 'handedBack' && (f.handedBackAt ?? now) > monthAgo) ||
      // Approved by the SG and gone to the Minister.
      (f.hostId !== office && f.status !== 'handedBack'),
  );
  const lists: Record<Tab, SignFolder[]> = { sign: waiting, back, done };
  const home = (Object.keys(lists) as Tab[]).find((k) => lists[k].some((f) => f.id === opened));
  const [tab, setTab] = useState<Tab>(home ?? 'sign');
  const list = lists[tab];
  const current = list.find((f) => f.id === opened) ?? (narrow ? undefined : list[0]);

  const count = (k: string, n: number) => (n ? facts([t(k), n]) : t(k));
  return (
    <>
      <div className="toolbar">
        <div className="page-tabs">
          <Segmented
            wide
            label={t('navFolders')}
            value={tab}
            onChange={(v) => {
              setTab(v);
              open(null);
            }}
            options={[
              { value: 'sign', label: count('foldersToSign', waiting.length) },
              { value: 'back', label: count('foldersToHandBack', back.length) },
              { value: 'done', label: t('foldersDone') },
            ]}
          />
        </div>
        {onAdd && (
          <Button icon={PlusIcon} onClick={onAdd}>
            {t('folderNew')}
          </Button>
        )}
      </div>
      {!list.length ? (
        <div className="box">
          <Empty icon={SignatureIcon}>
            {tab === 'sign'
              ? chief
                ? t('foldersEmptyMinister')
                : t('foldersEmptyDesk', { head })
              : t(tab === 'back' ? 'foldersEmptyHandBack' : 'foldersEmptyDone')}
          </Empty>
        </div>
      ) : (
        <div className="split">
          <div className="card-list">
            {tab === 'sign' && !phone && <Summary waiting={waiting} />}
            {tab === 'done' && (
              <div className="box">
                <div className="rows">
                  {list.map((f) => (
                    <DoneRow key={f.id} folder={f} on={!narrow && f === current} onOpen={() => open(f.id)} />
                  ))}
                </div>
              </div>
            )}
            {tab !== 'done' &&
              levels.map(([level, icon, tone]) => {
                const group = list.filter((f) => f.priority === level);
                if (!group.length) return null;
                return (
                  <section key={level} className="free-group">
                    <div className="box-head">
                      <BoxTitle icon={icon} tone={tone}>
                        {t(priorityKey[level])}
                      </BoxTitle>
                      <span className="count">{group.length}</span>
                    </div>
                    {group.map((f) => (
                      <FolderCard key={f.id} folder={f} on={!narrow && f === current} onOpen={() => open(f.id)} />
                    ))}
                  </section>
                );
              })}
          </div>
          {!narrow && current && (
            <aside className="box beside">
              <FolderDetail key={current.id} folder={current} />
            </aside>
          )}
        </div>
      )}
      {narrow && current && (
        <Dialog title={t('homeKindFolder')} onClose={() => open(null)}>
          <FolderDetail folder={current} onDone={() => open(null)} />
        </Dialog>
      )}
    </>
  );
}

function Summary({ waiting }: { waiting: SignFolder[] }) {
  const { t, waited } = useI18n();
  const { office } = useSession();
  const now = useNow();
  const head = useHead();
  const chief = isPrincipal(useUser().role);
  const very = waiting.filter((f) => f.priority === 'veryUrgent').length;
  const late = waiting.filter((f) => isFolderLate(f, now)).length;
  const oldest = waiting.reduce((a, b) => (a.receivedAt < b.receivedAt ? a : b));
  const count = waiting.length;
  return (
    <div className={`box summary tone-${very || late ? 'urgent' : 'muted'}`}>
      <span className="big" aria-hidden>
        {count}
      </span>
      <div>
        <b>
          {chief
            ? t(office === 'sg' ? 'foldersWaitingVisa' : 'foldersWaitingCount', { count })
            : t('foldersWaitingDesk', { count, head })}
        </b>
        <small>
          {facts([
            very > 0 && t('foldersVeryUrgentCount', { count: very }),
            late > 0 && t('foldersLateCount', { count: late }),
            t('folderWaitingSince', { time: waited(oldest.receivedAt, now) }),
          ])}
        </small>
      </div>
    </div>
  );
}

const clearFolder = (f: SignFolder) => ({ kind: 'folder' as const, id: f.id, at: f.handedBackAt ?? f.receivedAt });

/** A letter that went back: one line, as in the phone app. */
function DoneRow({ folder: f, on, onOpen }: { folder: SignFolder; on: boolean; onOpen: () => void }) {
  const { t, pick, dayTime } = useI18n();
  const signed = !!f.decidedAt && !f.remark;
  const I = signed ? SealCheckIcon : ArrowUUpLeftIcon;
  return (
    <SwipeRow clear={clearFolder(f)}>
      <button
        type="button"
        className={`done-row tone-${signed ? 'ok' : 'urgent'}`}
        aria-current={on || undefined}
        onClick={onOpen}
      >
        <I size={20} aria-hidden />
        <span>
          <b className="clip" dir="auto">
            {f.subject}
          </b>
          <small className="clip muted">
            {facts([pick(f.fromNameFr, f.fromNameAr), dayTime(f.handedBackAt ?? f.receivedAt)])}
          </small>
        </span>
        <small className="muted">{t(signed ? 'folderEvSigned' : 'folderEvReturned')}</small>
      </button>
    </SwipeRow>
  );
}

function FolderCard({ folder: f, on, onOpen }: { folder: SignFolder; on: boolean; onOpen: () => void }) {
  const { t, pick } = useI18n();
  const { api, office } = useSession();
  const act = useAct();
  const now = useNow();
  const chief = isPrincipal(useUser().role);
  const decide = useDecideFolder();
  return (
    <article className={`item-card ${on ? 'on' : isFolderLate(f, now) ? 'late' : ''} folder`}>
      <div className="top">
        <SheetThumb folder={f} />
        <div>
          <h3 dir="auto">
            <button type="button" aria-current={on || undefined} onClick={onOpen}>
              {f.subject}
            </button>
          </h3>
          <p className="muted">{pick(f.fromNameFr, f.fromNameAr)}</p>
          <FolderFacts folder={f} />
        </div>
        <CaretRightIcon size={18} className="flip muted" aria-hidden style={{ marginBlockStart: 4 }} />
      </div>
      {f.hostId === office && (
        <div className="acts">
          {f.status === 'waiting' && (
            <Button icon={decide.icon} onClick={() => void decide.run(f)}>
              {decide.label}
            </Button>
          )}
          {!chief && (f.status === 'signed' || f.status === 'returned') && (
            <Button icon={CheckIcon} onClick={() => void act(() => api.handBackFolder(f), t('folderEvHandedBack'))}>
              {t('folderHandBack')}
            </Button>
          )}
        </div>
      )}
    </article>
  );
}
