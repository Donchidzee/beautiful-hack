import { X } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';

/** SF Symbols' shield.lefthalf.filled, which the icon set doesn't have. */
export function HalfShield({ size = 24 }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
      <defs>
        <clipPath id="left-half">
          <rect x="0" y="0" width="12" height="24" />
        </clipPath>
      </defs>
      <path d="M12 2.2 4.4 5.1c-.5.2-.8.6-.8 1.1v5.3c0 4.7 3.2 8.9 8 10.4 4.8-1.5 8-5.7 8-10.4V6.2c0-.5-.3-.9-.8-1.1L12 2.2Z" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
      <path d="M12 2.2 4.4 5.1c-.5.2-.8.6-.8 1.1v5.3c0 4.7 3.2 8.9 8 10.4Z" fill="currentColor" clipPath="url(#left-half)" />
    </svg>
  );
}

/** A sheet from the bottom, like iOS: large or medium, with a close button and a title. */
export function Sheet({ open, onClose, title, size = 'large', leading, trailing, children }) {
  const [mounted, setMounted] = useState(open);
  const [shown, setShown] = useState(false);
  useEffect(() => {
    if (open) {
      setMounted(true);
      const frame = requestAnimationFrame(() => requestAnimationFrame(() => setShown(true)));
      return () => cancelAnimationFrame(frame);
    }
    setShown(false);
    const timer = setTimeout(() => setMounted(false), 420);
    return () => clearTimeout(timer);
  }, [open]);
  if (!mounted) return null;
  return (
    <>
      <div className={`sheet-backdrop ${shown ? 'open' : ''}`} onClick={onClose} />
      <div className={`sheet ${size} ${shown ? 'open' : ''}`} role="dialog" aria-label={title}>
        <div className="sheet-bar">
          {leading ?? (
            <button className="glass glass-button circle" onClick={onClose} aria-label="Chiudi">
              <X size={20} weight="bold" />
            </button>
          )}
          {title && <div className="sheet-title">{title}</div>}
          {trailing ?? <span style={{ width: 44 }} />}
        </div>
        <div className="sheet-content">{children}</div>
      </div>
    </>
  );
}

export function Section({ header, footer, children, plain }) {
  return (
    <div className="section">
      {header && <div className="section-header">{header}</div>}
      <div className={plain ? '' : 'rows'}>{children}</div>
      {footer && <div className="section-footer">{footer}</div>}
    </div>
  );
}

export function Row({ children, onClick, className = '', ...rest }) {
  const Element = onClick ? 'button' : 'div';
  return (
    <Element className={`row ${className}`} onClick={onClick} {...rest}>
      {children}
    </Element>
  );
}

export function Toggle({ on, onChange, label }) {
  return <button className={`toggle ${on ? 'on' : ''}`} role="switch" aria-checked={on} aria-label={label} onClick={() => onChange(!on)} />;
}

/** The assistant's face: a soft orb of colour that slowly turns, and turns faster while it thinks. */
export function Orb({ size, thinking = false, still = false }) {
  return <div className={`orb ${thinking ? 'thinking' : ''} ${still ? 'still' : ''}`} style={{ width: size, height: size, '--orb-blur': `${Math.max(1, size * 0.06)}px` }} aria-hidden="true" />;
}
