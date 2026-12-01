import { ChatsCircle, CheckCircle, MapTrifold, Pill, ShieldCheck } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { route } from '../logic/assistant.js';
import { fromDictionary, illnessName } from '../logic/content.js';
import { regions } from '../logic/geo.js';
import { suggestions as illnessSuggestions } from '../logic/trials.js';
import { distances } from './state.js';
import { HalfShield, Row, Section, Sheet } from './ui.jsx';

/** What FarmacoSicuro does, on first launch. */
export function WelcomeSheet({ open, onClose }) {
  const rows = [
    [<Pill size={30} />, 'Follows Your Treatment', 'Shows where a new medicine is on its way to you, from the studies to your doctor.'],
    [<MapTrifold size={30} />, 'Finds Clinical Trials', 'Shows where your illness is studied, from the official European and US registries.'],
    [<ChatsCircle size={30} />, 'Answers From Official Sources', 'Ask anything about a new treatment. Your doctor always has the last word.'],
    [<ShieldCheck size={30} />, 'Stops Illegal Sites', 'Checks shops and ads in any app against the official lists, and warns you before you buy.'],
  ];
  return (
    <Sheet open={open} onClose={onClose} leading={<span />}>
      <div style={{ padding: '8px 32px 120px', display: 'flex', flexDirection: 'column', gap: 32 }}>
        <div style={{ textAlign: 'center', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 12 }}>
          <span className="tint">
            <HalfShield size={64} />
          </span>
          <div className="large-title">FarmacoSicuro</div>
          <div className="title3 secondary">Follows the medicine you're waiting for, and warns you before you buy from an illegal seller.</div>
        </div>
        {rows.map(([icon, title, detail]) => (
          <div key={title} style={{ display: 'flex', gap: 16 }}>
            <span className="tint" style={{ width: 40, flex: 'none', display: 'grid', justifyItems: 'center' }}>
              {icon}
            </span>
            <div>
              <div className="headline">{title}</div>
              <div className="secondary">{detail}</div>
            </div>
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', left: 32, right: 32, bottom: 'calc(var(--safe-bottom) + 16px)' }}>
        <button className="prominent full" onClick={onClose}>
          Continue
        </button>
      </div>
    </Sheet>
  );
}

/** The illness, the region and how far the person could travel, like a Health form. Never symptoms or a name. */
export function ProfileSheet({ open, onClose, profile, onSave, content }) {
  const [draft, setDraft] = useState(profile);
  const [text, setText] = useState(profile.illness ?? '');
  const [chosen, setChosen] = useState(null);
  const [found, setFound] = useState([]);
  const [warning, setWarning] = useState(null);

  useEffect(() => {
    if (open) {
      setDraft(profile);
      setText(profile.illness ?? '');
      setChosen(null);
      setWarning(null);
    }
  }, [open]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    let current = true;
    if (chosen?.name === text) setFound([]);
    else illnessSuggestions(text, content).then((names) => current && setFound(names));
    return () => {
      current = false;
    };
  }, [text, chosen, content]);

  const choices = draft.region ? distances : distances.filter((distance) => !distance.limitKm);

  const save = () => {
    const written = text.trim();
    const saved = { ...draft };
    if (!written) {
      saved.illness = null;
      saved.english = null;
    } else {
      const guard = route(written, content).guard;
      if (guard) {
        setWarning(guard.id === 'emergenza' ? 'emergency' : 'notAnIllness');
        return;
      }
      if (chosen?.name === written) {
        saved.illness = chosen.name;
        saved.english = chosen.english;
      } else {
        saved.illness = illnessName(written);
        saved.english = fromDictionary(written, content)?.english ?? null;
      }
    }
    onSave(saved);
    onClose();
  };

  const footer =
    warning === 'emergency'
      ? "If it's an emergency, call 112 now."
      : warning === 'notAnIllness'
        ? "FarmacoSicuro can't tell an illness from symptoms: that's your doctor's job. If your doctor told you its name, write it here."
        : 'Write it as your doctor names it. Only its English name goes to the public trial registries, never anything about you.';

  return (
    <Sheet
      open={open}
      onClose={onClose}
      title="Your Illness"
      trailing={
        <button className="prominent" style={{ minHeight: 44 }} onClick={save}>
          Save
        </button>
      }
    >
      <div className="list">
        <Section header="Your Illness" footer={footer}>
          <Row>
            <input className="field" value={text} placeholder="For example, sclerosi multipla" onChange={(event) => (setText(event.target.value), setWarning(null))} />
          </Row>
          {found.map((suggestion) => (
            <Row key={suggestion.name} onClick={() => (setChosen(suggestion), setText(suggestion.name))}>
              <div>
                <div>{suggestion.name}</div>
                {suggestion.synonym && <div className="footnote secondary">Also called {suggestion.synonym}</div>}
              </div>
            </Row>
          ))}
        </Section>
        {warning === 'emergency' && (
          <Section>
            <a className="row" href="tel:112" style={{ color: 'var(--red)' }}>
              Call 112
            </a>
          </Section>
        )}
        <Section footer="To find the studies and the wards nearest to you.">
          <Row>
            Region
            <select
              className="value"
              style={{ border: 0, background: 'none', textAlign: 'right' }}
              value={draft.region ?? ''}
              onChange={(event) => {
                const region = event.target.value || null;
                setDraft((current) => ({ ...current, region, distance: !region && ['within100km', 'within300km'].includes(current.distance) ? 'anywhereInItaly' : current.distance }));
              }}
            >
              <option value="">Prefer Not to Say</option>
              {regions.map((region) => (
                <option key={region.name}>{region.name}</option>
              ))}
            </select>
          </Row>
        </Section>
        <Section header="How Far Could You Travel?">
          {choices.map((distance) => (
            <Row key={distance.id} onClick={() => setDraft((current) => ({ ...current, distance: distance.id }))}>
              <span style={{ flex: 1 }}>{distance.title}</span>
              {draft.distance === distance.id && <CheckCircle size={22} weight="fill" className="tint" />}
            </Row>
          ))}
        </Section>
      </div>
    </Sheet>
  );
}
