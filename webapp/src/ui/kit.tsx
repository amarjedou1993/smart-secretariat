import type { Icon } from "./glyph";
import {
  CheckIcon,
  CrownIcon,
  FlagIcon,
  StarFourIcon,
  UserIcon,
  UsersIcon,
  WarningIcon,
  XIcon,
} from "./icons";
import {
  type ButtonHTMLAttributes,
  createContext,
  type ReactNode,
  useCallback,
  useContext,
  useEffect,
  useId,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import type { Live } from "../app/live";
import type { Person, Presence, VisitorCategory } from "../data/models";
import { useI18n } from "../i18n";
import { initialsOf } from "../lib/names";
import { photoUrl } from "./photos";
import { refusalOf } from "./refusals";

/** What it means, or, for the last six, the subject of a page and its boxes. */
export type Tone =
  | "accent"
  | "urgent"
  | "info"
  | "ok"
  | "violet"
  | "muted"
  | "agenda"
  | "waiting"
  | "folders"
  | "instructions"
  | "progress"
  | "people";

// ---- Buttons -----------------------------------------------------------------

type ButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  kind?: "primary" | "outline" | "ghost" | "soft" | "danger";
  icon?: Icon;
  flip?: boolean;
  wide?: boolean;
  tall?: boolean;
  /** Under way: a second click does nothing, focus stays. */
  busy?: boolean;
};
export function Button({
  kind = "primary",
  icon: I,
  flip,
  wide,
  tall,
  busy,
  className = "",
  children,
  onClick,
  type = "button",
  ...rest
}: ButtonProps) {
  return (
    <button
      type={type}
      className={`btn ${kind} ${wide ? "wide" : ""} ${tall ? "tall" : ""} ${className}`}
      aria-disabled={busy || undefined}
      aria-busy={busy || undefined}
      onClick={(e) => (busy ? e.preventDefault() : onClick?.(e))}
      {...rest}
    >
      {I && <I size={18} className={flip ? "flip" : undefined} aria-hidden />}
      {children}
    </button>
  );
}

export function RoundButton({
  icon: I,
  label,
  flip,
  badge,
  solid,
  children,
  ...rest
}: ButtonHTMLAttributes<HTMLButtonElement> & {
  icon: Icon;
  /** The page's main action, in ink. */
  solid?: boolean;
  label: string;
  flip?: boolean;
  badge?: number;
}) {
  return (
    <button
      type="button"
      className={`round ${solid ? "solid" : ""}`}
      aria-label={label}
      title={label}
      {...rest}
    >
      <I size={20} className={flip ? "flip" : undefined} aria-hidden />
      {!!badge && (
        <span className="dot-badge" aria-hidden>
          {badge}
        </span>
      )}
      {children}
    </button>
  );
}

// ---- Small parts -------------------------------------------------------------

export const categoryIcon = (c?: VisitorCategory): Icon =>
  c?.alert === "special"
    ? CrownIcon
    : c?.alert === "priority"
      ? FlagIcon
      : c?.id === "citizen"
        ? UserIcon
        : UsersIcon;
export const categoryTone = (c?: VisitorCategory): Tone =>
  c?.alert === "special"
    ? "violet"
    : c?.alert === "priority"
      ? "accent"
      : "muted";

export function CategoryPill({
  category,
  detail,
}: {
  category?: VisitorCategory;
  /** Who they are, typed for « Autre »: it says more than the category. */
  detail?: string | null;
}) {
  const { pick } = useI18n();
  if (!category) return null;
  const I = categoryIcon(category);
  return (
    <span className={`pill soft tone-${categoryTone(category)}`}>
      <I size={15} aria-hidden />
      {detail || pick(category.nameFr, category.nameAr)}
    </span>
  );
}

export function Pill({
  tone,
  icon: I,
  dot,
  filled,
  children,
}: {
  tone?: Tone;
  icon?: Icon;
  dot?: boolean;
  filled?: boolean;
  children: ReactNode;
}) {
  return (
    <span className={`pill ${tone ? `soft tone-${tone}` : "grey"}`}>
      {dot && <i className="pill-dot" aria-hidden />}
      {I && <I size={14} weight={filled ? "fill" : undefined} aria-hidden />}
      {children}
    </span>
  );
}

