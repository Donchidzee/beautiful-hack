import { CaretLeft, CaretRight, CaretUpDown, MagnifyingGlass, PaperPlaneTilt, Stethoscope } from '@phosphor-icons/react';
import maplibregl from 'maplibre-gl';
import 'maplibre-gl/dist/maplibre-gl.css';
import { useEffect, useRef, useState } from 'react';
import { capitalized, careAdvice, list } from '../logic/content.js';
import { suggestions as illnessSuggestions, whereStudied } from '../logic/trials.js';
import { regionNamed } from '../logic/geo.js';
import { DoctorButton, trialsMessage } from './Doctor.jsx';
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
      attributionControl: false,
    });
    // Bottom left, like Apple Maps' Legal link: the doctor's button floats bottom right.
    instance.addControl(new maplibregl.AttributionControl({ compact: true }), 'bottom-left');
    // Collapsed to its (i) until tapped, so it never runs under the doctor's button.
    instance.on('load', () => container.current?.querySelector('.maplibregl-ctrl-attrib')?.classList.remove('maplibregl-compact-show'));
    instance.on('style.load', () => {
      for (const layer of instance.getStyle().layers) {
        if (layer.type === 'fill' && /water/.test(layer.id)) instance.setPaintProperty(layer.id, 'fill-color', '#bfe2f7');
        if (layer.type === 'line' && /waterway/.test(layer.id)) instance.setPaintProperty(layer.id, 'line-color', '#bfe2f7');
        // Places in Italian, like the rest of the app, where the map has an Italian name.
        if (layer.type === 'symbol' && JSON.stringify(layer.layout?.['text-field'] ?? '').includes('name')) {
          instance.setLayoutProperty(layer.id, 'text-field', ['coalesce', ['get', 'name:it'], ['get', 'name']]);
        }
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
      element.title = `${placeTitle(place)}: ${place.studies.length} ${place.studies.length === 1 ? 'studio' : 'studi'}`;
      element.addEventListener('click', () => onSelect(place));
      return new maplibregl.Marker({ element }).setLngLat([place.longitude, place.latitude]).addTo(map.current);
    });
  }, [places, onSelect]);

  return <div className="map" ref={container} />;
}

export function TrialsView({ trials, profile, isSelected, content, onContact }) {
  const [selected, setSelected] = useState(null);
  const [isSearchShown, setSearchShown] = useState(false);
  const [isListShown, setListShown] = useState(false);

  useEffect(() => {
    if (isSelected && !trials.result && !trials.searching && profile.illness) trials.search(profile.illness, profile.english);
  }, [isSelected]); // eslint-disable-line react-hooks/exhaustive-deps

  const illness = trials.illness ?? profile.illness;
  const total = (value, label) => (
    <div className="total">
      <div className="total-value">{value == null ? '–' : value.toLocaleString('it-IT')}</div>
      <div className="subheadline secondary">{label}</div>
    </div>
  );

  return (
    <>
      <TrialMap places={trials.result?.places ?? []} onSelect={setSelected} />
      <div className="map-header">
        <button className="glass illness-pill" onClick={() => setSearchShown(true)}>
          {!illness && <MagnifyingGlass size={20} weight="bold" />}
          {illness ? capitalized(illness) : 'Cerca una malattia'}
          <CaretUpDown size={18} weight="bold" />
        </button>
        <div className="glass totals">
          {trials.searching ? (
            <div className="subheadline" style={{ flex: 1, fontWeight: 500 }}>
              Cerco nei registri ufficiali…
            </div>
          ) : trials.message ? (
            <div className="subheadline" style={{ flex: 1, fontWeight: 500 }}>
              {trials.message}
            </div>
          ) : (
            <>
              {total(trials.result?.studies, 'Studi')}
              {total(trials.result?.sites, 'Centri')}
              {total(trials.result?.studiesInItaly, 'In Italia')}
            </>
          )}
          <button className="glass glass-button circle" style={{ width: 48, height: 48 }} disabled={!trials.result} onClick={() => setListShown(true)} aria-label="Dove si studia">
            <CaretRight size={20} weight="bold" />
          </button>
        </div>
      </div>

      <DoctorButton
        message={trialsMessage(trials.illness ?? profile.illness, trials.result)}
        onContact={onContact}
        style={{ right: 16, bottom: 'calc(var(--dock-height) + 12px)' }}
      />

      <SearchSheet open={isSearchShown} onClose={() => setSearchShown(false)} trials={trials} profile={profile} content={content} />
      <PlacesSheet open={isListShown} onClose={() => setListShown(false)} trials={trials} profile={profile} content={content} />
      <Sheet open={!!selected} onClose={() => setSelected(null)} title={selected && placeTitle(selected)} size="medium">
        {selected && <PlaceStudies place={selected} content={content} />}
      </Sheet>
    </>
  );
}

