import { Heart, House, MagnifyingGlass, PaperPlaneTilt, PlusSquare, User } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { BlockedPage, SafariBar, demoPages, verdictFor } from '../app/Browser.jsx';
import { TabBar } from '../app/Dock.jsx';
import { ProtectionView } from '../app/Protection.jsx';
import '../app/theme.css';
import { Device, deviceSize } from '../sim/Device.jsx';

// The real scene of Lorenzo's story, on our iPhone: his player sends each step's state here, and the phone shows
// what the person sees, in FarmacoSicuro's style. Every site, account and report is made up.

const pages = {
  pharmacy: '/demo/farmacia.html',
  social: '/demo/annuncio.html',
  shop: '/demo/shop/index.html',
};

/** The Live Activity for a step: a quiet shield, a spinner while the Ministry's list is checked, the verdict. */
function activityFor(state) {
  if (!state?.screen) return { status: 'watching' };
  if (state.listed === 'checking') return { status: 'checking' };
  if (state.listed === true) return { status: 'authorised' };
  if (state.listed === false) {
    const verdict = verdictFor(demoPages[pages[state.screen]]);
    const isWarning = state.outcome.includes('warned') && !state.outcome.includes('reported');
    return isWarning
      ? { status: 'illegal', expanded: true, title: verdict.title, seller: state.seller, detail: verdict.explanation }
      : { status: 'illegal' };
  }
  return { status: 'watching' };
}

/** A made-up news site: the protection understands it, and stays quiet. */
function NewsPage() {
  const stories = [
    ['Meteo', 'Sole su quasi tutta Italia nel fine settimana, piogge al Nord da lunedì.'],
    ['Sport', 'Coppa: tre partite decise ai rigori, sorprese nei quarti di finale.'],
    ['Economia', 'Borse europee in rialzo, spread stabile dopo i dati sull’inflazione.'],
  ];
  return (
    <div className="news">
      <div className="news-masthead">Il Quotidiano Esempio</div>
      <div className="news-hero" />
      <h2>Ponte dell’Immacolata: il traffico atteso sulle autostrade</h2>
      <p className="secondary">Le partenze si concentrano venerdì pomeriggio. I consigli per chi viaggia.</p>
      {stories.map(([section, text]) => (
        <div key={section} className="news-story">
          <span className="tint bold footnote">{section.toUpperCase()}</span>
          <div>{text}</div>
        </div>
      ))}
    </div>
  );
}

/** A social app around the sponsored post. */
function SocialApp() {
  return (
    <div className="social">
      <div className="social-top">
        <span className="social-logo">Feed</span>
        <span style={{ display: 'flex', gap: 18 }}>
          <Heart size={24} />
          <PaperPlaneTilt size={24} />
        </span>
      </div>
      <iframe className="demo-frame" src={pages.social} title="Feed" />
      <div className="social-tabs">
        <House size={26} weight="fill" />
        <MagnifyingGlass size={26} />
        <PlusSquare size={26} />
        <User size={26} />
      </div>
    </div>
  );
}

function Safari({ screen, blocked }) {
  const path = pages[screen];
  const address = screen === 'news' ? 'quotidiano.example' : demoPages[path].address;
  return (
    <div className="browser" style={{ zIndex: 1 }}>
      <div className="browser-page">
        {screen === 'news' ? <NewsPage /> : <iframe className="demo-frame" src={path} title={address} />}
        {blocked && <BlockedPage address={address} />}
      </div>
      <SafariBar address={address} />
    </div>
  );
}

/** The ending: FarmacoSicuro's own screen, with what it did. */
function Ending() {
  const threats = [
    { id: 1, date: new Date(), shortTitle: 'Illegal Sale', title: 'Illegal Sale in Italy', seller: 'farmaexpress24.example', detail: '' },
    { id: 2, date: new Date(), shortTitle: 'Illegal Seller', title: 'Illegal Seller', seller: 'benessere.express', detail: '' },
  ];
  const protection = { isActive: true, threats, flagged: 2, reportsSent: 2, setActive: () => {}, check: () => {} };
  return (
    <>
      <ProtectionView protection={protection} />
      <div className="dock">
        <TabBar tab="protection" onSelect={() => {}} />
      </div>
    </>
  );
}

function StoryPhone({ container }) {
  const [state, setState] = useState(window.FarmacoScenePending ?? null);
  const [scale, setScale] = useState(0.7);

  useEffect(() => {
    window.FarmacoScene = { show: setState };
    const fit = () => {
      const { width, height } = container.getBoundingClientRect();
      setScale(Math.max(0.3, Math.min(1, (height - 110) / deviceSize.height, (width - 48) / deviceSize.width)));
    };
    const observer = new ResizeObserver(fit);
    observer.observe(container);
    fit();
    return () => observer.disconnect();
  }, [container]);

  const screen = state?.screen;
  const reported = !!screen && state.outcome.includes('reported');
  return (
    <div style={{ marginTop: -60 }}>
      <Device scale={scale} activity={activityFor(state)}>
        <div className="screen" data-theme="light" style={{ '--dock-height': '108px' }}>
          {!screen ? <Ending /> : screen === 'social' ? <SocialApp /> : <Safari screen={screen} blocked={state.outcome.includes('blocked')} />}
          {reported && (
            <div key={screen} className="glass toast" style={{ zIndex: 70 }}>
              <PaperPlaneTilt size={18} weight="fill" style={{ color: '#5856d6' }} /> Sent to AIFA · {state.seller}
            </div>
          )}
        </div>
      </Device>
    </div>
  );
}

const scene = document.getElementById('scene');
createRoot(scene).render(<StoryPhone container={scene} />);

