import {
  ArrowUp, ClipboardText, FirstAidKit, Hourglass, MagnifyingGlass, MapPin, MapTrifold, NavigationArrow,
  NotePencil, Phone, Plus, ShieldCheck, ShoppingCart, TestTube, UserPlus, ChatCircleText,
} from '@phosphor-icons/react';
import { useEffect, useRef, useState } from 'react';
import { mapURL, walkMinutes } from '../logic/assistant.js';
import { careAdvice } from '../logic/content.js';
import { useHeight } from './state.js';
import { Orb } from './ui.jsx';

/** Short labels, and the questions they ask in Italian, the knowledge base's language. The first four float. */
const suggestions = [
  { title: 'Clinical Trials', icon: <TestTube size={15} />, question: "Che cos'è uno studio clinico?" },
  { title: 'Waiting Times', icon: <Hourglass size={15} />, question: 'Perché ci vuole così tanto?' },
  { title: 'Buying Online', icon: <ShoppingCart size={15} />, question: 'Posso comprarla online?' },
  { title: 'Nearby Pharmacy', icon: <FirstAidKit size={15} />, question: "Dov'è la farmacia più vicina?" },
  { title: 'Joining a Trial', icon: <UserPlus size={15} />, question: 'Posso partecipare a uno studio?' },
];

/** Where the four suggestions float, as fractions of the orb's size from its centre. */
const positions = [
  [-0.6, -0.46],
  [0.62, -0.26],
  [-0.66, 0.3],
  [0.58, 0.5],
];

export function AssistantView({ assistant, profile, isSelected, showMap, showProtection }) {
  const [draft, setDraft] = useState('');
  const studyQuestion = profile.illness ? `C'è una cura per ${profile.illness}?${profile.region ? ` Vivo in ${profile.region}.` : ''}` : null;
  const send = () => {
    assistant.ask(draft);
    setDraft('');
  };
  return (
    <div className="assistant">
      <div className="assistant-body">
        {assistant.messages.length === 0 ? (
          <Welcome isAnimating={isSelected} ask={assistant.ask} />
        ) : (
          <Conversation assistant={assistant} showMap={showMap} showProtection={showProtection} />
        )}
      </div>
      {assistant.messages.length > 0 && (
        <div className="suggestions">
          {suggestions.map((suggestion) => (
            <button key={suggestion.title} className="glass glass-button" disabled={assistant.thinking} onClick={() => assistant.ask(suggestion.question)}>
              {suggestion.icon} {suggestion.title}
            </button>
          ))}
        </div>
      )}
      <Composer
        draft={draft}
        setDraft={setDraft}
        canSend={!assistant.thinking && draft.trim().length > 0}
        send={send}
        options={[
          studyQuestion && { title: `Find Studies for ${profile.illness}`, icon: <MagnifyingGlass size={18} />, action: () => assistant.ask(studyQuestion) },
          { title: 'Pharmacies Near Me', icon: <NavigationArrow size={18} />, action: () => assistant.answerWithLocation(null), disabled: assistant.thinking },
          'divider',
          { title: 'New Conversation', icon: <NotePencil size={18} />, action: assistant.startOver, disabled: assistant.messages.length === 0 },
        ].filter(Boolean)}
      />
    </div>
  );
}

function greeting() {
  const hour = new Date().getHours();
  if (hour >= 5 && hour < 12) return 'Good Morning!';
  if (hour >= 12 && hour < 18) return 'Good Afternoon!';
  return 'Good Evening!';
}

/** Before the first question: the orb, with suggestions floating around it, a greeting and one question. */
function Welcome({ isAnimating, ask }) {
  const [ref, height] = useHeight();
  const width = ref.current?.getBoundingClientRect().width ?? 400;
  const orb = Math.min(200, Math.max(120, height * 0.42));
  const reach = Math.min(orb, (width / 2 - 84) / 0.66);
  return (
    <div className="welcome" ref={ref}>
      <div className="orb-stage" style={{ width: '100%', height: orb * 1.3 }}>
        <Orb size={orb} still={!isAnimating} />
        {suggestions.slice(0, positions.length).map((suggestion, index) => (
          <button
            key={suggestion.title}
            className="glass glass-button chip"
            style={{ left: `calc(50% + ${positions[index][0] * reach}px)`, top: `calc(50% + ${positions[index][1] * orb}px)`, transform: 'translate(-50%, -50%)' }}
            onClick={() => ask(suggestion.question)}
          >
            {suggestion.icon} {suggestion.title}
          </button>
        ))}
      </div>
      <div style={{ textAlign: 'center' }}>
        <div className="greeting">{greeting()}</div>
        <div className="question">What can I help you with?</div>
      </div>
    </div>
  );
}

function Conversation({ assistant, showMap, showProtection }) {
  const scroller = useRef(null);
  useEffect(() => {
    scroller.current?.scrollTo({ top: scroller.current.scrollHeight, behavior: 'smooth' });
  }, [assistant.messages.length, assistant.thinking]);
  return (
    <>
      <div className="conversation-top">
        <button className="glass glass-button circle" aria-label="New Conversation" onClick={assistant.startOver}>
          <NotePencil size={20} />
        </button>
      </div>
      <div className="conversation" ref={scroller}>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
          {assistant.messages.map((message) =>
            message.fromPerson ? (
              <div key={message.id} className="bubble">
                {message.text}
              </div>
            ) : (
              <Answer key={message.id} message={message} onLocation={assistant.answerWithLocation} showMap={showMap} showProtection={showProtection} />
            ),
          )}
          {assistant.thinking && (
            <div className="answer" style={{ alignItems: 'center' }}>
              <Orb size={26} thinking />
              <span className="secondary">Thinking…</span>
            </div>
          )}
          <div className="footnote secondary">{careAdvice}</div>
        </div>
      </div>
    </>
  );
}