export function Fact({
  icon: I,
  tone,
  dark,
  filled,
  children,
}: {
  icon: Icon;
  tone?: Tone;
  dark?: boolean;
  filled?: boolean;
  children: ReactNode;
}) {
  return (
    <span className={tone ? `strong tone-${tone}` : dark ? "dark" : undefined}>
      <I size={15} weight={filled ? "fill" : undefined} aria-hidden />
      {children}
    </span>
  );
}

/** An icon on its soft colour; [filled]: white on the full colour. */
export function Tile({
  icon: I,
  tone = "muted",
  big,
  filled,
}: {
  icon: Icon;
  tone?: Tone;
  big?: boolean;
  filled?: boolean;
}) {
  return (
    <span
      className={`tile tone-${tone} ${big ? "big" : ""} ${filled ? "filled" : ""}`}
      aria-hidden
    >
      <I size={big ? 26 : 20} weight={filled ? "fill" : undefined} />
    </span>
  );
}

/** The small square of a subject, under its white icon. */
export const Square = ({ icon: I, tone }: { icon: Icon; tone: Tone }) => (
  <span className={`square tone-${tone}`} aria-hidden>
    <I weight="fill" />
  </span>
);

/** The title of a box, in its subject's colour. */
export function BoxTitle({
  icon,
  tone,
  children,
}: {
  icon: Icon;
  tone: Tone;
  children: ReactNode;
}) {
  return (
    <h2 className={`box-title tone-${tone}`}>
      <Square icon={icon} tone={tone} />
      <span>{children}</span>
    </h2>
  );
}

const presenceWords: Record<Presence, string> = {
  office: "presenceOffice",
  meeting: "presenceMeeting",
  away: "presenceAway",
};
export const presenceKey = (p?: Presence) =>
  p ? presenceWords[p] : "presenceUnknown";

/** A white box of a window, under its title when it has one: facts (a small grey name
 *  over each value) and lists, a hairline between the lines. */
export function FactBox({
  title,
  count,
  facts = [],
  children,
}: {
  title?: string;
  count?: number;
  facts?: [label: string, value: ReactNode][];
  children?: ReactNode;
}) {
  const known = facts.filter(([, value]) => value);
  if (!known.length && !children) return null;
  return (
    <section className="facts-part">
      {title && (
        <h4>
          {title}{" "}
          {count !== undefined && <span className="count">{count}</span>}
        </h4>
      )}
      <div className="facts-box">
        {known.length > 0 && (
          <dl>
            {known.map(([label, value]) => (
              <div key={label}>
                <dt>{label}</dt>
                <dd dir="auto">{value}</dd>
              </div>
            ))}
          </dl>
        )}
        {children}
      </div>
    </section>
  );
}

export function Portrait({
  person,
  name,
  presence,
  icon: I,
}: {
  person?: Person;
  name: string;
  presence?: Presence;
  /** In place of the initials: a line that is nobody's own. */
  icon?: Icon;
}) {
  const { t } = useI18n();
  const [broken, setBroken] = useState(false);
  const url = photoUrl(person?.photoUrl);
  return (
    <span className="portrait">
      {url && !broken ? (
        <img src={url} alt="" loading="lazy" onError={() => setBroken(true)} />
      ) : I ? (
        <span className="avatar plain" aria-hidden>
          <I size="42%" />
        </span>
      ) : (
        <span className="avatar" aria-hidden>
          {initialsOf(name)}
        </span>
      )}
      {presence && (
        <i
          className={presence}
          role="img"
          aria-label={t(presenceKey(presence))}
        />
      )}
    </span>
  );
}

