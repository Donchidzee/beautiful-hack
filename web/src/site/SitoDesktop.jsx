import { ArrowRight, ChatCircleText, MapTrifold, Pill, ShieldCheck, Stethoscope } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { AssistantView } from '../app/Assistant.jsx';
import { JourneySheet } from '../app/Journey.jsx';
import { ProtectionView } from '../app/Protection.jsx';
import { ProfileSheet, WelcomeSheet } from '../app/Sheets.jsx';
import { useAssistant, useProtection, useTrials } from '../app/state.js';
import { TrialsView } from '../app/Trials.jsx';
import { HalfShield } from '../app/ui.jsx';
import '../app/theme.css';
import { careAdvice, loadJSON, normalize } from '../logic/content.js';
import { journeyFacts, stages, stopStatus, stopNamed, stops } from '../logic/journey.js';
import './sito.css';

const pages = [
  { id: 'home', title: 'Your Treatment' },
  { id: 'trials', title: 'Clinical Trials' },
  { id: 'ask', title: 'Ask' },
  { id: 'protection', title: 'Buy Safely' },
];

/** One of the app's views, as a panel of the website: same code, same answers, in a framed area. */
function Panel({ children, height }) {
  return (
    <div className="screen sito-panel" data-theme="light" style={{ height, '--safe-top': '18px', '--safe-bottom': '18px', '--dock-height': '18px' }}>
      <div className="tab">{children}</div>
    </div>
  );
}

/**
 * FarmacoSicuro as a website for computers: a top bar, real pages and a footer. The assistant, the trial map and the
 * protection are the app's own views, embedded as panels. Phones get the app layout instead (App.jsx).
 */
export default function SitoDesktop({ sim }) {
  const [content, setContent] = useState(null);
  useEffect(() => {
    loadJSON('contenuti').then(setContent);
  }, []);
  if (!content) return <div className="sito" />;
  return <Sito content={content} sim={sim} />;
}

function Sito({ content, sim }) {
  const [page, setPage] = useState(() => (pages.some((p) => p.id === window.location.hash.slice(1)) ? window.location.hash.slice(1) : 'home'));
  const [isJourneyShown, setJourneyShown] = useState(false);
  const [isProfileShown, setProfileShown] = useState(false);
  const trials = useTrials(content);
  const assistant = useAssistant(content, sim.locate);
  const protection = useProtection(sim.onActivity);
  const facts = journeyFacts(content, sim.stage);
  const { profile } = sim;

  const go = (id) => {
    setPage(id);
    window.history.replaceState(null, '', `#${id}`);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };
  const showMap = (illness) => {
    const isTheirs = normalize(illness) === normalize(profile.illness ?? '');
    if (!trials.shows(illness)) trials.search(illness, isTheirs ? profile.english : null);
    go('trials');
  };

  return (
    <div className="sito">
      <header className="sito-bar">
        <button className="sito-logo" onClick={() => go('home')}>
          <HalfShield size={26} /> FarmacoSicuro
        </button>
        <nav aria-label="Sections">
          {pages.map((p) => (
            <button key={p.id} className={page === p.id ? 'on' : ''} aria-current={page === p.id ? 'page' : undefined} onClick={() => go(p.id)}>
              {p.title}
            </button>
          ))}
        </nav>
        <button className="sito-illness" onClick={() => setProfileShown(true)}>
          {profile.illness ? <>Illness: <b>{profile.illness}</b></> : 'Add your illness'}
        </button>
      </header>

      <main className="sito-main">
        {page === 'home' && <Home content={content} facts={facts} stage={sim.stage} profile={profile} go={go} openDetails={() => setJourneyShown(true)} assistant={assistant} showMap={showMap} />}
        {page === 'trials' && (
          <section className="sito-page">
            <PageHead icon={<MapTrifold size={28} weight="fill" />} title="Clinical Trials" text="Where your illness is studied, from ClinicalTrials.gov, the public registry: Italy first, with a message for your doctor with each study's code. Whether a study is right for you is your doctor's decision." />
            <Panel height="calc(100vh - 250px)">
              <TrialsView trials={trials} profile={profile} isSelected content={content} />
            </Panel>
          </section>
        )}
        {page === 'ask' && (
          <section className="sito-page">
            <PageHead icon={<ChatCircleText size={28} weight="fill" />} title="Ask" text="Questions about new treatments, clinical studies, waiting times, buying online or the nearest pharmacy. Answers come from official sources; your doctor always has the last word." />
            <Panel height="calc(100vh - 250px)">
              <AssistantView assistant={assistant} profile={profile} isSelected showMap={showMap} showProtection={() => go('protection')} />
            </Panel>
          </section>
        )}
        {page === 'protection' && (
          <section className="sito-page">
            <PageHead icon={<ShieldCheck size={28} weight="fill" />} title="Buy Medicines Online Safely" text="In Italy, prescription medicines are never sold online. Check any shop or ad against the Ministry of Health's list of authorised sellers before you buy, and report illegal ones to AIFA." />
            <Panel height="calc(100vh - 250px)">
              <ProtectionView protection={protection} />
            </Panel>
          </section>
        )}
      </main>

      <footer className="sito-footer">
        <div>
          <b>FarmacoSicuro</b> · Beautiful Hack 2026, MAXXI Rome · Non-commercial licence
        </div>
        <div>Sources: EMA, AIFA, Ministry of Health open data, ClinicalTrials.gov, CTIS. Nothing you type leaves your device, except an illness's English name sent to the public registries.</div>
        <div className="sito-care">{careAdvice} <a href="tel:112">Call 112</a></div>
      </footer>

      <div className="screen sito-overlay" data-theme="light" style={{ '--safe-top': '24px', '--safe-bottom': '24px' }}>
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
            go('trials');
          }}
          editProfile={() => setProfileShown(true)}
        />
        <ProfileSheet open={isProfileShown} onClose={() => setProfileShown(false)} profile={profile} onSave={sim.setProfile} content={content} />
        <WelcomeSheet open={sim.isWelcomeShown} onClose={() => sim.setWelcomeShown(false)} />
      </div>
    </div>
  );
}

