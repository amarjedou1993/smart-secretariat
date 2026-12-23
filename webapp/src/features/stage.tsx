import type { ReactNode } from 'react';
import type { Icon } from '../ui/glyph';
import { Dialog, type Tone } from '../ui/kit';
import { photoUrl } from '../ui/photos';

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
  photo,
  footer,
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
  /** A portrait in place of the icon. */
  photo?: string | null;
  footer?: ReactNode;
  onLater: () => void;
  /** The answers, the first one first. */
  children: ReactNode;
}) {
  const url = photoUrl(photo);
  const known = facts?.filter(Boolean) ?? [];
  return (
    <Dialog bare title={kicker} onClose={onLater}>
      <div className={`stage tone-${tone}`} role="alert">
        <div className="stage-who">
          <span className="ring" aria-hidden>
            {url ? <img src={url} alt="" /> : <I size={52} />}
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
          {footer}
        </div>
        <div className="stage-acts">{children}</div>
      </div>
    </Dialog>
  );
}