/** Two cards fanned out behind the page's own icon, then what is missing. */
export function Empty({
  icon: I,
  hint,
  children,
}: {
  icon: Icon;
  hint?: ReactNode;
  children: ReactNode;
}) {
  return (
    <div className="empty">
      <div className="spot" aria-hidden>
        <i className="card a" />
        <i className="card b" />
        <span>
          <I size={30} />
        </span>
        <CheckIcon className="done" size={28} />
        <StarFourIcon className="s1" size={11} weight="fill" />
        <StarFourIcon className="s2" size={9} weight="fill" />
      </div>
      <p>{children}</p>
      {hint && <p className="hint">{hint}</p>}
    </div>
  );
}

/** Waits for a live list, then shows it; says so if the server refused it. */
export function Loaded<T>({
  live,
  children,
}: {
  live: Live<T>;
  children: (data: T) => ReactNode;
}) {
  const { t } = useI18n();
  if (live.data === undefined && live.error) {
    return <Empty icon={WarningIcon}>{t("loadError")}</Empty>;
  }
  if (live.data === undefined) {
    return (
      <div role="status" className="card-list">
        <span className="sr">{t("webLoading")}</span>
        <div className="skeleton" />
        <div className="skeleton" />
      </div>
    );
  }
  return (
    <>
      {!!live.error && (
        <p className="note warn-page tone-urgent" role="alert">
          <WarningIcon size={18} aria-hidden />
          {t("networkError")}
        </p>
      )}
      {children(live.data)}
    </>
  );
}

// ---- Choices -----------------------------------------------------------------

/** Arrow keys move inside a group of radios or tabs, as in a native one. */
function arrows(e: React.KeyboardEvent<HTMLElement>, role: string) {
  const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[
    e.key
  ];
  if (!step) return;
  e.preventDefault();
  const items = [
    ...e.currentTarget.querySelectorAll<HTMLElement>(`[role=${role}]`),
  ];
  const at = items.indexOf(document.activeElement as HTMLElement);
  const horizontal = e.key === "ArrowRight" || e.key === "ArrowLeft";
  const dir =
    horizontal && document.documentElement.dir === "rtl" ? -step : step;
  const next = items[(at + dir + items.length) % items.length];
  next.focus();
  next.click();
}

export interface Option<T> {
  value: T;
  label: ReactNode;
  icon?: Icon;
  lang?: string;
}
export function Segmented<T extends string>({
  label,
  value,
  options,
  onChange,
  wide,
}: {
  label: string;
  value: T;
  options: Option<T>[];
  onChange: (v: T) => void;
  wide?: boolean;
}) {
  return (
    <div
      className={`seg ${wide ? "wide" : ""}`}
      role="radiogroup"
      aria-label={label}
      onKeyDown={(e) => arrows(e, "radio")}
    >
      {options.map(({ value: v, label: l, icon: I, lang }) => (
        <button
          key={v}
          type="button"
          role="radio"
          aria-checked={v === value}
          tabIndex={v === value ? 0 : -1}
          lang={lang}
          onClick={() => onChange(v)}
        >
          {I && <I size={16} aria-hidden />}
          {/* « e-mail » stays whole when a label takes two lines. */}
          {typeof l === "string" ? (
            <span>{l.replace(/(\w)-(\w)/g, "$1\u2011$2")}</span>
          ) : (
            l
          )}
        </button>
      ))}
    </div>
  );
}

export function Chips<T extends string | number>({
  label,
  value,
  options,
  onChange,
  error,
  hideLabel,
}: {
  label: string;
  value: T | null;
  options: Option<T>[];
  onChange: (v: T) => void;
  error?: string;
  hideLabel?: boolean;
}) {
  const id = useId();
  const none = !options.some((o) => o.value === value);
  return (
    <div className="field">
      <span id={id} className={hideLabel ? "sr" : "label"}>
        {label}
      </span>
      <div
        className="chips"
        role="radiogroup"
        aria-labelledby={id}
        aria-describedby={error ? `${id}-e` : undefined}
        onKeyDown={(e) => arrows(e, "radio")}
      >
        {options.map(({ value: v, label: l, icon: I }, i) => (
          <button
            key={v}
            type="button"
            role="radio"
            className={`chip ${error ? "err-edge" : ""}`}
            aria-checked={v === value}
            tabIndex={v === value || (none && i === 0) ? 0 : -1}
            onClick={() => onChange(v)}
          >
            {I && <I size={15} aria-hidden />}
            {l}
          </button>
        ))}
      </div>
      {error && (
        <p className="err" id={`${id}-e`} role="alert">
          {error}
        </p>
      )}
    </div>
  );
}

