import type { ReactNode } from 'react';
import type { Icon } from '../ui/glyph';
import { Dialog, type Tone } from '../ui/kit';

/**
 * What cannot wait takes the whole screen, like a call on an iPhone: who it
 * is in the middle, the answers within the thumb's reach. Escape means later.
 */
export function AlertStage({
  icon: I,
  tone,
  kicker,
  title,
  subtitle,
  facts,
  onLater,
  children,
}: {
  icon: Icon;
  tone: Tone;
  kicker: string;
  title: string;
  subtitle?: string | null;
  /** Set apart in a white box. */
  facts?: (string | false | null | undefined)[];
  onLater: () => void;
  /** The answers, the first one first. */
  children: ReactNode;
}) {
  const known = facts?.filter(Boolean) ?? [];
  return (
    <Dialog bare title={kicker} onClose={onLater}>
      <div className={`stage tone-${tone}`} role="alert">
        <div className="stage-who">
          <span className="ring" aria-hidden>
            <I size={52} />
          </span>
          <p className="stage-kicker">{kicker}</p>
          <h2 dir="auto">{title}</h2>
          {subtitle && (
            <p className="muted" dir="auto">
              {subtitle}
            </p>
          )}
          {known.length > 0 && (
            <div className="stage-facts">
              {known.map((f) => (
                <p key={String(f)} dir="auto">
                  {f}
                </p>
              ))}
            </div>
          )}
        </div>
        <div className="stage-acts">{children}</div>
      </div>
    </Dialog>
  );
}
