import type { Icon } from '../ui/glyph';
import {
  CalendarBlankIcon,
  ClipboardTextIcon,
  HandWavingIcon,
  MagnifyingGlassIcon,
  SignatureIcon,
  UserIcon,
  UsersFourIcon,
  XIcon,
} from '../ui/icons';
import { useId, useState } from 'react';
import { useNavigate } from 'react-router';
import { useI18n } from '../i18n';
import { matches } from '../lib/search';
import { Dialog, Empty, Square, type Tone } from '../ui/kit';
import { useAudiences, useFolders, useInstructions, useMeetings, usePeople, useTodayAppointments } from './data';
import { toneOf, usePages } from './pages';
import { instructionName } from './words';

interface Hit {
  key: string;
  group: string;
  icon: Icon;
  tone: Tone;
  title: string;
  detail?: string;
  to: string;
}

/** Ctrl K: goes to a page, a person, a folder, a request, today's visitor. */
export function Finder({ text = '', onClose }: { text?: string; onClose: () => void }) {
  const i18n = useI18n();
  const { t, pick, hm } = i18n;
  const go = useNavigate();
  const id = useId();
  const [query, setQuery] = useState(text);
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
    ...pages.map((p) => ({ key: p.path, group: 'searchGroupPages', icon: p.icon, tone: p.tone, title: t(p.label), to: p.path })),
    ...(has('/directory')
      ? people
          .filter((p) => p.role !== 'minister')
          .map((p) => ({
            key: p.id,
            group: 'searchGroupPeople',
            icon: UserIcon,
            tone: toneOf['/directory'],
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
        tone: toneOf['/agenda'],
        title: a.visitorName,
        detail: `${hm(a.start)}${a.organisation ? ` · ${a.organisation}` : ''}`,
        to: `/agenda?id=${a.id}`,
      })),
    ...folders.map((f) => ({
      key: f.id,
      group: 'searchGroupFolders',
      icon: SignatureIcon,
      tone: toneOf['/folders'],
      title: f.subject,
      detail: pick(f.fromNameFr, f.fromNameAr),
      to: `/folders?id=${f.id}`,
    })),
    ...audiences.map((r) => ({
      key: r.id,
      group: 'searchGroupAudiences',
      icon: HandWavingIcon,
      tone: toneOf['/audiences'],
      title: r.subject,
      detail: r.fromName,
      to: `/audiences?id=${r.id}`,
    })),
    ...instructions.map((i) => ({
      key: i.id,
      group: 'navInstructions',
      icon: ClipboardTextIcon,
      tone: toneOf['/instructions'],
      title: instructionName(i, i18n),
      detail: i.toName,
      to: `/instructions?id=${i.id}`,
    })),
    ...meetings.map((m) => ({
      key: m.id,
      group: 'navMeetings',
      icon: UsersFourIcon,
      tone: toneOf['/meetings'],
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
        <div className="finder-top">
          <span className="search">
            <MagnifyingGlassIcon size={20} aria-hidden />
            <input
              className="input"
              data-first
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
          <button type="button" className="round" aria-label={t('close')} onClick={onClose}>
            <XIcon size={18} aria-hidden />
          </button>
        </div>
        <div id={id} role="listbox" aria-label={t('searchButton')}>
          {[...new Set(hits.map((h) => h.group))].map((g) => (
            <div key={g} role="group" aria-label={t(g)}>
              <h3 role="presentation">{t(g)}</h3>
              <div className="finder-box" role="presentation">
                {hits.map(
                  (h, i) =>
                    h.group === g && (
                      <div
                        key={h.key}
                        id={`${id}-${i}`}
                        role="option"
                        aria-selected={i === active}
                        onPointerMove={() => setAt(i)}
                        onClick={() => open(h)}
                      >
                        <Square icon={h.icon} tone={h.tone} />
                        <span className="clip" dir="auto">
                          {h.title}
                          {h.detail && <small className="clip">{h.detail}</small>}
                        </span>
                      </div>
                    ),
                )}
              </div>
            </div>
          ))}
        </div>
        {!hits.length && (
          <div role="status">
            <Empty icon={MagnifyingGlassIcon}>{t('searchNoResult', { query: q })}</Empty>
          </div>
        )}
      </div>
    </Dialog>
  );
}