export function SwitchRow({
  icon,
  tone = "muted",
  label,
  hint,
  on,
  onChange,
}: {
  icon?: Icon;
  tone?: Tone;
  label: string;
  hint?: string;
  on: boolean;
  onChange: (on: boolean) => void;
}) {
  return (
    <button
      type="button"
      className="switch-row"
      role="switch"
      aria-checked={on}
      onClick={() => onChange(!on)}
    >
      {icon && <Tile icon={icon} tone={tone} />}
      <span>
        <b>{label}</b>
        {hint && <small>{hint}</small>}
      </span>
      <span className="switch" />
    </button>
  );
}

type FieldProps = {
  label: string;
  value: string;
  onChange: (v: string) => void;
  error?: string;
  multiline?: boolean;
  icon?: Icon;
  /** The label over the field (the sign-in page). */
  above?: boolean;
} & Omit<React.InputHTMLAttributes<HTMLInputElement>, "onChange" | "value">;
/** One of Apple's cells: the label sits inside, small above what is written. */
export function Field({
  label,
  value,
  onChange,
  error,
  multiline,
  icon: I,
  placeholder,
  above,
  ...rest
}: FieldProps) {
  const id = useId();
  const shared = {
    id,
    className: "input",
    value,
    dir: "auto" as const,
    // Never empty: the style tells by it whether something is written.
    placeholder: placeholder ?? " ",
    "aria-invalid": error ? true : undefined,
    "aria-describedby": error ? `${id}-e` : undefined,
  };
  return (
    <div className="field">
      {above && <label htmlFor={id}>{label}</label>}
      <div className={`${above ? "with-icon" : "fcell"} ${I ? "iconed" : ""}`}>
        {I && <I size={20} className="lead" aria-hidden />}
        {multiline ? (
          <textarea
            {...shared}
            rows={3}
            maxLength={rest.maxLength}
            onChange={(e) => onChange(e.target.value)}
          />
        ) : (
          <input
            {...shared}
            {...rest}
            onChange={(e) => onChange(e.target.value)}
          />
        )}
        {!above && <label htmlFor={id}>{label}</label>}
      </div>
      {error && (
        <p className="err" id={`${id}-e`} role="alert">
          {error}
        </p>
      )}
    </div>
  );
}

/** Fields that belong together, in one white box with a hairline between them. */
export const FieldGroup = ({ children }: { children: ReactNode }) => (
  <div className="field-group">{children}</div>
);

// ---- Menu --------------------------------------------------------------------

export interface MenuItem {
  label: string;
  hint?: string;
  icon?: Icon;
  dot?: Tone;
  checked?: boolean;
  danger?: boolean;
  keepOpen?: boolean;
  /** Under a line, away from the choices above. */
  apart?: boolean;
  onPick: () => void;
}

/** A panel opens towards the start of the line, wherever its button is: it is moved to stay whole. */
function keepOnScreen(root: HTMLElement) {
  const panel = root.querySelector<HTMLElement>(":scope > .pop-panel");
  // On a phone, some are placed on the screen itself.
  if (!panel || panel.offsetParent !== root) return;
  const edge = 12;
  const at = root.getBoundingClientRect();
  const start = at.left + panel.offsetLeft;
  const last = document.documentElement.clientWidth - edge - panel.offsetWidth;
  const moved = Math.max(edge, Math.min(start, last)) - start;
  if (moved) panel.style.translate = `${moved}px`;
  // Above its button when there is no room below.
  const bar = document.querySelector<HTMLElement>(".tabs");
  const below = innerHeight - edge - (bar?.offsetHeight ?? 0) - at.bottom - 8;
  const above = at.top - 8 - edge;
  const up = panel.offsetHeight > below && above > below;
  panel.classList.toggle("up", up);
  // A phone held sideways: what does not fit scrolls inside.
  const room = Math.max(up ? above : below, 140);
  if (panel.offsetHeight > room) panel.style.maxHeight = `${room}px`;
}

