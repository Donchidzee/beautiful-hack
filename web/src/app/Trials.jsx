import { CaretLeft, CaretRight, CaretUpDown, MagnifyingGlass, PaperPlaneTilt, Stethoscope } from '@phosphor-icons/react';
import maplibregl from 'maplibre-gl';
import 'maplibre-gl/dist/maplibre-gl.css';
import { useEffect, useRef, useState } from 'react';
import { capitalized, careAdvice, list } from '../logic/content.js';
import { suggestions as illnessSuggestions, whereStudied } from '../logic/trials.js';
import { regionNamed } from '../logic/geo.js';
import { distanceNamed } from './state.js';
import { Row, Section, Sheet, Toggle } from './ui.jsx';

/** A muted map like Apple Maps': OpenFreeMap's light style with blue water. Italy first. */
function TrialMap({ places, onSelect }) {
  const container = useRef(null);
  const map = useRef(null);
  const markers = useRef([]);

  useEffect(() => {
    const instance = new maplibregl.Map({
      container: container.current,
      style: 'https://tiles.openfreemap.org/styles/positron',
      center: [12.6, 42.0],
      zoom: 4.75,
      attributionControl: { compact: true },
    });
    instance.on('style.load', () => {
      for (const layer of instance.getStyle().layers) {
        if (layer.type === 'fill' && /water/.test(layer.id)) instance.setPaintProperty(layer.id, 'fill-color', '#bfe2f7');
        if (layer.type === 'line' && /waterway/.test(layer.id)) instance.setPaintProperty(layer.id, 'line-color', '#bfe2f7');
      }
    });
    const resize = new ResizeObserver(() => instance.resize());
    resize.observe(container.current);
    map.current = instance;
    return () => {
      resize.disconnect();
      instance.remove();
    };
  }, []);

  useEffect(() => {
    markers.current.forEach((marker) => marker.remove());
    markers.current = places.map((place) => {
      const size = Math.min(40, 16 + place.studies.length * 2) + (place.isWholeCountry ? 8 : 0);
      const element = document.createElement('div');
      element.className = 'dot';
      Object.assign(element.style, { width: `${size}px`, height: `${size}px`, background: place.isRecruiting ? 'var(--blue)' : 'var(--gray)' });
      if (place.isWholeCountry || place.studies.length > 1) element.textContent = place.studies.length;
      element.title = `${place.isWholeCountry ? place.country : `${place.name}, ${place.country}`}: ${place.studies.length} ${place.studies.length === 1 ? 'study' : 'studies'}`;
      element.addEventListener('click', () => onSelect(place));
      return new maplibregl.Marker({ element }).setLngLat([place.longitude, place.latitude]).addTo(map.current);
    });
  }, [places, onSelect]);

  return <div className="map" ref={container} />;
}

export function TrialsView({ trials, profile, isSelected, content }) {
  const [selected, setSelected] = useState(null);
  const [isSearchShown, setSearchShown] = useState(false);
  const [isListShown, setListShown] = useState(false);

  useEffect(() => {
    if (isSelected && !trials.result && !trials.searching && profile.illness) trials.search(profile.illness, profile.english);
  }, [isSelected]); // eslint-disable-line react-hooks/exhaustive-deps

  const illness = trials.illness ?? profile.illness;
  const total = (value, label) => (
    <div className="total">
      <div className="total-value">{value == null ? '–' : value.toLocaleString('en')}</div>
      <div className="subheadline secondary">{label}</div>
    </div>
  );

  return (
    <>
      <TrialMap places={trials.result?.places ?? []} onSelect={setSelected} />
      <div className="map-header">
        <button className="glass illness-pill" onClick={() => setSearchShown(true)}>
          {!illness && <MagnifyingGlass size={20} weight="bold" />}
          {illness ? capitalized(illness) : 'Search an Illness'}
          <CaretUpDown size={18} weight="bold" />
        </button>
        <div className="glass totals">
          {trials.searching ? (
            <div className="subheadline" style={{ flex: 1, fontWeight: 500 }}>
              Searching the official registries…
            </div>
          ) : trials.message ? (
            <div className="subheadline" style={{ flex: 1, fontWeight: 500 }}>
              {trials.message}
            </div>
          ) : (
            <>
              {total(trials.result?.studies, 'Studies')}
              {total(trials.result?.sites, 'Sites')}
              {total(trials.result?.studiesInItaly, 'In Italy')}
            </>
          )}
          <button className="glass glass-button circle" style={{ width: 48, height: 48 }} disabled={!trials.result} onClick={() => setListShown(true)} aria-label="Where It's Studied">
            <CaretRight size={20} weight="bold" />
          </button>
        </div>
      </div>

      <SearchSheet open={isSearchShown} onClose={() => setSearchShown(false)} trials={trials} profile={profile} content={content} />
      <PlacesSheet open={isListShown} onClose={() => setListShown(false)} trials={trials} profile={profile} content={content} />
      <Sheet open={!!selected} onClose={() => setSelected(null)} title={selected && placeTitle(selected)} size="medium">
        {selected && <PlaceStudies place={selected} content={content} />}
      </Sheet>
    </>
  );
}

