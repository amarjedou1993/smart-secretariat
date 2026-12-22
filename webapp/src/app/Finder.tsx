import {
  CalendarBlankIcon,
  ClipboardTextIcon,
  HandWavingIcon,
  type Icon,
  MagnifyingGlassIcon,
  SignatureIcon,
  UserIcon,
  UsersThreeIcon,
} from '@phosphor-icons/react';
import { useId, useState } from 'react';
import { useNavigate } from 'react-router';
import { useI18n } from '../i18n';
import { matches } from '../lib/search';
import { Dialog } from '../ui/kit';
import { useAudiences, useFolders, useInstructions, useMeetings, usePeople, useTodayAppointments } from './data';
import { usePages } from './pages';
import { instructionName } from './words';

interface Hit {
  key: string;
  group: string;
  icon: Icon;
  title: string;
  detail?: string;
  to: string;
}

/** Ctrl K: goes to a page, a person, a folder, a request, today's visitor. */
export function Finder({ onClose }: { onClose: () => void }) {
  const i18n = useI18n();
  const { t, pick, hm } = i18n;
  const go = useNavigate();
  const id = useId();
  const [query, setQuery] = useState('');
  const [at, setAt] = useState(0);
  const pages = usePages();
  const has = (path: string) => pages.some((p) => p.path === path);
  const people = usePeople().data ?? [];
  const folders = useFolders().data ?? [];
  const audiences = useAudiences().data ?? [];
  const instructions = useInstructions().data ?? [];
  const meetings = useMeetings().data ?? [];
  const today = useTodayAppointments().data ?? [];

  const all: Hit[] = [
    ...pages.map((p) => ({ key: p.path, group: 'searchGroupPages', icon: p.icon, title: t(p.label), to: p.path })),
    ...(has('/directory')
      ? people
          .filter((p) => p.role !== 'minister')
          .map((p) => ({
            key: p.id,
            group: 'searchGroupPeople',
            icon: UserIcon,
            title: p.fullName,
            detail: pick(p.titleFr, p.titleAr),
            to: `/directory?id=${p.id}`,
          }))
      : []),
    ...(has('/agenda') ? today : [])
      .filter((a) => a.status !== 'cancelled')
      .map((a) => ({
        key: a.id,
        group: 'navAgenda',
        icon: CalendarBlankIcon,
        title: a.visitorName,
        detail: `${hm(a.start)}${a.organisation ? ` · ${a.organisation}` : ''}`,
        to: `/agenda?id=${a.id}`,
      })),
    ...folders.map((f) => ({
      key: f.id,
      group: 'searchGroupFolders',
      icon: SignatureIcon,
      title: f.subject,
      detail: pick(f.fromNameFr, f.fromNameAr),
      to: `/folders?id=${f.id}`,
    })),
    ...audiences.map((r) => ({
      key: r.id,
      group: 'searchGroupAudiences',
      icon: HandWavingIcon,
      title: r.subject,
      detail: r.fromName,
      to: `/audiences?id=${r.id}`,
    })),
    ...instructions.map((i) => ({
      key: i.id,
      group: 'navInstructions',
      icon: ClipboardTextIcon,
      title: instructionName(i, i18n),
      detail: i.toName,
      to: `/instructions?id=${i.id}`,
    })),
    ...meetings.map((m) => ({
      key: m.id,
      group: 'navMeetings',
      icon: UsersThreeIcon,
      title: m.title,
      detail: m.location ?? undefined,
      to: `/meetings?id=${m.id}`,
    })),
  ];
  const q = query.trim();
  const hits = q
    ? all.filter((h) => matches(q, h.title, h.detail)).slice(0, 12)
    : all.filter((h) => h.group === 'searchGroupPages');
  const active = Math.min(at, hits.length - 1);
  const open = (h?: Hit) => {
    if (!h) return;
    onClose();
    void go(h.to);
  };

  return (
    <Dialog bare title={t('searchButton')} onClose={onClose}>
      <div className="finder">
        <span className="search">
          <MagnifyingGlassIcon size={20} weight="bold" aria-hidden />
          <input
            className="input"
            autoFocus
            role="combobox"
            aria-expanded
            aria-controls={id}
            aria-activedescendant={hits[active] ? `${id}-${active}` : undefined}
            aria-label={t('searchButton')}
            placeholder={t('searchHint')}
            value={query}
            maxLength={80}
            onChange={(e) => {
              setQuery(e.target.value);
              setAt(0);
            }}
            onKeyDown={(e) => {
              const step = { ArrowDown: 1, ArrowUp: -1 }[e.key];
              if (step && hits.length) {
                e.preventDefault();
                const next = (active + step + hits.length) % hits.length;
                setAt(next);
                document.getElementById(`${id}-${next}`)?.scrollIntoView({ block: 'nearest' });
              } else if (e.key === 'Enter') {
                e.preventDefault();
                open(hits[active]);
              }
            }}
          />
        </span>
        <div id={id} role="listbox" aria-label={t('searchButton')}>
          {hits.map((h, i) => (
            <div key={h.key} role="presentation">
              {hits[i - 1]?.group !== h.group && (
                <div className="kicker" role="presentation">
                  {t(h.group)}
                </div>
              )}
              <div
                id={`${id}-${i}`}
                role="option"
                aria-selected={i === active}
                onPointerMove={() => setAt(i)}
                onClick={() => open(h)}
              >
                <h.icon size={20} weight="bold" aria-hidden />
                <span className="clip">
                  {h.title}
                  {h.detail && <small className="clip">{h.detail}</small>}
                </span>
              </div>
            </div>
          ))}
        </div>
        {!hits.length && (
          <p className="empty" role="status">
            {t('searchNoResult', { query: q })}
          </p>
        )}
      </div>
    </Dialog>
  );
}