/** A panel under its button: closes on Escape, on a click outside, on leaving. */
export function Popover({
  button,
  panel,
  role,
}: {
  button: (p: {
    onClick: () => void;
    "aria-expanded": boolean;
    "aria-haspopup": "menu" | "dialog";
  }) => ReactNode;
  panel: (close: () => void) => ReactNode;
  role: "menu" | "dialog";
}) {
  const [open, setOpen] = useState(false);
  const root = useRef<HTMLDivElement>(null);
  const close = useCallback(() => setOpen(false), []);
  useEffect(() => {
    if (!open) return;
    const out = (e: PointerEvent) => {
      if (!root.current?.contains(e.target as Node)) setOpen(false);
    };
    document.addEventListener("pointerdown", out);
    root.current?.querySelector<HTMLElement>("[data-first]")?.focus();
    return () => document.removeEventListener("pointerdown", out);
  }, [open]);
  useLayoutEffect(() => {
    if (open && root.current) keepOnScreen(root.current);
  }, [open]);
  return (
    <div
      className="pop"
      ref={root}
      onKeyDown={(e) => {
        if (e.key === "Escape" && open) {
          e.preventDefault();
          e.stopPropagation();
          setOpen(false);
          root.current?.querySelector("button")?.focus();
        }
      }}
      onBlur={(e) => {
        if (e.relatedTarget && !root.current?.contains(e.relatedTarget))
          setOpen(false);
      }}
    >
      {button({
        onClick: () => setOpen(!open),
        "aria-expanded": open,
        "aria-haspopup": role,
      })}
      {open && panel(close)}
    </div>
  );
}

export function Menu({
  label,
  items,
  button,
}: {
  label: string;
  items: MenuItem[];
  button: Parameters<typeof Popover>[0]["button"];
}) {
  // The tick stands first, in a column of its own.
  const ticks = items.some((i) => i.checked !== undefined);
  const move = (e: React.KeyboardEvent<HTMLElement>) => {
    const step = { ArrowDown: 1, ArrowUp: -1 }[e.key];
    if (!step) return;
    e.preventDefault();
    const all = [...e.currentTarget.querySelectorAll<HTMLElement>("button")];
    const at = all.indexOf(document.activeElement as HTMLElement);
    all[(at + step + all.length) % all.length].focus();
  };
  return (
    <Popover
      role="menu"
      button={button}
      panel={(close) => (
        <div
          className="pop-panel"
          role="menu"
          aria-label={label}
          onKeyDown={move}
        >
          {items.map(
            (
              {
                label: l,
                hint,
                icon: I,
                dot,
                checked,
                danger,
                keepOpen,
                apart,
                onPick,
              },
              i,
            ) => (
              <button
                key={l}
                data-apart={apart || undefined}
                type="button"
                className={`item ${danger ? "danger" : ""}`}
                role={checked === undefined ? "menuitem" : "menuitemcheckbox"}
                aria-checked={checked}
                data-first={i === 0 || undefined}
                onClick={() => {
                  if (!keepOpen) close();
                  onPick();
                }}
              >
                {ticks && (
                  <CheckIcon
                    size={16}
                    className="tick-at"
                    aria-hidden
                    style={{ visibility: checked ? undefined : "hidden" }}
                  />
                )}
                {I && <I size={20} aria-hidden />}
                {dot && (
                  <i
                    className={`tone-${dot}`}
                    style={{
                      width: 9,
                      height: 9,
                      borderRadius: 9,
                      background: "var(--tone)",
                    }}
                  />
                )}
                <span>
                  {l}
                  {hint && <small>{hint}</small>}
                </span>
              </button>
            ),
          )}
        </div>
      )}
    />
  );
}

