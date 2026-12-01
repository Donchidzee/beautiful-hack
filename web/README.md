# FarmacoSicuro Web Simulator
The iPhone app's three tabs in the browser, to try design changes quickly before bringing them to SwiftUI.

```sh
cd web
npm install
npm run dev        # http://localhost:5173
```

| Folder | Contents |
|--------|----------|
| `src/app/` | The app inside the phone: `Dock.jsx` (the medicine's card and the tabs), `Assistant.jsx`, `Trials.jsx`, `Journey.jsx` (Details), `Protection.jsx`, `Sheets.jsx` (welcome and illness form), `theme.css` (iOS colours, type and glass) |
| `src/logic/` | The app's rules in JavaScript: the assistant's routing and answers, the trial search, the sample medicine's road |
| `src/sim/` | The iPhone 18 Pro around the app. Apple's frame image goes in `src/sim/frame/`, which stays out of git; without it a drawn bezel is used |

Light or dark follows the Mac. The sample medicine's step is in Details → ⋯, the illness in Details → Edit, and Test Alert on the Protection tab, as in the iPhone app.

- **Same data as the app**: the dev server serves `ios/FarmacoSicuro/Content/Data/`, so both read one copy
- **Same registries**: CTIS and ClinicalTrials.gov through the dev server's proxy, with the illness's English name only
- **Simulated**: the protection can't read a screen on the web, so Turn On and Test Alert play its states; the assistant shows the knowledge base's notes as written, as on an iPhone without the on-device model