const placeTitle = (place) => (place.isWholeCountry ? place.country : `${place.name}, ${place.country}`);

/** Pick the illness to look for, with names suggested while typing, like the EMA's trial map. */
function SearchSheet({ open, onClose, trials, profile, content }) {
  const [text, setText] = useState('');
  const [found, setFound] = useState([]);
  useEffect(() => {
    let current = true;
    illnessSuggestions(text, content).then((names) => current && setFound(names));
    return () => {
      current = false;
    };
  }, [text, content]);
  const search = (illness, english) => {
    if (!illness.trim()) return;
    trials.search(illness, english);
    setText('');
    onClose();
  };
  return (
    <Sheet open={open} onClose={onClose} title="Search an Illness">
      <div className="search-field">
        <MagnifyingGlass size={18} className="secondary" />
        <input
          className="field"
          autoFocus
          value={text}
          placeholder="Illness, such as sclerosi multipla"
          onChange={(event) => setText(event.target.value)}
          onKeyDown={(event) => event.key === 'Enter' && search(text)}
        />
      </div>
      <div className="list">
        {found.length > 0 ? (
          <Section footer="Illness names from the assistant's dictionary and Orphanet, CC BY 4.0.">
            {found.map((suggestion) => (
              <Row key={suggestion.name} onClick={() => search(suggestion.name, suggestion.english)}>
                <div>
                  <div>{suggestion.name}</div>
                  {suggestion.synonym && <div className="footnote secondary">Also called {suggestion.synonym}</div>}
                </div>
              </Row>
            ))}
          </Section>
        ) : (
          !text &&
          profile.illness && (
            <Section header="Your Illness">
              <Row className="link" onClick={() => search(profile.illness, profile.english)}>
                {profile.illness}
              </Row>
            </Section>
          )
        )}
        <Section footer="A clinical trial is the legal way to try a new treatment, with doctors. Only the illness's English name goes to the EMA's and ClinicalTrials.gov's public registries, never anything about you.">
          <Row>
            <span style={{ flex: 1 }}>Only Studies Looking for Patients</span>
            <Toggle on={trials.onlyRecruiting} onChange={trials.setOnlyRecruiting} label="Only Studies Looking for Patients" />
          </Row>
        </Section>
      </div>
    </Sheet>
  );
}

