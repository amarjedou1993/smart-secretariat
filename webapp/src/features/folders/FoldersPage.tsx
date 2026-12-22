import { CaretRightIcon, CheckIcon, LightningIcon, PlusIcon, SignatureIcon } from '@phosphor-icons/react';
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
import { Button, Dialog, Empty, Loaded, Segmented, useAct } from '../../ui/kit';
import { Group } from '../../ui/Split';
import { PageHeader } from '../../ui/tools';
import {
  FolderDetail,
  FolderFacts,
  FolderPriorityPill,
  priorityKey,
  priorityTone,
  SheetThumb,
  useDecideFolder,
} from './folder';
import { FolderEditor } from './FolderEditor';

type Tab = 'sign' | 'back' | 'done';
const levels: FolderPriority[] = ['veryUrgent', 'urgent', 'normal'];

export function FoldersPage() {
  const { t } = useI18n();
  const { office } = useSession();
  const live = useFolders();
  const user = useUser();
  const [adding, setAdding] = useState(false);
  const chief = isPrincipal(user.role);
  return (
    <>
      <PageHeader back title={t('navFolders')} subtitle={t('foldersSubtitle')} />
      <Loaded live={live}>
        {(all) => (
          <Folders key={office} all={all} onAdd={chief ? undefined : () => setAdding(true)} />
        )}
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

  const waiting = all.filter((f) => f.status === 'waiting' && f.hostId === office).sort(compareFolders);
  const back = all.filter((f) => (f.status === 'signed' || f.status === 'returned') && f.hostId === office);
  const monthAgo = addDays(now, -30);
  const done = all.filter(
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

  const count = (k: string, n: number) => (n ? `${t(k)} · ${n}` : t(k));
  return (
    <>
      <div className="toolbar">
        <div className="grow" style={{ minWidth: 'min(100%, 380px)' }}>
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
            {tab === 'sign' && <Summary waiting={waiting} />}
            {levels.map((level) => {
              const group = list.filter((f) => f.priority === level);
              if (!group.length) return null;
              return (
                <Group
                  key={level}
                  icon={level === 'normal' ? SignatureIcon : LightningIcon}
                  tone={level === 'normal' ? 'folders' : priorityTone[level]}
                  label={t(priorityKey[level])}
                  count={group.length}
                >
                  {group.map((f) => (
                    <FolderCard key={f.id} folder={f} on={!narrow && f === current} onOpen={() => open(f.id)} />
                  ))}
                </Group>
              );
            })}
          </div>
          {!narrow && current && (
            <aside className="box pad">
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
          {[
            very > 0 && t('foldersVeryUrgentCount', { count: very }),
            late > 0 && t('foldersLateCount', { count: late }),
            t('folderWaitingSince', { time: waited(oldest.receivedAt, now) }),
          ]
            .filter(Boolean)
            .join(' · ')}
        </small>
      </div>
    </div>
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
    <article className={`item-card ${on ? 'on' : isFolderLate(f, now) ? 'late' : ''}`}>
      <div className="top">
        <SheetThumb folder={f} />
        <div>
          <FolderPriorityPill folder={f} />
          <h3 dir="auto" style={{ marginBlockStart: 8 }}>
            <button type="button" aria-current={on || undefined} onClick={onOpen}>
              {f.subject}
            </button>
          </h3>
          <p className="muted">{pick(f.fromNameFr, f.fromNameAr)}</p>
          <FolderFacts folder={f} />
        </div>
        <CaretRightIcon size={18} weight="bold" className="flip muted" aria-hidden style={{ marginBlockStart: 4 }} />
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
