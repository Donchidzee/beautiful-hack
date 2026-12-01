import { ArrowCounterClockwise, CheckCircle, Circle, DotsThree, Export, MapTrifold, PencilSimple, Plus, Question, SkipForward, TestTube } from '@phosphor-icons/react';
import { useEffect, useState } from 'react';
import { careAdvice, list } from '../logic/content.js';
import { regionNamed } from '../logic/geo.js';
import { stages, stops, stopStatus, treatmentLines, wardLines } from '../logic/journey.js';
import { whereStudied } from '../logic/trials.js';
import { distanceNamed } from './state.js';
import { Row, Section, Sheet } from './ui.jsx';

/** The four steps as one bar, like a parcel tracker. */
function Progress({ stage }) {
  return (
    <div>
      <div style={{ display: 'flex', gap: 4 }}>
        {stages.map((step, index) => (
          <span key={step.id} style={{ flex: 1, height: 8, borderRadius: 4, background: index <= stage ? 'var(--blue)' : 'var(--fill3)' }} />
        ))}
      </div>
      <div style={{ display: 'flex', gap: 4, marginTop: 8 }}>
        {stages.map((step, index) => (
          <span key={step.id} className="caption" style={{ flex: 1, textAlign: 'center', fontWeight: index === stage ? 700 : 400, color: index === stage ? 'var(--label)' : 'var(--label2)' }}>
            {step.short}
          </span>
        ))}
      </div>
    </div>
  );
}

function StopRow({ stop, status }) {
  const icon =
    status === 'done' ? (
      <CheckCircle size={24} weight="fill" className="tint" />
    ) : status === 'current' ? (
      <span style={{ width: 22, height: 22, margin: 1, borderRadius: 11, border: '2px solid var(--blue)', display: 'grid', placeItems: 'center' }}>
        <span style={{ width: 12, height: 12, borderRadius: 6, background: 'var(--blue)' }} />
      </span>
    ) : (
      <Circle size={24} className="secondary" />
    );
  return (
    <Row style={{ alignItems: 'flex-start' }}>
      <span style={{ flex: 'none', marginTop: 1 }}>{icon}</span>
      <div>
        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
          <span className="headline">{stop.title}</span>
          {status === 'current' && (
            <span className="caption bold" style={{ color: '#fff', background: 'var(--blue)', borderRadius: 999, padding: '2px 8px' }}>
              Now
            </span>
          )}
        </div>
        <div className="subheadline secondary">{stop.detail}</div>
      </div>
    </Row>
  );
}

/** What the open data say about the person's illness. No study, medicine or hospital is ever named. */
function IllnessSections({ profile, trials, content, showMap, editProfile }) {
  const [treatments, setTreatments] = useState([]);
  const [wards, setWards] = useState([]);
  const illness = profile.illness;
  const english = profile.english ?? (trials.shows(illness) ? trials.english : null);
  const region = regionNamed(profile.region);

  useEffect(() => {
    if (!illness) return;
    treatmentLines(english, illness).then(setTreatments);
    wardLines(illness, region, content.specialita).then(setWards);
  }, [illness, english, profile.region]); // eslint-disable-line react-hooks/exhaustive-deps

  if (!illness) {
    return (
      <Section header="For Your Illness">
        <Row>Add your illness, as your doctor names it, to see where it's studied and where it's looked after in Italy.</Row>
        <Row className="link" onClick={editProfile}>
          <Plus size={20} /> Add Your Illness
        </Row>
      </Section>
    );
  }
  const summary = trials.shows(illness) && trials.result && whereStudied(trials.result, illness, region, distanceNamed(profile.distance).limitKm, content.doveSiStudia.europa);
  return (
    <>
      <Section header="Where It's Studied" footer="A clinical trial is the legal way to try a new treatment. Whether one is right for you is up to your doctor, with the study's centre.">
        {trials.searching ? (
          <Row className="secondary">Searching the official registries…</Row>
        ) : summary ? (
          <>
            <Row>
              <div>
                <div className="headline">{summary.title}</div>
                <div style={{ margin: '4px 0' }}>{summary.detail}</div>
                <div className="footnote secondary">{summary.count}</div>
              </div>
            </Row>
            <Row className="link" onClick={showMap}>
              <MapTrifold size={22} /> See on the Map
            </Row>
          </>
        ) : (
          <Row className="secondary">{trials.message ?? '…'}</Row>
        )}
      </Section>
      <Section
        header="Authorised Treatments"
        footer={`Counts the medicines authorised across Europe, from ${list(content.trattamenti.fonti.map((source) => source.nome))}. Which treatment is right for you is up to your doctor.`}
      >
        {treatments.map((line) => (
          <Row key={line}>{line}</Row>
        ))}
      </Section>
      <Section header="Where Care Is in Italy" footer={`From ${content.dove.fonte.nome}. Which centre is right for you is up to your doctor.`}>
        {wards.map((line) => (
          <Row key={line}>{line}</Row>
        ))}
      </Section>
    </>
  );
}