/** Every place on the map, Italy first and then by number of studies, under how close the studies are. */
function PlacesSheet({ open, onClose, trials, profile, content }) {
  const [place, setPlace] = useState(null);
  const result = trials.result;
  const summary = result && trials.illness && whereStudied(result, trials.illness, regionNamed(profile.region), distanceNamed(profile.distance).limitKm, content.doveSiStudia.europa);
  const places = [...(result?.places ?? [])].sort(
    (a, b) => (a.country === 'Italy') !== (b.country === 'Italy') ? (a.country === 'Italy' ? -1 : 1) : b.studies.length - a.studies.length || placeTitle(a).localeCompare(placeTitle(b)),
  );
  return (
    <Sheet
      open={open}
      onClose={() => {
        setPlace(null);
        onClose();
      }}
      title={place ? placeTitle(place) : capitalized(trials.illness ?? 'Clinical Trials')}
      leading={
        place && (
          <button className="glass glass-button circle" onClick={() => setPlace(null)} aria-label="Back">
            <CaretLeft size={20} weight="bold" />
          </button>
        )
      }
    >
      {place ? (
        <PlaceStudies place={place} content={content} />
      ) : (
        <div className="list">
          {summary && (
            <div className="section" style={{ padding: '0 4px' }}>
              <div className="title2">{summary.title}</div>
              <div style={{ marginTop: 6 }}>{summary.detail}</div>
              <div className="footnote secondary" style={{ marginTop: 6 }}>
                {summary.count}
              </div>
            </div>
          )}
          {places.length > 0 && (
            <Section header="Places">
              {places.slice(0, 80).map((candidate) => (
                <Row key={candidate.id} onClick={() => setPlace(candidate)}>
                  <span style={{ width: 12, height: 12, borderRadius: 6, flex: 'none', background: candidate.isRecruiting ? 'var(--blue)' : 'var(--gray)' }} />
                  <div style={{ flex: 1 }}>
                    <div className="headline">{candidate.isWholeCountry ? candidate.country : candidate.name}</div>
                    <div className="subheadline secondary">{candidate.isWholeCountry ? 'Whole country' : candidate.country}</div>
                  </div>
                  <span className="subheadline secondary">{candidate.studies.length === 1 ? '1 study' : `${candidate.studies.length} studies`}</span>
                  <CaretRight size={14} weight="bold" className="secondary" />
                </Row>
              ))}
            </Section>
          )}
          <Section footer={`From ${list(content.mappa.fonti.map((source) => source.nome))}. Only the illness's English name went to the registries, nothing about you. ${careAdvice}`}>
            <Row>
              <span style={{ flex: 1 }}>Only Studies Looking for Patients</span>
              <Toggle on={trials.onlyRecruiting} onChange={trials.setOnlyRecruiting} label="Only Studies Looking for Patients" />
            </Row>
          </Section>
        </div>
      )}
    </Sheet>
  );
}

/** The studies at one place, with a ready message in Italian for the doctor: the registry and the code, never a link. */
function PlaceStudies({ place, content }) {
  const [copied, setCopied] = useState(null);
  const send = async (study) => {
    const where = place.isWholeCountry ? place.country : `${place.name} (${place.country})`;
    const text = content.mappa.messaggioMedico
      .replace('{registro}', content.mappa.registri[study.registry] ?? study.registry)
      .replace('{codice}', study.code)
      .replace('{luogo}', where);
    if (navigator.share) await navigator.share({ text }).catch(() => {});
    else await navigator.clipboard?.writeText(text);
    setCopied(study.id);
  };
  const detail = (label, value) =>
    value && (
      <div>
        <div className="caption secondary">{label}</div>
        <div className="subheadline">{value}</div>
      </div>
    );
  return (
    <div className="list">
      <Section>
        <Row>
          <div>
            <div className="headline">{place.studies.length === 1 ? '1 study here' : `${place.studies.length} studies here`}</div>
            {place.isWholeCountry && <div className="subheadline secondary">The registry doesn't say which town: each study's official page does.</div>}
          </div>
        </Row>
      </Section>
      {[...place.studies]
        .sort((a, b) => b.isRecruiting - a.isRecruiting)
        .map((study) => (
          <Section key={study.id}>
            <div className="row" style={{ flexDirection: 'column', alignItems: 'stretch', gap: 10 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline' }}>
                <span className="headline" style={{ fontVariantNumeric: 'tabular-nums', userSelect: 'text' }}>
                  {study.code}
                </span>
                <span className="caption secondary">{study.registry}</span>
              </div>
              <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                <span style={{ width: 10, height: 10, borderRadius: 5, background: study.isRecruiting ? 'var(--blue)' : 'var(--gray)' }} />
                <span className="subheadline bold">{study.status}</span>
              </div>
              {detail('Phase', study.phase)}
              {detail('Illness Studied', study.condition)}
              {detail('Ages', study.ages)}
              {detail('Start', study.start)}
              <button className="prominent" onClick={() => send(study)}>
                <PaperPlaneTilt size={18} weight="fill" /> {copied === study.id ? 'Message Copied' : 'Send to Your Doctor'}
              </button>
            </div>
          </Section>
        ))}
      <Section footer={`From ${list(content.mappa.fonti.map((source) => source.nome))}. Only the illness's English name went to the registries, nothing about you. ${careAdvice}`}>
        <Row>
          <Stethoscope size={22} className="tint" style={{ flex: 'none' }} />
          <span className="subheadline">Whether a study is right for you is up to your doctor, with the study's centre. Bring the code to your next visit.</span>
        </Row>
      </Section>
    </div>
  );
}
