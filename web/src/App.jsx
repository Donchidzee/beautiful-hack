import { useState } from 'react';
import FarmacoApp from './app/FarmacoApp.jsx';
import { Device } from './sim/Device.jsx';

const emptyProfile = { illness: null, english: null, region: null, distance: 'within300km' };

const stored = (key, fallback) => {
  try {
    return JSON.parse(localStorage.getItem(key)) ?? fallback;
  } catch {
    return fallback;
  }
};
const store = (key, value) => {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {
    // Private windows: the app still works, it just forgets.
  }
};

/** Always light, whatever the Mac is set to. The app's dark colours stay in theme.css for later. */
const theme = 'light';

/** Use My Location: the browser's own location, which stays in the browser. */
const locate = () =>
  new Promise((resolve) => {
    if (!navigator.geolocation) return resolve(null);
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => resolve({ latitude: coords.latitude, longitude: coords.longitude }),
      () => resolve(null),
      { timeout: 10000 },
    );
  });

/** FarmacoSicuro on an iPhone 18 Pro. Everything else is set inside the app, as on the iPhone. */
export default function App() {
  const [stage, setStage] = useState(2);
  const [profile, setProfileState] = useState(() => stored('farmacosicuro.profile', emptyProfile));
  const [isWelcomeShown, setWelcomeShownState] = useState(() => !stored('farmacosicuro.welcomeSeen', false));
  /** The protection's Live Activity in the Dynamic Island, set by the app. */
  const [activity, setActivity] = useState(null);

  const sim = {
    theme,
    stage,
    setStage,
    profile,
    setProfile: (value) => {
      setProfileState(value);
      store('farmacosicuro.profile', value);
    },
    locate,
    isWelcomeShown,
    setWelcomeShown: (shown) => {
      setWelcomeShownState(shown);
      if (!shown) store('farmacosicuro.welcomeSeen', true);
    },
    onActivity: setActivity,
  };

  // The public web app fills the screen like any site: no phone around it. «?frame» shows the iPhone 18 Pro, for demos.
  if (!new URLSearchParams(window.location.search).has('frame')) {
    return (
      <div className="public" style={{ '--safe-top': 'max(12px, env(safe-area-inset-top))', '--safe-bottom': 'max(10px, env(safe-area-inset-bottom))' }}>
        <div className="public-screen">
          <header className="public-brand">
            <strong>FarmacoSicuro</strong>
            <span>Where the medicine you're waiting for is, where your illness is studied, and how to buy medicines online safely. Official sources only; nothing leaves your device.</span>
          </header>
          <FarmacoApp sim={sim} />
        </div>
      </div>
    );
  }
  return (
    <div className="shell">
      <Device theme={theme} activity={activity}>
        <FarmacoApp sim={sim} />
      </Device>
    </div>
  );
}