// ---- Window ------------------------------------------------------------------

/** Where the last tap landed: on a wide screen a window grows out of it. */
let tap = { x: 0, y: 0, at: -1e9 };
if (typeof document !== "undefined")
  document.addEventListener(
    "pointerdown",
    (e) => (tap = { x: e.clientX, y: e.clientY, at: e.timeStamp }),
    true,
  );

/** Under this width a window is a sheet that rises from the bottom edge. */
export const onPhone = () => matchMedia("(max-width: 599px)").matches;

/** The window as it was, leaving the screen: React has already let it go. */
function leave(
  d: HTMLDialogElement,
  copy: HTMLDialogElement,
  scrolled: number,
) {
  if (
    d.isConnected ||
    !copy.animate ||
    matchMedia("(prefers-reduced-motion: reduce)").matches
  )
    return;
  const shade = document.createElement("div");
  shade.className = "leaving-shade";
  copy.classList.add("leaving");
  for (const e of [shade, copy]) {
    e.inert = true;
    e.ariaHidden = "true";
    document.body.append(e);
  }
  const body = copy.querySelector(".dlg-body");
  if (body) body.scrollTop = scrolled;
  setTimeout(() => {
    shade.remove();
    copy.remove();
  }, 300);
}

/** A sheet follows the finger down by its top, and closes when let go low or fast. */
function usePull(
  ref: React.RefObject<HTMLDialogElement | null>,
  onClose: () => void,
) {
  const from = useRef<{ y: number; at: number } | null>(null);
  const move = (dy: number) => {
    ref.current!.style.translate = dy > 0 ? `0 ${dy}px` : "";
  };
  return {
    onPointerDown: (e: React.PointerEvent<HTMLElement>) => {
      if (!onPhone() || (e.target as HTMLElement).closest("button")) return;
      from.current = { y: e.clientY, at: e.timeStamp };
      e.currentTarget.setPointerCapture?.(e.pointerId);
      ref.current!.style.transition = "none";
    },
    onPointerMove: (e: React.PointerEvent) =>
      from.current && move(e.clientY - from.current.y),
    onPointerUp: (e: React.PointerEvent) => {
      if (!from.current) return;
      const dy = e.clientY - from.current.y;
      const speed = dy / Math.max(1, e.timeStamp - from.current.at);
      from.current = null;
      ref.current!.style.transition = "";
      if (dy > 140 || (dy > 30 && speed > 0.7)) onClose();
      else move(0);
    },
    onPointerCancel: () => {
      from.current = null;
      ref.current!.style.transition = "";
      move(0);
    },
  };
}