/** The medicine's whole road, like a Health detail page. */
export function JourneySheet({ open, onClose, facts, stage, setStage, profile, trials, content, showMap, editProfile }) {
  const [isMenuShown, setMenuShown] = useState(false);
  useEffect(() => {
    if (open && profile.illness && !trials.shows(profile.illness)) trials.search(profile.illness, profile.english);
  }, [open, profile.illness]); // eslint-disable-line react-hooks/exhaustive-deps

  const step = stages[stage];
  return (
    <Sheet
      open={open}
      onClose={onClose}
      title="Your Treatment"
      trailing={
        <div style={{ position: 'relative' }}>
          <button className="glass glass-button circle" aria-label="Demo" onClick={() => setMenuShown((shown) => !shown)}>
            <DotsThree size={24} weight="bold" />
          </button>
          {isMenuShown && (
            <>
              <div style={{ position: 'fixed', inset: 0, zIndex: 39 }} onClick={() => setMenuShown(false)} />
              <div className="menu" style={{ top: 52, right: 0 }}>
                <button disabled={stage >= stages.length - 1} onClick={() => (setStage(stage + 1), setMenuShown(false))}>
                  Show Next Step <SkipForward size={18} />
                </button>
                <button onClick={() => (setStage(facts.firstStage), setMenuShown(false))}>
                  Start Over <ArrowCounterClockwise size={18} />
                </button>
              </div>
            </>
          )}
        </div>
      }
    >
      <div className="list">
        <div style={{ padding: '4px 4px 0' }}>
          <div className="subheadline bold secondary" style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            <TestTube size={18} /> {facts.medicine} · Sample Data
          </div>
          <div className="large-title" style={{ marginTop: 8 }}>
            {step.title}
          </div>
          <div className="title3 secondary" style={{ marginTop: 8 }}>
            {step.detail}
          </div>
          <div style={{ marginTop: 24 }}>
            <Progress stage={stage} />
          </div>
        </div>

        {facts.days != null && (
          <Section
            header="Waiting Time"
            footer={`${facts.timeSentence} Every medicine has its own timing, so no one can predict the day for a single one. The usual wait is Italy's median in the EFPIA Patients W.A.I.T. Indicator 2025.`}
          >
            <Row>
              European Approval <span className="value">{facts.approval.toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' })}</span>
            </Row>
            <Row>
              Days Since <span className="value">{facts.days}</span>
            </Row>
            <Row>
              Usual Wait in Italy <span className="value">{facts.usualWait} days</span>
            </Row>
          </Section>
        )}

        <Section header="The Official Stops">
          {stops.map((stop) => (
            <StopRow key={stop.id} stop={stop} status={stopStatus(stop, stage)} />
          ))}
        </Section>

        <Section header="Meanwhile" footer="The questions are in Italian, ready for your doctor.">
          <Row>Talk to your doctor. They know your history, and whether there are open clinical trials or other routes the law provides.</Row>
          {facts.questions.map((question) => (
            <Row key={question}>
              <Question size={22} className="tint" style={{ flex: 'none' }} /> {question}
            </Row>
          ))}
          <Row className="link" onClick={() => navigator.clipboard?.writeText(facts.questions.map((question) => `• ${question}`).join('\n'))}>
            <Export size={22} /> Share the Questions
          </Row>
        </Section>

        <IllnessSections profile={profile} trials={trials} content={content} showMap={showMap} editProfile={editProfile} />

        <Section header="Your Illness" footer={`Stays on your iPhone. Only the illness's English name goes to the public trial registries. ${careAdvice}`}>
          <Row>
            Illness <span className="value">{profile.illness ?? 'Not Added'}</span>
          </Row>
          <Row>
            Region <span className="value">{profile.region ?? 'Not Shared'}</span>
          </Row>
          <Row>
            Travel <span className="value">{distanceNamed(profile.distance).title}</span>
          </Row>
          <Row className="link" onClick={editProfile}>
            <PencilSimple size={20} /> Edit
          </Row>
        </Section>
      </div>
    </Sheet>
  );
}
