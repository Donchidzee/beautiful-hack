# Prossima Fermata: the Android prototype

The Android half of the prototype described in [`../README.md`](../README.md) (repository `cldnpl/Ultimo-Miglio-challenge-1`): Tappa, the
mascot, says where a new therapy is in four steps, follows it in an **Android 16 Live Update**, and answers questions
in «Chiedi a Tappa». Everything Tappa says comes from [`../shared/contenuti.json`](../shared/contenuti.json), the file
the iOS app reads too. The therapy is an example with test data («esempiomab»), and the screen says so.

## What the screens show
- **The onboarding** (first launch, full screen, before the tabs): a chat with Tappa from `onboarding` in the JSON.
  Tappa's lines arrive one at a time after a «…» (0.7 s), with its mood (festa at the start and the end, attesa for
  the questions, pensiero while confirming); four progress dots («Domanda n di 4» for screen readers) and «Salta» at
  the top; the answers are big buttons at the bottom. Four questions: for whom; the illness (typed, or «Non lo so ancora»: the text goes through the guards
  first, so an emergency gets the 112 and symptoms or medicines go back to the doctor; otherwise the on-device model or
  the dictionary finds the name and Tappa asks to confirm it); the region (the 20 regions in two columns, or
  «Preferisco non dirlo»); how far (without a region, `testoSenzaRegione` and only «In tutta Italia» / «Anche
  all'estero», `risposteSenzaRegione`, saving the original index). The reading question is gone for now: `testoGrande` stays in the profile (false)
  for a future settings screen, and the 1.3× font scaling is off. Then a summary card, the privacy line and «Inizia». The answers
  stay in the app's SharedPreferences on this phone; ⋮ › «Rifai le domande iniziali» deletes them and starts again.
- **«Per te»** at the top of the main tab: the illness and the region from the onboarding, «Se uno studio fa per te lo
  decide il tuo medico», the open studies found live in the public registry (how many in Italy, how many within the
  distance chosen, the nearest site and up to three links to the study pages), and a button that asks «C'è una cura
  per … ? Vivo in …» in the chat. Without
  an illness, `perTe.senzaMalattia` and a button that reopens the onboarding. The chat's first big question becomes
  «Cerca studi su …».
- **La tua cura** (main tab), top to bottom: the title and the small grey line «esempiomab · Esempio con dati di
  prova»; a card with the step's title in big type («In esame in Italia») and Tappa's sentence (`passi[].frase`) in a
  bubble that points at Tappa; Tappa standing on a four-station track (Studi, Europa, Italia, Disponibile), teal up to
  the current step; the `tempo` sentence in months («L'Europa l'ha autorizzata 7 mesi fa…», from the «Italia» step on);
  **one main button, «Cosa posso fare intanto?»**, which opens a sheet with `intanto` (the doctor, and three questions
  to bring to the visit); **one toggle, «Avvisami quando cambia»**, which starts and stops the Live Update; and, folded,
  «Come funziona il viaggio di una cura» with the eight official stops on a vertical line (passed, «Ora è qui», still
  to come) and the source. Demo controls («Passo successivo», «Ricomincia») hide in the ⋮ «Demo» menu.
- **Chiedi a Tappa** (second tab): the badge «Risposte dalle fonti ufficiali», Tappa's greeting and the suggested
  questions as big full-width buttons; short answers with «Fonte: …» in small text (the name opens the official page
  in the browser); for the guards, «Chiama il 112» (opens the dialer), «Segnala ad AIFA» (opens AIFA's page), or the
  note «Domanda da portare al medico» with the person's question. One column, text at least 17 sp.
- **On every screen**, at the bottom: «Tappa non è un medico: per ogni dubbio chiedi al medico o al farmacista. In
  emergenza chiama il 112.» with a red «Chiama il 112» button (the dialer with 112 typed; the person still decides).

## Accessibility (onboarding, as on iOS)
- **TalkBack**, with the texts of `onboarding.accessibilita`: each bubble is one node («Tappa dice: …», «Hai risposto:
  …»), Tappa's avatar is decorative, each new line of Tappa's is announced, questions are headings, «…» is «Tappa sta
  scrivendo», the dots are one node whose state is «Benvenuto» or «Domanda n di 4», «Salta» explains itself as its
  click label, the illness field has a label and a hint, the send icon is «Invia», the region grid and the 112 button
  are described, the summary card is one sentence.
- **Font size:** the app follows the system font scale (tested at 2.0); from 1.3 the regions are one per row and the
  two confirm buttons stack. «Testo grande» (off for now) could only raise the minimum, never fix the size.
- **Haptics:** a tick on every answer and on «Inizia» (CONFIRM, CLOCK_TICK before Android 11), REJECT when the
  emergency guard fires; the system's haptics setting is respected.
- **Reduce motion:** with animations off, Tappa does not bounce, «…» does not pulse and the chat does not scroll
  with an animation.
- **Touch targets** of at least 48 dp, source links included; every text colour passes AA (checked by
  `AccessibilitaTest`): text and outlines #0B6A57, white on #0E7C66, the emergency button white on #B81C1C.
- Debug check: `--ez a11yDump true --ei a11yDopo 3` logs every accessibility node (tag `A11y`), with the heading and
  state that `uiautomator dump` does not show.

## The chatbot's routing
`Instradatore.kt`, the same algorithm as the iOS app and `../shared/test/contenuti.test.js`: normalise the question
(lowercase, no accents, everything outside `a-z 0-9 % €` becomes a space, trimmed); the first guard whose pattern
matches wins; then `ricerca` («C'è una cura per…?»); otherwise the knowledge entry with the most keywords in the
question, ties to the first; otherwise `nonSo`. The guards always answer first, with their own text: the on-device
model never sees those questions.

## On-device AI and the live trial search (as on iOS)
- **Gemini Nano** (`ModelloSulTelefono.kt`, ML Kit GenAI Prompt API, AICore). Its status is asked once at launch
  (available, downloadable, downloading, unavailable) and the model is used only when it is available. `capisci` sends
  `ai.capisci` + `ai.capisciFormato` and accepts only a valid JSON object with a plain English term; if that fails it
  tries once more after 1.5 s, then falls back to `dizionario` (the longest Italian name found as a whole word).
  `riformula` rephrases a knowledge note with `ai.riformula`; the text is shown only if it passes `Malattia.ammessa`
  (at most 500 characters, nothing matching `vietate`, every number already in the note), with the caption
  «Riformulato dall'AI del telefono…»; otherwise the note itself. The chat badge says «con l'AI del telefono» only when
  the model is available.
- **ClinicalTrials.gov** (`Registro.kt`, API v2, the same query, fields and ordering as `Registro.swift`: one site per
  study, Italy first, then by distance from the region's capital). Only the illness's English term is sent: no region,
  no profile, no question. The chat's `ricerca` answer (`Ricerche.rispostaChat`) and the «Per te» card
  (`Ricerche.perTe`, with the distance chosen in the onboarding) use the `ricerca` and `perTe` texts.
- **No English term?** When neither the model nor `dizionario` has one, the registry is searched with the name as the
  person wrote it (gene names and acronyms such as CFTR work that way), `query.cond` then `query.term`; in the chat,
  the words after the `ricerca` phrase. No studies shows `ricerca.nessuno`; `ricerca.errore` is only for a network or
  HTTP failure. The written name is saved as `malattiaInglese` only if it returned studies.
- **«Cure autorizzate»** (`Trattamenti.kt`, as iOS `Trattamenti.swift`), between the studies and «Dove ci si cura»:
  `trattamenti.json` (EMA's authorised medicines joined with AIFA's open data on the ATC code, packaged at build time;
  indication texts without medicine names) counts the medicines whose indications contain the profile's English term
  as whole words, how many are on sale in Italy and how many are in class A or H; then `trattamenti.medico`, the
  `limite` note and the two sources. Without an English term, `senzaTermine`; with none found, `nessuno`. Counts only:
  no medicine is ever named.
- **«Dove ci si cura in Italia»** (`Dove.kt`), on the «Per te» card whenever the profile has an illness: the first
  `specialita` rule whose keyword is in the illness's name gives up to three official specialty codes; for each,
  `reparti.json` (the Ministry of Health's open data, packaged at build time like `contenuti.json`, no hospital names)
  gives how many hospitals have that ward in the person's region and the three towns with most, or the two nearest
  regions that have it; then `dove.medico` and the source. «1 ospedali» becomes «1 ospedale».
- **Onboarding:** after the guards, the illness goes to the model (with `ai.prefissoMalattia`) or the dictionary,
  Tappa repeats only the name (`Malattia.soloNome`, the iOS prefix rule), and the English term is saved with the
  profile. If it is missing, the «Per te» card asks the model or the dictionary later and saves it.
- ML Kit ships Google's datatransport for its usage logs; the app's manifest removes its upload backend, so those logs
  are dropped on the phone (logcat: «Transport backend 'cct' is not registered»).

## The Live Update (Android 16, API 36)
`LiveUpdate.kt`: an ongoing notification in the framework's `Notification.ProgressStyle`, channel «Strada di una
cura». Four equal segments (one per step), a point where one step ends and the next begins, the progress in the middle
of the current step, Tappa (`res/drawable/tappa.xml`) as the tracker icon. Title: the step («In esame in Italia»);
text: «esempiomab · autorizzata in Europa 7 mesi fa · dati di prova»; header line: «Chiedi al tuo medico»; status-bar
chip text: the step's short name. A change of step alerts once; tapping the notification opens the app. Before
Android 16 it falls back to a plain progress notification.

Promotion (the status-bar chip) has two different specs, and the app follows both:
- **Android 16 QPR2 (API 36.1) and later:** the notification must request promotion and must not be colorized. The
  app sets the extra `android.requestPromotedOngoing` by name (`setRequestPromotedOngoing()` and the constant are not in
  the android-36 stubs) and declares `POST_PROMOTED_NOTIFICATIONS` (in the SDK's 36.1 platform; ignored before). The
  person can switch Live Updates off per app in the system settings.
- **Android 16.0 (API 36.0), the emulator image `Pixel_8_API_36`:** `Notification.hasPromotableCharacteristics()` still
  wants a colorized notification, so the app calls `setColorized(true)` on 36.0 only (not a foreground service, so the
  colour is not painted). The per-app permission is off by default and Settings has no page for it.

On the 36.0 emulator, switch it on from the shell. `161` is `setCanBePromoted` on this system image only; take the uid
from the first command:

```sh
adb shell pm list packages -U it.prossimafermata.proto              # package:… uid:10226
adb shell service call notification 161 s16 it.prossimafermata.proto i32 10226 i32 1 i32 1
adb shell dumpsys notification --noredact | grep -A3 "pkg=it.prossimafermata.proto" | grep -m1 -o "flags=[A-Z_|]*"
```

The record then carries `PROMOTED_ONGOING`, but this image's System UI draws no chip: the Live Update looks like a
regular progress notification in the shade. To show the chip in a demo, use an API 36.1 image or a phone with Live
Updates.

## Build, test, install
Android Studio's JDK and the SDK with platform 36. The versions (AGP 8.13.2, Kotlin 2.4.21, Gradle 8.14.5, Compose
BOM 2026.03.00, lifecycle 2.10.0, coroutines 1.11.0) are the ones already in this machine's Gradle cache, so the
build runs with `--offline`.

```sh
cd prototipo/android
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ANDROID_HOME="$HOME/Library/Android/sdk"
./gradlew :app:assembleDebug :app:testDebugUnitTest --offline -q
```

- `app/build.gradle.kts` copies `../shared/contenuti.json` into a generated assets folder at every build (task
  `copiaContenuti`, wired with `androidComponents`): there is no copy of the file in this folder.
- The JVM tests read the same file: `ProveTest` runs every entry of `prove` through the Kotlin routing (one JUnit case
  each, the same cases Node checks); `RicercaTest` covers `soloNome`, the dictionary, the model's JSON (valid, broken,
  empty), `ammessa`, the registry's JSON on a small fixture, distances and both searches with a fake registry;
  `LogicaTest` covers normalisation, the guards' actions, the routing's offline `ricerca`
  answer, the forbidden phrases, the months and the current official stop; `OnboardingTest` the illness answer through
  the guards (symptoms, 112), saving and resetting the profile, the demo string and the home's search questions.

Install and drive it from the terminal (the launch extras exist for demos and checks):

```sh
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell pm grant it.prossimafermata.proto android.permission.POST_NOTIFICATIONS
adb shell am start -n it.prossimafermata.proto/.MainActivity --ez avvia true     # start the Live Update
adb shell cmd statusbar expand-notifications
adb shell am start -n it.prossimafermata.proto/.MainActivity --ez avanza true    # next step, notification updated
adb shell "am start -n it.prossimafermata.proto/.MainActivity --es domanda 'Posso partecipare a uno studio?'"
```

`adb shell` splits the command again on the phone: a text with spaces needs the outer double quotes and the inner
single quotes, as in the last line.

| Extra | Effect |
|---|---|
| `--ez avvia true` / `--ez ferma true` | start / stop the Live Update («Avvisami quando cambia») |
| `--ez avanza true` | next step (the Live Update follows if it is on) |
| `--ei avanzaDopo 6` | next step after 6 seconds, also with the app in the background |
| `--ez ricomincia true` / `--ei passo 3` | back to the example's step / a given step (0–3) |
| `--es schermata chat` | open the chat (`cura` for the main tab) |
| `--es domanda '…'` | open the chat and ask (quoting as above) |
| `--ez intanto true` / `--ez dettagli true` | open «Cosa posso fare intanto?» / the official stops |
| `--ez rifaiOnboarding true` | delete the saved answers and start the onboarding again |
| `--es onboardingDemo '…'` | start the onboarding and play the four answers, about 1.2 s per step, then «Inizia» |

The demo string has four parts separated by `|` (a fifth is ignored), matched to the JSON's options, for example
`adb shell "am start -n it.prossimafermata.proto/.MainActivity --es onboardingDemo 'Per me|sclerosi multipla|Campania|Fino a 300 km'"`.

## The challenge's rules, by design
No analytics, no account, no keys. The INTERNET permission serves one request: the illness's English term to the
public trial registry. Only the step, the «avvisami» switch and the onboarding's
answers are saved, on the phone; the chat is never stored. No brand or company names; the example is labelled as test data. No eligibility
judgement and no advice on medicines: those questions go to the guards, which send the person to the doctor, the
pharmacist, AIFA or the 112. The doctor and the 112 are on every screen and in the notification.

## Files
- `app/src/main/java/it/prossimafermata/proto/`: `MainActivity.kt` (launch extras), `ProtoViewModel.kt` (state),
  `Contenuti.kt` (the JSON's model), `Instradatore.kt` (routing), `Viaggio.kt` (months, current stop), `LiveUpdate.kt`,
  `Profilo.kt` (the onboarding's profile, its storage, the illness check, the demo string), `Malattia.kt` (the model's
  JSON, the dictionary, `soloNome`, `ammessa`), `ModelloSulTelefono.kt` (Gemini Nano), `Registro.kt` (the registry
  client and the regions), `Ricerche.kt` (the chat and «Per te» searches), `Dove.kt` (wards per region), `Trattamenti.kt` (authorised medicines, counts).
- `…/ui/`: `App.kt` (tabs, footer, links), `OnboardingScreen.kt`, `LaTuaCura.kt` (main screen, sheet, details), `Chat.kt`, `Mascotte.kt` (Tappa
  drawn in Compose, with the four moods), `Tema.kt`.
- `app/src/main/res/drawable/`: `tappa.xml` (the mascot for the notification and the launcher icon), `ic_notifica.xml`
  (small icon), the tab icons.
- `app/src/test/java/it/prossimafermata/proto/`: `ProveTest.kt`, `LogicaTest.kt`, `OnboardingTest.kt`,
  `RicercaTest.kt`, `DoveTest.kt`, `TrattamentiTest.kt`, `CoordinateTest.kt`, `AccessibilitaTest.kt`; `app/src/test/resources/registro.json` (the registry fixture).
