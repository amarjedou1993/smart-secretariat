import type { Icon } from '@phosphor-icons/react';
import type { ReactNode } from 'react';
import { useState } from 'react';
import { useI18n } from '../i18n';
import { useMedia, useOpened } from '../lib/media';
import { BoxTitle, Button, Dialog, type Tone } from './kit';

export interface Section<T> {
  label: string;
  icon: Icon;
  tone: Tone;
  items: T[];
  /** Shown in place of the cards; without it an empty section is left out. */
  empty?: ReactNode;
}

const pageSize = 10;

/**
 * Cards in named sections, and the chosen one in full: beside them on a wide
 * page, in a window on a narrow one. The choice lives in the address.
 */
export function Split<T extends { id: string }>({
  sections,
  title,
  card,
  detail,
}: {
  sections: Section<T>[];
  /** Of the window, on a narrow page. */
  title: string;
  card: (item: T, on: boolean, open: () => void) => ReactNode;
  detail: (item: T, close: () => void) => ReactNode;
}) {
  const [opened, open] = useOpened();
  const narrow = useMedia('(max-width: 1099px)');
  const all = sections.flatMap((s) => s.items);
  const current = all.find((i) => i.id === opened) ?? (narrow ? undefined : all[0]);
  const close = () => open(null);
  return (
    <div className={current ? 'split' : ''}>
      <div className="card-list">
        {sections
          .filter((s) => s.items.length || s.empty)
          .map((s) => (
            <Part key={s.label} section={s} card={(i) => card(i, !narrow && i === current, () => open(i.id))} />
          ))}
      </div>
      {!narrow && current && (
        <aside className="box pad beside" key={current.id}>
          {detail(current, close)}
        </aside>
      )}
      {narrow && current && (
        <Dialog title={title} onClose={close}>
          {detail(current, close)}
        </Dialog>
      )}
    </div>
  );
}

function Part<T extends { id: string }>({ section: s, card }: { section: Section<T>; card: (i: T) => ReactNode }) {
  return (
    <Group icon={s.icon} tone={s.tone} label={s.label} count={s.items.length}>
      {s.items.length ? <More items={s.items} row={card} size={pageSize} /> : s.empty}
    </Group>
  );
}

/** A named box of cards, one under the other. */
export function Group({ icon, tone, label, count, children }: { icon: Icon; tone: Tone; label: string; count: number; children: ReactNode }) {
  return (
    <section className="box group-box">
      <div className="box-head">
        <BoxTitle icon={icon} tone={tone}>
          {label}
        </BoxTitle>
        {count > 0 && <span className="count">{count}</span>}
      </div>
      {children}
    </section>
  );
}

/** The first ones, and a button for the rest. */
export function More<T>({ items, row, size }: { items: T[]; row: (i: T) => ReactNode; size: number }) {
  const { t } = useI18n();
  const [shown, setShown] = useState(size);
  const left = items.length - shown;
  return (
    <>
      {items.slice(0, shown).map(row)}
      {left > 0 && (
        <Button kind="ghost" onClick={() => setShown(shown + size)}>
          {t('showMore', { count: Math.min(size, left) })}
        </Button>
      )}
    </>
  );
}
