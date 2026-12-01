import { ArrowClockwise, CaretLeft, LockSimple, PaperPlaneTilt, Prohibit, Warning, X } from '@phosphor-icons/react';
import { careAdvice, base } from '../logic/content.js';

// The browser as Lorenzo built it on the iPhone: nothing shows while the person browses, until a seller isn't on the
// Ministry of Health's list. The pages are the made-up sites in ios/demo.

const verdicts = {
  authorised: { title: 'Authorized Seller', explanation: "This seller is on the Ministry of Health's list." },
  unlistedSeller: { title: 'Illegal Seller', explanation: "This seller isn't on the Ministry of Health's list, so it can't sell medicines in Italy." },
  illegalSale: { title: 'Illegal Sale in Italy', explanation: 'This medicine needs a prescription, so no one can sell it online in Italy.' },
};

/** What each made-up page is, as the protection judges it: the address it shows, and its verdict. */
export const demoPages = {
  '/demo/index.html': { address: 'prove.example' },
  '/demo/farmacia.html': { address: 'farmaciaesempio.example', seller: 'farmaciaesempio.example', kind: 'authorised' },
  '/demo/annuncio.html': { address: 'feed.example', seller: 'benessere.express', kind: 'unlistedSeller' },
  '/demo/negozio.html': { address: 'pillole-veloci.example', seller: 'pillole-veloci.example', kind: 'illegalSale' },
  '/demo/shop/index.html': { address: 'farmaexpress24.example', seller: 'farmaexpress24.example', kind: 'illegalSale', blocked: true },
};

/** The demo page for a path, wherever the site is published («/beautiful-hack/demo/…» on GitHub Pages). */
export const pageFor = (fullPath) => {
  const path = fullPath.startsWith(base) ? `/${fullPath.slice(base.length)}` : fullPath;
  return demoPages[path.endsWith('/') ? `${path}index.html` : path] ?? { address: 'prove.example' };
};

export function verdictFor(page) {
  if (!page.kind) return null;
  return { kind: page.kind, seller: page.seller, ...verdicts[page.kind], isIllegal: page.kind !== 'authorised' };
}

/** Safari's address bar at the bottom, in glass, like iOS 26. */
export function SafariBar({ address, onClose, onBack, onReload }) {
  return (
    <div className="safari-bar">
      {onClose && (
        <button className="glass glass-button circle" onClick={onClose} aria-label="Close">
          <X size={20} weight="bold" />
        </button>
      )}
      <button className="glass glass-button circle" onClick={onBack} aria-label="Back">
        <CaretLeft size={20} weight="bold" />
      </button>
      <div className="glass safari-address">
        <LockSimple size={14} weight="fill" className="secondary" /> {address}
      </div>
      <button className="glass glass-button circle" onClick={onReload} aria-label="Reload">
        <ArrowClockwise size={20} weight="bold" />
      </button>
    </div>
  );
}

/** The warning on the page: calm, but clear about who sells, what's wrong, and what to do. */
export function WarningBanner({ verdict, onClose }) {
  return (
    <div className="glass warning-banner" role="alert">
      <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
        <Warning size={20} weight="fill" style={{ color: 'var(--red)' }} />
        <span className="headline" style={{ color: 'var(--red)', flex: 1 }}>
          {verdict.title}
        </span>
        {onClose && (
          <button onClick={onClose} aria-label="Close" className="secondary">
            <X size={18} weight="bold" />
          </button>
        )}
      </div>
      {verdict.seller && <div className="subheadline bold">{verdict.seller}</div>}
      <div className="subheadline">{verdict.explanation}</div>
      <div className="footnote secondary">{careAdvice}</div>
      <div className="footnote bold secondary" style={{ display: 'flex', gap: 6, alignItems: 'center', marginTop: 4 }}>
        <PaperPlaneTilt size={14} weight="fill" /> Reported to AIFA for you
      </div>
    </div>
  );
}

/** Safari's page for a site the content filter blocks: the system's words, and the filter's one button. */
export function BlockedPage({ address }) {
  return (
    <div className="blocked-page">
      <Prohibit size={64} weight="light" className="secondary" />
      <div className="title2">Restricted Site</div>
      <div className="secondary" style={{ textAlign: 'center' }}>
        You can't browse this page at “{address}” because it's restricted.
      </div>
      <a className="bordered" style={{ textAlign: 'center', justifyContent: 'center', padding: '10px 18px', borderRadius: 18 }} href="https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm" target="_blank" rel="noreferrer">
        Not on the Ministry of Health's List: Check It
      </a>
    </div>
  );
}