function PageHead({ icon, title, text }) {
  return (
    <div className="sito-pagehead">
      <span className="sito-icon">{icon}</span>
      <div>
        <h1>{title}</h1>
        <p>{text}</p>
      </div>
    </div>
  );
}

function Home({ content, facts, stage, profile, go, openDetails, assistant, showMap }) {
  const current = stopNamed(stages[stage].current);
  const approval = facts.isApproved ? facts.approval.toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' }) : 'Not yet';
  return (
    <>
      <section className="sito-hero">
        <div className="sito-hero-text">
          <p className="sito-kicker">For patients and families in Italy</p>
          <h1>Where is the medicine you're waiting for?</h1>
          <p className="sito-lead">
            Follow a new treatment from the studies to your doctor, find where your illness is studied, and buy medicines online only from authorised sellers. In plain words, from official sources.
          </p>
          <div className="sito-cta">
            <button className="sito-primary" onClick={() => go('trials')}>
              Find clinical trials <ArrowRight size={18} weight="bold" />
            </button>
            <button className="sito-secondary" onClick={() => go('ask')}>Ask a question</button>
          </div>
        </div>
        <div className="sito-status">
          <div className="sito-status-top">
            <span className="sito-tag"><Pill size={16} weight="fill" /> {facts.medicine} · sample data</span>
          </div>
          <div className="sito-days">{facts.days ?? '—'}</div>
          <div className="sito-days-label">{facts.days == null ? stages[stage].title : 'days since Europe approved it'}</div>
          <h2>{stages[stage].title}</h2>
          <p>{stages[stage].detail}</p>
          <div className="sito-facts">
            <div><b>{current.short}</b><span>Now at</span></div>
            <div><b>{facts.usualWait} days</b><span>Usual wait in Italy</span></div>
            <div><b>{approval}</b><span>EU approval</span></div>
          </div>
          <button className="sito-secondary wide" onClick={openDetails}>See every step and what to do meanwhile</button>
        </div>
      </section>

      <section className="sito-section">
        <h2>The road of a new medicine</h2>
        <p className="sito-sub">Eight official stops, from the first studies to your doctor. {facts.timeSentence}</p>
        <ol className="sito-timeline">
          {stops.map((stop) => {
            const status = stopStatus(stop, stage);
            return (
              <li key={stop.id} className={status} aria-current={status === 'current' ? 'step' : undefined}>
                <span className="dot" />
                <b>{stop.title}</b>
                <span>{stop.detail}</span>
              </li>
            );
          })}
        </ol>
      </section>

      <section className="sito-cards">
        <article>
          <Stethoscope size={30} weight="fill" />
          <h3>Meanwhile, with your doctor</h3>
          <ul>{facts.questions.map((q) => <li key={q}>{q}</li>)}</ul>
          <button className="sito-link" onClick={() => navigator.clipboard?.writeText(facts.questions.join('\n'))}>Copy the questions</button>
        </article>
        <article>
          <MapTrifold size={30} weight="fill" />
          <h3>Clinical trials near you</h3>
          <p>{profile.illness ? `Open studies on ${profile.illness}, in Italy first, from the public registry.` : 'Tell us the illness and see where it is studied, in Italy first.'}</p>
          <button className="sito-link" onClick={() => (profile.illness ? showMap(profile.illness) : go('trials'))}>Open the map <ArrowRight size={16} /></button>
        </article>
        <article>
          <ShieldCheck size={30} weight="fill" />
          <h3>Buying online?</h3>
          <p>Prescription medicines are never sold online in Italy. Check a shop or an ad against the official list first.</p>
          <button className="sito-link" onClick={() => go('protection')}>Check a site <ArrowRight size={16} /></button>
        </article>
      </section>

      <section className="sito-section">
        <h2>Ask FarmacoSicuro</h2>
        <p className="sito-sub">Short answers from official sources, with the source. It never diagnoses and never tells you to take or stop a medicine.</p>
        <Panel height="620px">
          <AssistantView assistant={assistant} profile={profile} isSelected showMap={showMap} showProtection={() => go('protection')} />
        </Panel>
      </section>
    </>
  );
}