/** The country as the registries' Italian names give it: «Germania», not «Germany». */
const countryOf = (place) => place.countryName ?? place.country;
const placeTitle = (place) => (place.isWholeCountry ? countryOf(place) : `${place.name}, ${countryOf(place)}`);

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
    <Sheet open={open} onClose={onClose} title="Cerca una malattia">
      <div className="search-field">
        <MagnifyingGlass size={18} className="secondary" />
        <input
          className="field"
          autoFocus
          value={text}
          placeholder="Malattia, come sclerosi multipla"
          onChange={(event) => setText(event.target.value)}
          onKeyDown={(event) => event.key === 'Enter' && search(text)}
        />
      </div>
      <div className="list">
        {found.length > 0 ? (
          <Section footer="Nomi delle malattie dal dizionario dell'assistente e da Orphanet, CC BY 4.0.">
            {found.map((suggestion) => (
              <Row key={suggestion.name} onClick={() => search(suggestion.name, suggestion.english)}>
                <div>
                  <div>{suggestion.name}</div>
                  {suggestion.synonym && <div className="footnote secondary">Detta anche {suggestion.synonym}</div>}
                </div>
              </Row>
            ))}
          </Section>
        ) : (
          !text &&
          profile.illness && (
            <Section header="La tua malattia">
              <Row className="link" onClick={() => search(profile.illness, profile.english)}>
                {profile.illness}
              </Row>
            </Section>
          )
        )}
        <Section footer="Uno studio clinico è la via legale per provare una cura nuova, con i medici. Ai registri pubblici dell'EMA e di ClinicalTrials.gov va solo il nome inglese della malattia, mai niente su di te.">
          <Row>
            <span style={{ flex: 1 }}>Solo chi cerca pazienti</span>
            <Toggle on={trials.onlyRecruiting} onChange={trials.setOnlyRecruiting} label="Solo chi cerca pazienti" />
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
      title={place ? placeTitle(place) : capitalized(trials.illness ?? 'Studi clinici')}
      leading={
        place && (
          <button className="glass glass-button circle" onClick={() => setPlace(null)} aria-label="Indietro">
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
            <Section header="Luoghi">
              {places.slice(0, 80).map((candidate) => (
                <Row key={candidate.id} onClick={() => setPlace(candidate)}>
                  <span style={{ width: 12, height: 12, borderRadius: 6, flex: 'none', background: candidate.isRecruiting ? 'var(--blue)' : 'var(--gray)' }} />
                  <div style={{ flex: 1 }}>
                    <div className="headline">{candidate.isWholeCountry ? countryOf(candidate) : candidate.name}</div>
                    <div className="subheadline secondary">{candidate.isWholeCountry ? 'Tutto il paese' : countryOf(candidate)}</div>
                  </div>
                  <span className="subheadline secondary">{candidate.studies.length === 1 ? '1 studio' : `${candidate.studies.length} studi`}</span>
                  <CaretRight size={14} weight="bold" className="secondary" />
                </Row>
              ))}
            </Section>
          )}
          <Section footer={`Da ${list(content.mappa.fonti.map((source) => source.nome))}. Ai registri è andato solo il nome inglese della malattia, niente su di te. ${careAdvice}`}>
            <Row>
              <span style={{ flex: 1 }}>Solo chi cerca pazienti</span>
              <Toggle on={trials.onlyRecruiting} onChange={trials.setOnlyRecruiting} label="Solo chi cerca pazienti" />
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
    const where = place.isWholeCountry ? countryOf(place) : `${place.name} (${countryOf(place)})`;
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
            <div className="headline">{place.studies.length === 1 ? '1 studio qui' : `${place.studies.length} studi qui`}</div>
            {place.isWholeCountry && <div className="subheadline secondary">Il registro non dice in quale città: lo dice la pagina ufficiale di ogni studio.</div>}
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
              {detail('Fase', study.phase)}
              {detail('Malattia studiata', study.condition)}
              {detail('Età', study.ages)}
              {detail('Inizio', study.start)}
              <button className="prominent" onClick={() => send(study)}>
                <PaperPlaneTilt size={18} weight="fill" /> {copied === study.id ? 'Messaggio copiato' : 'Invia al medico'}
              </button>
            </div>
          </Section>
        ))}
      <Section footer={`Da ${list(content.mappa.fonti.map((source) => source.nome))}. Ai registri è andato solo il nome inglese della malattia, niente su di te. ${careAdvice}`}>
        <Row>
          <Stethoscope size={22} className="tint" style={{ flex: 'none' }} />
          <span className="subheadline">Se uno studio fa per te lo decide il tuo medico, con il centro dello studio. Porta il codice alla prossima visita.</span>
        </Row>
      </Section>
    </div>
  );
}
