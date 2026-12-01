import { useCallback, useEffect, useState } from 'react';
import { careAdvice, loadJSON, normalize } from '../logic/content.js';
import { journeyFacts } from '../logic/journey.js';
import { AssistantView } from './Assistant.jsx';
import { Dock } from './Dock.jsx';
import { JourneySheet } from './Journey.jsx';
import { ProtectionView } from './Protection.jsx';
import { ProfileSheet, WelcomeSheet } from './Sheets.jsx';
import { useAssistant, useHeight, useProtection, useTrials } from './state.js';
import { TrialsView } from './Trials.jsx';
import { HalfShield } from './ui.jsx';
import './theme.css';

/**
 * FarmacoSicuro's three tabs over one bottom dock, as in the iPhone app: the assistant above the medicine the person
 * is waiting for, the clinical trial map, and the protection. The simulator around it sets the theme, the sample's
 * step, the profile, the location and the alerts.
 */
export default function FarmacoApp({ sim }) {
  const [content, setContent] = useState(null);
  const [error, setError] = useState(null);
  useEffect(() => {
    loadJSON('contenuti').then(setContent, setError);
  }, []);
  if (error) return <div className="screen" style={{ padding: 80 }}>The app's data didn't load: {String(error.message)}</div>;
  if (!content) return <div className="screen" data-theme={sim.theme} />;
  return <App content={content} sim={sim} />;
}

function App({ content, sim }) {
  const [tab, setTab] = useState(sim.initialTab ?? 'treatment');
  const [isJourneyShown, setJourneyShown] = useState(false);
  const [isProfileShown, setProfileShown] = useState(false);
  const [banner, setBanner] = useState(null);
  const [dockRef, dockHeight] = useHeight();

  const trials = useTrials(content);
  const assistant = useAssistant(content, sim.locate);
  const notify = useCallback((threat) => {
    setBanner(threat);
    setTimeout(() => setBanner((current) => (current === threat ? null : current)), 6000);
  }, []);
  const protection = useProtection(notify);
  const facts = journeyFacts(content, sim.stage);
  const { profile } = sim;

  useEffect(() => {
    if (sim.alertSignal) protection.simulate();
  }, [sim.alertSignal]); // eslint-disable-line react-hooks/exhaustive-deps

  const showMap = (illness) => {
    const isTheirs = normalize(illness) === normalize(profile.illness ?? '');
    if (!trials.shows(illness)) trials.search(illness, isTheirs ? profile.english : null);
    setTab('trials');
  };

  return (
    <div className="screen" data-theme={sim.theme} style={{ '--dock-height': `calc(${dockHeight}px + var(--safe-bottom))` }}>
      <div className={`tab ${tab === 'treatment' ? '' : 'hidden'}`}>
        <AssistantView assistant={assistant} profile={profile} isSelected={tab === 'treatment'} showMap={showMap} showProtection={() => setTab('protection')} />
      </div>
      <div className={`tab ${tab === 'trials' ? '' : 'hidden'}`}>
        <TrialsView trials={trials} profile={profile} isSelected={tab === 'trials'} content={content} />
      </div>
      <div className={`tab ${tab === 'protection' ? '' : 'hidden'}`}>
        <ProtectionView protection={protection} />
      </div>

      <Dock dockRef={dockRef} tab={tab} onSelect={setTab} facts={facts} stage={sim.stage} onDetails={() => setJourneyShown(true)} />

      <JourneySheet
        open={isJourneyShown}
        onClose={() => setJourneyShown(false)}
        facts={facts}
        stage={sim.stage}
        setStage={sim.setStage}
        profile={profile}
        trials={trials}
        content={content}
        showMap={() => {
          setJourneyShown(false);
          setTab('trials');
        }}
        editProfile={() => setProfileShown(true)}
      />
      <ProfileSheet open={isProfileShown} onClose={() => setProfileShown(false)} profile={profile} onSave={sim.setProfile} content={content} />
      <WelcomeSheet open={sim.isWelcomeShown} onClose={() => sim.setWelcomeShown(false)} />

      <button
        className={`banner glass ${banner ? 'shown' : ''}`}
        onClick={() => {
          setBanner(null);
          setTab('protection');
        }}
      >
        <span className="app-icon">
          <HalfShield size={22} />
        </span>
        <span style={{ flex: 1 }}>
          <span className="footnote secondary" style={{ display: 'flex', justifyContent: 'space-between' }}>
            <span>FARMACOSICURO</span>
            <span>now</span>
          </span>
          <span className="subheadline bold" style={{ display: 'block' }}>
            {banner?.title}
          </span>
          <span className="subheadline" style={{ display: 'block' }}>
            {banner && `${banner.detail} ${careAdvice}`}
          </span>
        </span>
      </button>
    </div>
  );
}