const SourceLink = ({ source }) => (
  <a className="footnote" href={source.url} target="_blank" rel="noreferrer">
    Source: {source.nome}
  </a>
);

function Answer({ message, onLocation, showMap, showProtection }) {
  return (
    <div className="answer">
      <Orb size={26} still />
      <div className="answer-body">
        <div className="answer-text">{message.text}</div>
        {message.sites.map((site) => (
          <div key={site.code + site.city} className="card-row">
            <MapPin size={26} weight="fill" className="tint" />
            <div>
              <div className="subheadline bold">
                {site.city}, {site.country}
              </div>
              <div className="caption secondary">
                {site.kilometres == null ? site.code : `${site.kilometres < 10 ? 'In your area' : `About ${site.kilometres} km away`} · ${site.code}`}
              </div>
            </div>
          </div>
        ))}
        {message.pharmacies.map((pharmacy) => (
          <a key={pharmacy.id} className="card-row" href={mapURL(pharmacy)} target="_blank" rel="noreferrer">
            <FirstAidKit size={26} weight="fill" className="tint" />
            <div style={{ flex: 1 }}>
              <div className="subheadline bold">Farmacia</div>
              <div className="subheadline">
                {pharmacy.address}, {pharmacy.town}
              </div>
              {pharmacy.kilometres != null && (
                <div className="caption secondary">
                  {pharmacy.kilometres < 1 ? `${Math.round(pharmacy.kilometres * 1000)} m` : `${pharmacy.kilometres.toFixed(1)} km`}
                  {pharmacy.kilometres <= 2 && ` · ${walkMinutes(pharmacy.kilometres)} min on foot`}
                </div>
              )}
            </div>
            <MapTrifold size={20} className="secondary" />
          </a>
        ))}
        {message.action === 'call112' && (
          <a className="prominent red" href="tel:112">
            <Phone size={18} weight="fill" /> Call 112
          </a>
        )}
        {message.action === 'useLocation' && (
          <button className="prominent" onClick={() => onLocation(message.pharmacyRequest)}>
            <NavigationArrow size={18} weight="fill" /> Use My Location
          </button>
        )}
        {message.action === 'reportToAIFA' && (
          <>
            <button className="prominent" onClick={showProtection}>
              <ShieldCheck size={18} weight="fill" /> Check Sellers with Protection
            </button>
            {message.source && (
              <a className="bordered" href={message.source.url} target="_blank" rel="noreferrer">
                <ChatCircleText size={18} /> Report an Offer to AIFA
              </a>
            )}
          </>
        )}
        {message.action === 'askYourDoctor' && (
          <div className="footnote bold tint" style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            <ClipboardText size={16} /> A Question for Your Doctor
          </div>
        )}
        {message.searchedIllness && (
          <button className="bordered" onClick={() => showMap(message.searchedIllness)}>
            <MapTrifold size={18} /> See on the Map
          </button>
        )}
        {message.source && message.action !== 'reportToAIFA' && <SourceLink source={message.source} />}
        {message.otherSources.map((source) => (
          <SourceLink key={source.url} source={source} />
        ))}
        {message.note && <div className="caption secondary">{message.note}</div>}
      </div>
    </div>
  );
}

/** Where the person writes: the question on top, then more options, where answers come from, and Send. */
function Composer({ draft, setDraft, canSend, send, options }) {
  const [isMenuShown, setMenuShown] = useState(false);
  const field = useRef(null);
  useEffect(() => {
    if (!field.current) return;
    field.current.style.height = 'auto';
    field.current.style.height = `${field.current.scrollHeight}px`;
  }, [draft]);
  return (
    <div className="composer" style={{ position: 'relative' }}>
      <textarea
        ref={field}
        rows={1}
        value={draft}
        placeholder="Ask anything…"
        onChange={(event) => setDraft(event.target.value)}
        onKeyDown={(event) => {
          if (event.key === 'Enter' && !event.shiftKey) {
            event.preventDefault();
            if (canSend) send();
          }
        }}
      />
      <div className="composer-row">
        <button aria-label="More" onClick={() => setMenuShown((shown) => !shown)} style={{ width: 32, height: 32, display: 'grid', placeItems: 'center' }}>
          <Plus size={22} />
        </button>
        <span style={{ flex: 1 }} />
        <span className="footnote">
          <span style={{ fontWeight: 500 }}>On-Device AI</span> <span className="secondary">Official Sources</span>
        </span>
        <button className="send" disabled={!canSend} onClick={send} aria-label="Send">
          <ArrowUp size={18} weight="bold" />
        </button>
      </div>
      {isMenuShown && (
        <>
          <div style={{ position: 'fixed', inset: 0, zIndex: 39 }} onClick={() => setMenuShown(false)} />
          <div className="menu" style={{ bottom: 'calc(100% + 8px)', left: 0 }}>
            {options.map((option, index) =>
              option === 'divider' ? (
                <hr key={index} />
              ) : (
                <button
                  key={option.title}
                  disabled={option.disabled}
                  onClick={() => {
                    setMenuShown(false);
                    option.action();
                  }}
                >
                  {option.title} {option.icon}
                </button>
              ),
            )}
          </div>
        </>
      )}
    </div>
  );
}

