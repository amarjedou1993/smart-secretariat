import type { Icon } from './glyph';
import { CaretUpDownIcon, CheckIcon, MagnifyingGlassIcon } from './icons';
import { type ReactNode, useEffect, useId, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { useI18n } from '../i18n';
import { matches } from '../lib/search';
import { Dialog, Empty, onPhone, zoomOf } from './kit';

export interface Choice<T extends string> {
  value: T;
  label: string;
  /** A second, smaller line. */
  hint?: string;
  /** A portrait before the name. */
  lead?: ReactNode;
}

/** One of a list: a sheet on a phone, a menu under its field elsewhere. */
export function Select<T extends string>({
  label,
  value,
  options,
  onChange,
  error,
  hideLabel,
  icon: I,
}: {
  label: string;
  value: T;
  options: Choice<T>[];
  onChange: (v: T) => void;
  error?: string;
  hideLabel?: boolean;
  icon?: Icon;
}) {
  const id = useId();
  const [open, setOpen] = useState<'sheet' | 'menu' | null>(null);
  const button = useRef<HTMLButtonElement>(null);
  const now = options.find((o) => o.value === value);
  const close = () => {
    setOpen(null);
    button.current?.focus();
  };
  const list = (
    <Options
      label={label}
      value={value}
      options={options}
      typing={open === 'menu'}
      onPick={(v) => {
        close();
        if (v !== value) onChange(v);
      }}
    />
  );
  return (
    <div className="field">
      <div className={`fcell ${I ? 'iconed' : ''} ${hideLabel ? 'bare' : ''}`}>
        {I && <I size={20} className="lead" aria-hidden />}
        <label id={`${id}-l`} htmlFor={id} className={hideLabel ? 'sr' : now ? undefined : 'unset'}>
          {label}
        </label>
        <button
          ref={button}
          id={id}
          type="button"
          className="input"
          aria-labelledby={`${id}-l ${id}-v`}
          aria-haspopup={open === 'sheet' ? 'dialog' : 'listbox'}
          aria-expanded={!!open}
          aria-describedby={error ? `${id}-e` : undefined}
          data-invalid={error ? true : undefined}
          onClick={() => setOpen(open ? null : onPhone() ? 'sheet' : 'menu')}
          onKeyDown={(e) => {
            if (open || (e.key !== 'ArrowDown' && e.key !== 'ArrowUp')) return;
            e.preventDefault();
            setOpen(onPhone() ? 'sheet' : 'menu');
          }}
        >
          <span id={`${id}-v`} dir="auto">
            {now?.label ?? '\u00a0'}
          </span>
        </button>
        <CaretUpDownIcon size={18} className="end" aria-hidden />
      </div>
      {error && (
        <p className="err" id={`${id}-e`} role="alert">
          {error}
        </p>
      )}
      {open === 'sheet' &&
        createPortal(
          <Dialog title={label} onClose={close}>
            {list}
          </Dialog>,
          document.body,
        )}
      {open === 'menu' && (
        <Under anchor={button} onClose={close} onLeave={() => setOpen(null)}>
          {list}
        </Under>
      )}
    </div>
  );
}

/** A panel under its field, over everything, also over a window's edge. */
function Under({
  anchor,
  onClose,
  onLeave,
  children,
}: {
  anchor: React.RefObject<HTMLButtonElement | null>;
  /** Closed with the keyboard: the focus goes back to the field. */
  onClose: () => void;
  onLeave: () => void;
  children: ReactNode;
}) {
  const panel = useRef<HTMLDivElement>(null);
  const [host] = useState(() => anchor.current?.closest('dialog') ?? document.body);
  const leave = useRef(onLeave);
  useEffect(() => {
    leave.current = onLeave;
  });
  useLayoutEffect(() => {
    const p = panel.current!;
    p.showPopover?.();
    const zoom = zoomOf(p);
    const [screenW, screenH] = [innerWidth / zoom, innerHeight / zoom];
    const r = anchor.current!.closest('.fcell')!.getBoundingClientRect();
    const field = { left: r.left / zoom, right: r.right / zoom, top: r.top / zoom, bottom: r.bottom / zoom };
    const width = Math.min(Math.max(field.right - field.left, 240), screenW - 24);
    const start = document.documentElement.dir === 'rtl' ? field.right - width : field.left;
    const below = screenH - field.bottom - 20;
    const above = field.top - 20;
    const up = below < 260 && above > below;
    Object.assign(p.style, {
      width: `${width}px`,
      left: `${Math.max(12, Math.min(start, screenW - 12 - width))}px`,
      maxHeight: `${Math.min(380, Math.max(160, up ? above : below))}px`,
      ...(up ? { bottom: `${screenH - field.top + 8}px` } : { top: `${field.bottom + 8}px` }),
    });
    p.classList.toggle('up', up);
  }, [anchor]);
  useEffect(() => {
    const p = panel.current!;
    const start = p.querySelector<HTMLElement>('input, [aria-selected="true"]') ?? p.querySelector<HTMLElement>('button');
    start?.focus({ preventScroll: true });
    p.querySelector('[aria-selected="true"]')?.scrollIntoView?.({
      block: 'nearest',
    });
    const inside = (e: Event) => p.contains(e.target as Node) || anchor.current?.closest('.fcell')?.contains(e.target as Node);
    const out = (e: Event) => {
      if (!inside(e)) leave.current();
    };
    const gone = () => leave.current();
    // The end of the scroll that came just before the tap is no reason to close.
    const top = () => anchor.current?.getBoundingClientRect().top ?? 0;
    const at = top();
    const moved = (e: Event) => {
      if (Math.abs(top() - at) > 4) out(e);
    };
    document.addEventListener('pointerdown', out);
    document.addEventListener('scroll', moved, true);
    addEventListener('resize', gone);
    return () => {
      document.removeEventListener('pointerdown', out);
      document.removeEventListener('scroll', moved, true);
      removeEventListener('resize', gone);
    };
  }, [anchor]);
  return createPortal(
    <div
      ref={panel}
      popover="manual"
      className="under"
      onKeyDown={(e) => {
        if (e.key === 'Tab') onLeave();
        if (e.key !== 'Escape') return;
        e.preventDefault();
        e.stopPropagation();
        onClose();
      }}
    >
      {children}
    </div>,
    host,
  );
}

function Options<T extends string>({
  label,
  value,
  options,
  typing,
  onPick,
}: {
  label: string;
  value: T;
  options: Choice<T>[];
  typing: boolean;
  onPick: (v: T) => void;
}) {
  const { t } = useI18n();
  const [query, setQuery] = useState('');
  const box = useRef<HTMLDivElement>(null);
  const shown = options.filter((o) => matches(query.trim(), o.label, o.hint));
  const start = shown.some((o) => o.value === value) ? value : shown[0]?.value;
  const move = (e: React.KeyboardEvent) => {
    const step = { ArrowDown: 1, ArrowUp: -1 }[e.key];
    if (!step) return;
    e.preventDefault();
    const all = [...box.current!.querySelectorAll<HTMLElement>('[role="option"]')];
    const at = all.indexOf(document.activeElement as HTMLElement);
    all[at < 0 ? (step > 0 ? 0 : all.length - 1) : (at + step + all.length) % all.length]?.focus();
  };
  return (
    <div className="options" ref={box} onKeyDown={move}>
      {options.length > 7 && (
        <label className="search">
          <span className="sr">{t('searchButton')}</span>
          <MagnifyingGlassIcon size={18} aria-hidden />
          <input
            className="input"
            type="search"
            enterKeyHint="done"
            maxLength={80}
            placeholder={t('searchButton')}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && typing && query.trim() && shown[0]) onPick(shown[0].value);
            }}
          />
        </label>
      )}
      {shown.length ? (
        <div className="option-list" role="listbox" aria-label={label}>
          {shown.map((o) => (
            <button
              key={o.value}
              type="button"
              role="option"
              aria-selected={o.value === value}
              tabIndex={o.value === start ? 0 : -1}
              onClick={() => onPick(o.value)}
            >
              {o.lead}
              <span>
                <b dir="auto">{o.label}</b>
                {o.hint && <small>{o.hint}</small>}
              </span>
              {o.value === value && <CheckIcon size={18} aria-hidden />}
            </button>
          ))}
        </div>
      ) : (
        <Empty icon={MagnifyingGlassIcon}>{t('searchNoResult', { query: query.trim() })}</Empty>
      )}
    </div>
  );
}