export function Dialog({
  title,
  onClose,
  children,
  foot,
  narrow,
  small,
  wide,
  bare,
  untitled,
}: {
  title: string;
  onClose: () => void;
  children: ReactNode;
  foot?: ReactNode;
  narrow?: boolean;
  small?: boolean;
  /** A document to read. */
  wide?: boolean;
  /** No title bar: the content brings its own first field. */
  bare?: boolean;
  /** The content opens with its own title: this one is only said. */
  untitled?: boolean;
}) {
  const { t } = useI18n();
  const ref = useRef<HTMLDialogElement>(null);
  const id = useId();
  const pull = usePull(ref, onClose);
  useLayoutEffect(() => {
    // showModal keeps the focus inside, and gives it back when closed.
    const d = ref.current!;
    d.showModal();
    if (performance.now() - tap.at < 600) {
      const r = d.getBoundingClientRect();
      d.style.transformOrigin = `${tap.x - r.left}px ${tap.y - r.top}px`;
      d.style.setProperty("--from", "0.82");
    }
    return () => {
      const copy = d.cloneNode(true) as HTMLDialogElement;
      const scrolled = d.querySelector(".dlg-body")?.scrollTop ?? 0;
      const written = d.querySelectorAll<HTMLInputElement>("input, textarea");
      copy
        .querySelectorAll<HTMLInputElement>("input, textarea")
        .forEach((f, i) => {
          if (f.type !== "file") f.value = written[i].value;
        });
      d.close();
      queueMicrotask(() => leave(d, copy, scrolled));
    };
  }, []);
  return (
    <dialog
      ref={ref}
      className={small ? "small" : narrow ? "narrow" : wide ? "wide" : ""}
      aria-labelledby={bare ? undefined : id}
      aria-label={bare ? title : undefined}
      onCancel={(e) => {
        // A window opened from this one has its own.
        if (e.target !== ref.current) return;
        e.preventDefault();
        onClose();
      }}
      onMouseDown={(e) => e.target === ref.current && onClose()}
    >
      {bare ? (
        children
      ) : (
        <>
          <div className="dlg-head" {...pull}>
            <button
              type="button"
              className="round"
              aria-label={t("close")}
              onClick={onClose}
            >
              <XIcon size={18} aria-hidden />
            </button>
            <h2 id={id}>
              <span className={untitled ? "sr" : undefined}>{title}</span>
            </h2>
          </div>
          <div className="dlg-body" tabIndex={wide ? 0 : undefined}>
            {children}
          </div>
          {foot && <div className="dlg-foot">{foot}</div>}
        </>
      )}
    </dialog>
  );
}

// ---- Messages ----------------------------------------------------------------

interface Toast {
  id: number;
  text: string;
  undo?: () => Promise<void>;
}
type Act = (
  work: () => Promise<void>,
  done?: string,
  undo?: () => Promise<void>,
) => Promise<boolean>;

const ToastContext = createContext<Act>(async () => false);

export function ToastProvider({ children }: { children: ReactNode }) {
  const { t } = useI18n();
  const [toasts, setToasts] = useState<Toast[]>([]);
  const words = useRef(t);
  useEffect(() => {
    words.current = t;
  }, [t]);
  const layer = useRef<HTMLDivElement>(null);
  const last = toasts.at(-1)?.id;
  useEffect(() => {
    // Shown again for each message, so it sits above any open window.
    const el = layer.current;
    if (!el?.showPopover) return;
    if (el.matches(":popover-open")) el.hidePopover();
    if (last) el.showPopover();
  }, [last]);

  const act = useMemo<Act>(() => {
    let next = 0;
    const say = (text: string, undo?: Toast["undo"]) => {
      const id = ++next;
      setToasts((all) => [...all.slice(-1), { id, text, undo }]);
      setTimeout(
        () => setToasts((all) => all.filter((x) => x.id !== id)),
        undo ? 7000 : 4500,
      );
    };
    const run: Act = async (work, done, undo) => {
      try {
        await work();
      } catch (e) {
        console.error(e);
        say(words.current(refusalOf(e)));
        return false;
      }
      if (done) say(done, undo);
      return true;
    };
    return run;
  }, []);

  return (
    <ToastContext value={act}>
      {children}
      <div
        ref={layer}
        className="toasts"
        popover="manual"
        role="status"
        aria-live="polite"
      >
        {toasts.map((x) => (
          <div key={x.id} className="toast">
            <span>{x.text}</span>
            {x.undo && (
              <button
                type="button"
                className="link"
                onClick={() => {
                  setToasts((all) => all.filter((o) => o.id !== x.id));
                  void act(x.undo!);
                }}
              >
                {t("undo")}
              </button>
            )}
          </div>
        ))}
      </div>
    </ToastContext>
  );
}

/** Runs a command, then says it worked, or plainly says it did not. */
export const useAct = () => useContext(ToastContext);

/** A form's submit: one at a time, and the window closes only if it worked. */
export function useSubmit(onClose: () => void) {
  const act = useAct();
  const [busy, setBusy] = useState(false);
  const submit = async (work: () => Promise<void>, done?: string) => {
    if (busy) return;
    setBusy(true);
    const ok = await act(work, done);
    setBusy(false);
    if (ok) onClose();
  };
  return { busy, submit };
}
