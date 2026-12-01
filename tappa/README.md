# Tappa: the mascot that tracks the road of a cure (iOS Live Activity, Android Live Update, chatbot, trial map)

Layout: `ios/` (SwiftUI, XcodeGen: `cd ios && xcodegen generate`), `android/` (Kotlin, Compose: `cd android &&
./gradlew assembleDebug`), `shared/` (the texts and data both apps read, and their Node test: `node --test shared/test/`).
`shared/farmacie.json` and `shared/luoghi.json` were built from the Ministry of Health's register of pharmacies (open
data, IODL 2.0) with `shared/strumenti/farmacie.mjs` and `luoghi.mjs`.

**Status: Tappa began as a technical spike written on 30 November 2026, before the event; the nearby pharmacies and
the trial map were written on 1 December.** The event FAQ says «non puoi presentare codice o prototipi sviluppati
prima»: the code from 30 November is shown or reused **only if the organisers confirm it is allowed**.

## What it does
- **«Tappa», the mascot**, tells you where a new therapy is, like a parcel tracker, in four steps: **Studi → Europa →
  Italia → Disponibile**. The eight official stops (studies, EMA, European approval, AIFA, Gazzetta Ufficiale, Region,
  authorised centre, your doctor) and the sources are one tap away, in «Come funziona il viaggio di una cura».
- **On the lock screen and in the Dynamic Island** (iOS Live Activity) and **in the Android 16 Live Update** (a progress
  notification whose moving marker is the mascot): the step, the months since the European approval, «chiedi al tuo
  medico».
