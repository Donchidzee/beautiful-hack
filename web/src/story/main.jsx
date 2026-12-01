import { Heart, House, MagnifyingGlass, PaperPlaneTilt, PlusSquare, User } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { AssistantView } from '../app/Assistant.jsx';
import { BlockedPage, SafariBar, demoPages, verdictFor } from '../app/Browser.jsx';
import { Dock, TabBar } from '../app/Dock.jsx';
import { ProtectionView } from '../app/Protection.jsx';
import { useHeight } from '../app/state.js';
import '../app/theme.css';
import { TrialsView } from '../app/Trials.jsx';
import { answer, message } from '../logic/assistant.js';
import { loadJSON, site } from '../logic/content.js';
import { journeyFacts } from '../logic/journey.js';
import { searchTrials } from '../logic/trials.js';
import { Device, deviceSize } from '../sim/Device.jsx';

// The real scene of the story, on our iPhone: the player sends each step's state here, and the phone shows what the
// person sees, in FarmacoSicuro's style. First the app itself, with real answers and real registries; then Lorenzo's
// protection, on the made-up sites. The medicine is sample data, and every site, account and report is made up.

const profile = { illness: 'sclerosi multipla', english: 'multiple sclerosis', region: 'Campania', distance: 'within300km' };
const questions = {
  wait: 'Perché ci vuole così tanto?',
  trials: "C'è una cura per la sclerosi multipla? Vivo in Campania.",
  buy: 'Posso comprarla online?',
};

/** What the first act needs, loaded once when the story opens: the content, the answers and the trial map's search. */
async function loadAct(set) {
  const content = await loadJSON('contenuti');
  set((data) => ({ ...data, content, wait: answer(questions.wait, content), buy: answer(questions.buy, content) }));
  Promise.resolve(answer(questions.trials, content)).then((reply) => set((data) => ({ ...data, registry: reply })));
  searchTrials(profile.english, true, content.mappa.paroleGeneriche).then((result) => set((data) => ({ ...data, trials: result })));
}

const asked = Object.fromEntries(Object.entries(questions).map(([key, text]) => [key, message({ fromPerson: true, text })]));

/** The app as Maria uses it: the assistant above her medicine's card, then the trial map. */
function StoryApp({ step, data }) {
  const [dockRef, dockHeight] = useHeight();
  const tab = step === 'map' ? 'trials' : 'treatment';
  const conversation = {
    treatment: [],
    chatWait: [asked.wait, data.wait],
    chatTrials: [asked.wait, data.wait, asked.trials, data.registry],
    map: [asked.wait, data.wait, asked.trials, data.registry],
    chatBuy: [asked.wait, data.wait, asked.trials, data.registry, asked.buy, data.buy],
  }[step];
  const messages = conversation.filter(Boolean);
  const assistant = { messages, thinking: messages.length < conversation.length, ask() {}, answerWithLocation() {}, startOver() {} };
  const trials = {
    result: data.trials ?? null,
    illness: profile.illness,
    english: profile.english,
    searching: !data.trials,
    message: null,
    onlyRecruiting: true,
    search() {},
    setOnlyRecruiting() {},
    shows: () => true,
  };
  return (
    <div className="screen" data-theme="light" style={{ '--dock-height': `calc(${dockHeight}px + var(--safe-bottom))` }}>
      <div className={`tab ${tab === 'treatment' ? '' : 'hidden'}`}>
        <AssistantView assistant={assistant} profile={profile} isSelected={tab === 'treatment'} showMap={() => {}} showProtection={() => {}} />
      </div>
      <div className={`tab ${tab === 'trials' ? '' : 'hidden'}`}>
        <TrialsView trials={trials} profile={profile} isSelected={tab === 'trials'} content={data.content} />
      </div>
      <Dock dockRef={dockRef} tab={tab} onSelect={() => {}} facts={journeyFacts(data.content, 2)} stage={2} onDetails={() => {}} />
    </div>
  );
}

const pages = {
  pharmacy: site('/demo/farmacia.html'),
  social: site('/demo/annuncio.html'),
  shop: site('/demo/shop/index.html'),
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
  const [data, setData] = useState({});

  useEffect(() => {
    loadAct(setData);
  }, []);

  useEffect(() => {
    window.FarmacoScene = { show: setState };
    const fit = () => {
      const { width, height } = container.getBoundingClientRect();
      setScale(Math.max(0.3, Math.min(1, (height - 40) / deviceSize.height, (width - 48) / deviceSize.width)));
    };
    const observer = new ResizeObserver(fit);
    observer.observe(container);
    fit();
    return () => observer.disconnect();
  }, [container]);

  const screen = state?.screen;
  const reported = !!screen && state.outcome.includes('reported');
  return (
    <div>
      <Device scale={scale} activity={activityFor(state)}>
        {state?.app ? (
          data.content ? <StoryApp step={state.app} data={data} /> : <div className="screen" data-theme="light" />
        ) : (
        <div className="screen" data-theme="light" style={{ '--dock-height': '108px' }}>
          {!screen ? <Ending /> : screen === 'social' ? <SocialApp /> : <Safari screen={screen} blocked={state.outcome.includes('blocked')} />}
          {reported && (
            <div key={screen} className="glass toast" style={{ zIndex: 70 }}>
              <PaperPlaneTilt size={18} weight="fill" style={{ color: '#5856d6' }} /> Sent to AIFA · {state.seller}
            </div>
          )}
        </div>
        )}
      </Device>
    </div>
  );
}

const scene = document.getElementById('scene');
createRoot(scene).render(<StoryPhone container={scene} />);

