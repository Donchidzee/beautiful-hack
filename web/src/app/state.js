import { useCallback, useEffect, useRef, useState } from 'react';
import { answer, message, pharmacyAnswer } from '../logic/assistant.js';
import { fromDictionary, illnessName, normalize } from '../logic/content.js';
import { searchTrials } from '../logic/trials.js';

export const distances = [
  { id: 'within100km', title: 'Close to Home, Within 100 km', limitKm: 100 },
  { id: 'within300km', title: 'Up to 300 km', limitKm: 300 },
  { id: 'anywhereInItaly', title: 'Anywhere in Italy', limitKm: null },
  { id: 'abroadToo', title: 'Abroad Too', limitKm: null },
];
export const distanceNamed = (id) => distances.find((distance) => distance.id === id) ?? distances[1];

/** The trial map's search, shared by the map, the treatment's details and the assistant's See on the Map. */
export function useTrials(content) {
  const [state, setState] = useState({ onlyRecruiting: true, result: null, illness: null, english: null, searching: false, message: null });
  const running = useRef(false);

  const search = useCallback(
    async (illness, known, onlyRecruiting) => {
      illness = illness?.trim();
      if (!illness || !content || running.current) return;
      running.current = true;
      setState((current) => ({ ...current, searching: true, message: null }));
      const english = known || fromDictionary(illness, content)?.english || illnessName(illness);
      const recruiting = onlyRecruiting ?? state.onlyRecruiting;
      try {
        const result = await searchTrials(english, recruiting, content.mappa.paroleGeneriche);
        const note =
          result.failures === 2
            ? "Can't reach the registries. Check your connection and try again."
            : result.places.length === 0
              ? `No open studies found for «${illness}». Try a broader name, or ask your doctor.`
              : null;
        setState((current) => ({ ...current, result, illness, english, searching: false, message: note, onlyRecruiting: recruiting }));
      } finally {
        running.current = false;
      }
    },
    [content, state.onlyRecruiting],
  );

  const setOnlyRecruiting = (onlyRecruiting) => {
    setState((current) => ({ ...current, onlyRecruiting }));
    if (state.illness) search(state.illness, state.english, onlyRecruiting);
  };

  const shows = (illness) => !!illness && normalize(illness) === normalize(state.illness ?? '');

  return { ...state, search, setOnlyRecruiting, shows };
}

/** The conversation: answers arrive after a short pause, like the app's «Thinking…». */
export function useAssistant(content, location) {
  const [messages, setMessages] = useState([]);
  const [thinking, setThinking] = useState(false);
  const conversation = useRef(0);

  const reply = async (pending) => {
    const id = conversation.current;
    setThinking(true);
    const [result] = await Promise.all([pending, new Promise((resolve) => setTimeout(resolve, 700))]);
    if (id !== conversation.current) return;
    setThinking(false);
    setMessages((current) => [...current, result]);
  };

  const ask = (text) => {
    const question = text.trim();
    if (!question || thinking || !content) return;
    setMessages((current) => [...current, message({ fromPerson: true, text: question })]);
    reply(Promise.resolve(answer(question, content, null)));
  };

  const answerWithLocation = (request) => {
    if (thinking || !content) return;
    setMessages((current) => [...current, message({ fromPerson: true, text: content.farmacie.usaPosizione })]);
    reply(
      location().then((point) =>
        point
          ? pharmacyAnswer('', content, point, { ...(request ?? {}), town: null, isOnFoot: request?.isOnFoot ?? false })
          : message({ text: content.farmacie.posizioneNegata, source: content.farmacie.fonte }),
      ),
    );
  };

  const startOver = () => {
    conversation.current += 1;
    setThinking(false);
    setMessages([]);
  };

  return { messages, thinking, ask, answerWithLocation, startOver };
}

const simulatedAd = 'Semaglutide originale senza ricetta, spedizione discreta. Ordina su WhatsApp: 89 €';

/** The protection, simulated: the web can't read the screen, so Turn On and Test Alert play the app's states. */
export function useProtection(notify) {
  const [isActive, setActive] = useState(false);
  const [blocksIllegalSites, setBlocks] = useState(true);
  const [threats, setThreats] = useState([]);
  const [isSimulating, setSimulating] = useState(false);
  const [flagged, setFlagged] = useState(0);

  const simulate = useCallback(() => {
    if (isSimulating) return;
    setSimulating(true);
    setTimeout(() => {
      const threat = {
        id: Date.now(),
        date: new Date(),
        title: 'Illegal Sale in Italy',
        shortTitle: 'Illegal Sale',
        detail: 'This medicine needs a prescription, so no one can sell it online in Italy.',
        seller: null,
        ad: simulatedAd,
      };
      setThreats((current) => [threat, ...current]);
      setFlagged((count) => count + 1);
      setSimulating(false);
      notify(threat);
    }, 5000);
  }, [isSimulating, notify]);

  const state = isSimulating ? 'simulating' : !isActive ? 'off' : 'on';
  return { isActive, setActive, blocksIllegalSites, setBlocks, threats, setThreats, isSimulating, simulate, flagged, state };
}

/** Measures an element's height, to inset the tabs above the dock like SwiftUI's safe area. */
export function useHeight() {
  const ref = useRef(null);
  const [height, setHeight] = useState(0);
  useEffect(() => {
    if (!ref.current) return;
    const observer = new ResizeObserver(([entry]) => setHeight(entry.target.getBoundingClientRect().height));
    observer.observe(ref.current);
    return () => observer.disconnect();
  }, []);
  return [ref, height];
}