- **«Chiedi a Tappa», the chatbot:** safety guards first (emergency → 112; doses and therapy changes, diagnosis,
  eligibility, buying online → the doctor, the pharmacist or AIFA), then short answers from a knowledge base built on
  the organisers' resources, with the source. On iPhones with Apple Intelligence an on-device model rephrases the
  answer from that note only; its text is checked (no forbidden phrase, no number that isn't in the note) and falls
  back to the note. Nothing leaves the phone.
- **«Studi sulla mappa» (added on 1 December), after the EMA trial map (trialmap.ema.europa.eu):** a third tab.
  The person writes an illness (prefilled from the onboarding); the on-device model (or the dictionary) turns it into
  the registries' English and the app asks two official public registries, live: **CTIS** (EMA, every trial
  authorised in the EU) and **ClinicalTrials.gov** (NIH, worldwide, with each site's point). «Solo studi che cercano
  pazienti» is on by default. The map opens on Italy: yellow dots look for patients, dark blue dots don't right now;
  CTIS sites in Italy are placed on their town (`shared/luoghi.json`), elsewhere grouped by country like the EMA map's
  «View sites by: Country». A dot opens its studies: code and registry, status, phase in plain Italian, condition,
  ages, start date and **«Manda al tuo medico»** (a ready message with the registry and the code). **No links to a
  study or a therapy and no third-party links to follow**: sources are named in plain text. A ClinicalTrials.gov study
  counts only if its conditions or keywords name the illness (the registry's synonyms reach further); when CTIS finds
  nothing for the full term, its specific words are tried one by one («ampulla of vater» → «vater»).
- **«Dove si studia», on the home, from the same search as the map:** Tappa on four steps (nel mondo, in Europa, in
  Italia, vicino a te, within the distance chosen in the onboarding), so the home and the map always agree: studies only
  in France and the USA → «In Europa», never «Italia». Never a title, sponsor, product, investigator or hospital name (rule 2); never whether the person fits
  (rule 7): «se uno studio fa per te lo decide il tuo medico» (rule 8). Only the illness's English name leaves the
  phone. The chat's «C'è una cura per…?» answers have a «Vedi sulla mappa» button.
- **«Dov'è la farmacia più vicina?» (added on 1 December):** in the person's own words («mi serve un farmacista a
  Bologna», «quali farmacie raggiungo a piedi?»), understood by rules and, when present, by the on-device model
  (Foundation Models on iPhone, Gemini Nano on Android). The Ministry of Health's register of pharmacies
  (`shared/farmacie.json`, built by `shared/strumenti/farmacie.mjs`) is searched on the phone by the town in the
  question or, after «Usa la mia posizione», by distance, with minutes on foot and a map link. The position never
  leaves the phone. No names (companies, chains, owners), no ranking, no «where to buy»: «Farmacia» and the address,
  sorted by distance, then «chiedi al farmacista» and the 112. Points shared by 3+ pharmacies in the register are
  placeholders (246 in Rome) and are dropped, so a distance is never wrong; those pharmacies are still found by town.
- **«C'è una cura per…?» searches the open trials** (iOS): the on-device model turns the person's words into the standard
  medical term in English (MeSH), the app asks the public ClinicalTrials.gov API for studies that are recruiting or about
  to, and answers with the number in Italy, the countries elsewhere and the nearest centre to the region named in the
  question, then «se uno studio fa per te lo decide il tuo medico». Only the illness's English name leaves the phone;
  sponsors and titles are never requested. Known limit: the on-device model is weak on rare medical terms; a stronger
  model for this one step is the next decision.
- **The example uses test data:** active ingredient «esempiomab», dates invented, labelled «Esempio con dati di prova».

## UX rules (both platforms): simple and clear first
1. **The main screen answers one question, «A che punto è la cura?», in one plain sentence** said by Tappa, with the
   step's title in big type (for example «In esame in Italia»).
2. **Four steps, like a parcel tracker** (`passi` in the JSON), with the mascot on the current one. No agency names,
   no «rimborso», no «mediana» on the main screen: those words live in the details.
3. **One main button: «Cosa posso fare intanto?»** → the doctor (`intanto`: one sentence and three questions to bring
   to the visit). **One secondary action: «Avvisami quando cambia»** (the Live Activity or Live Update).
4. **Time in months, not days:** «L'Europa l'ha autorizzata 7 mesi fa. In Italia di solito ci vuole poco più di un
   anno.» (`tempo`, shown from the «Italia» step on).
5. **Details collapsed:** «Come funziona il viaggio di una cura» opens the eight official stops and the source.
6. **The example label is small and grey** under the title; demo controls hide in a «Demo» menu, never on the screen.
7. **Chat:** big question buttons first, short answers, the source in small text, and «Tappa non è un medico… 112»
   always at the bottom.
8. Text at least 17 pt, strong contrast, one column, everything within reach of one thumb.

## Shared content, one source of truth
[`shared/contenuti.json`](shared/contenuti.json): the stops, the mascot's lines, the guards (regular expressions on
normalised text), the forbidden phrases, the knowledge base with sources, the suggested questions and the test
questions. Both apps load the same file; `node --test prototipo/shared/test/contenuti.test.js` checks the routing and the challenge's
rules on it.

Routing algorithm (identical on every platform): normalise the question (lowercase, no accents, every character
outside `a-z 0-9 % €` becomes a space, trimmed); the first guard whose pattern matches wins; then the registry-search pattern (`ricerca`: «C'è una cura per…?»),
which on iOS searches ClinicalTrials.gov live and on Android, offline for now, says where open trials are listed and
marks the question «Domanda da portare al medico»; otherwise the knowledge entry whose keywords (normalised the same
way) appear most often in the question, ties to the first; otherwise «nonSo». The same test questions run in Node
(`prototipo/shared/test/`), in the iOS app (`-autotest YES`) and in the Android JVM tests.

## The mascot (same on both platforms)
An original character: a small round metro car seen from the front. Body: rounded rectangle, teal `#0E7C66` with a
lighter top `#14A085`; two big square-rounded white windows as eyes with dark pupils `#1F2937`; a small smile; pink
cheeks `#F7A1A1`; a dark pantograph on top `#374151`; two dark wheels under the body. Moods by step (`umore`): `pensiero`
(pupils up), `attesa` (neutral), `viaggio` (neutral, small motion lines), `festa` (closed happy eyes, big smile).

## Run it
- iOS (Xcode 26 or later, XcodeGen): `cd prototipo/ios && xcodegen generate && open ProssimaFermata.xcodeproj`.
  Launch arguments for demos: `-avviaLive YES` starts the Live Activity, `-avanzaDopo 6` moves to the next step after
  6 seconds even in the background (the Dynamic Island shows the alert), `-schermata chat` opens the chatbot,
  `-domanda "…"` asks a question, `-autotest YES` runs the test questions and prints the results.
- Android (Android Studio, compileSdk 36): see `android/README.md`.
