# FarmacoSicuro
An assistant on your iPhone that sees the medicine ads and shops on your screen, and warns you before you buy from an illegal seller.

<br>

## The Idea
- **Problem**: 69% of Italians have bought medicine online, but only 43% of illegal ads get recognised
- **Solution**: FarmacoSicuro reads your screen on the iPhone, checks every shop and ad against the official lists, and warns you in the Dynamic Island before you buy. An on-device assistant explains why, and shows step by step how a medicine reaches you legally in Italy

<br>

## The Challenge
Beautiful Hack 2026, December 1: **Farmaci Online Sicuri – il clic giusto**. The goal of the day: «affidarsi sempre ai canali di vendita legali».
| The challenge asks | FarmacoSicuro |
|--------------------|---------------|
| **«far riconoscere in modo semplice se una farmacia online è autorizzata»** | Checks every shop on screen against the list of authorised sellers, and the Dynamic Island turns red on an illegal one |
| **«aiutare a valutare offerte, annunci e messaggi sui social prima di comprare»** | Reads ads in any app, and the assistant explains the verdict in plain Italian |
| **«sensibilizzare giovani e famiglie sui rischi dei canali non autorizzati»** | Percorso shows how a medicine gets approved in Italy, and why the legal channel is worth the wait |

<br>

## How It Works
- **It sees what you see.** A ReplayKit broadcast extension reads the screen of every app, about once every second and a half
- **The rules decide.** A Swift rules engine checks each shop and ad against AIFA's medicines and the authorised online sellers
- **The AI explains.** Apple's on-device model answers questions, and never decides a verdict
- **Nothing leaves your iPhone.** No account, no server, no tracking
- **A person has the last word.** Every warning ends with «Hai un dubbio? Chiedi al farmacista o al medico. In emergenza chiama il 112.»

<br>

## The Rules
| Verdict | When |
|---------|------|
| **Vendita illegale in Italia** | A prescription medicine is for sale online, on any site |
| **Sito che si spaccia per una farmacia autorizzata** | The address hides an authorised one inside a longer one |
| **Indirizzo sospetto** | The address is one or two letters, or the ending, away from an authorised one |
| **Venditore non verificato** | A medicine is for sale on a site that isn't on the list |
| **Venditore autorizzato** | The site is on the list |
Warning signs, such as «senza ricetta», orders in a chat, crypto payments and anonymous shipping, come with the verdict. A brand that's also an everyday word counts only beside a dose, a form or a medical word. Medicines are named by their active ingredient, never by a trade name.

<br>

## Built and Simulated
- **Built**: the screen reader, the rules engine on the official lists, the Live Activity, the on-device assistant and the approval journey
- **Simulated**: «Prova una simulazione» checks a made-up ad with the real rules, so the Dynamic Island turns red on stage without reading the screen

<br>

## Try It
1. **Open** `FarmacoSicuro.xcodeproj` in Xcode 27
2. **Run** on an iPhone with iOS 26 or later. The screen reader doesn't run in Simulator
3. **Protect**: Protezione › «Attiva la protezione», then open an ad. Or tap «Prova una simulazione» and leave the app
```sh
swift test                                # the rules engine's tests, without Xcode
sh scripts/check.sh                       # Swift 6 check of the three targets, data races included
python3 scripts/build_official_lists.py   # rebuild the official lists in Rules/Data
```

<br>

## The Official Lists
- **AIFA**: 160,079 authorised packs, 10,513 medicines and 3,184 active ingredients, each with its supply regime. The script downloads them. CC BY 4.0
- **Authorised online sellers**: the Ministry of Health's site blocks scripts, so save its national list once from [its search page](https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm) into `data/raw/`, in a file whose name starts with `ministero-`. Until then, the app uses the open data of Regione Puglia: 92 sellers

<br>

## Project Layout
Each target owns a folder, and Xcode adds every file saved in it.
| Path | Role |
|------|------|
| `FarmacoSicuro/` | The app: Protezione, Assistente and Percorso |
| `ScreenReader/` | The broadcast upload extension that reads the screen |
| `LiveActivity/` | The Dynamic Island and the Lock Screen |
| `Rules/` | The rules engine and the official lists, for the app and the screen reader |
| `Shared/` | The protection state and the Live Activity, for all three targets |
| `Configuration/` | The extensions' Info.plist files |
| `RulesTests/`, `Package.swift` | The rules engine's tests |
| `scripts/` | The official lists' build and the Swift 6 check |

<br>

## The Challenge Rules
| Rule | How FarmacoSicuro follows it |
|------|------------------------------|
| **Non commerciali** | No business model, ads, sales or marketing data |
| **Senza marchi** | Names the active ingredient, never a trade name |
| **Open source** | Public on GitHub under a non-commercial licence |
| **Nel rispetto delle regole** | Never helps get a prescription medicine: selling one online is always illegal |
| **Nessuna vetrina** | Checks channels only: no products, prices or where to buy |
| **Fonti ufficiali, nessuna accusa** | Checks sellers only against official lists. Warnings stay on your iPhone, and the demo uses a made-up ad |
| **Non diagnostiche** | Checks shops and ads, never people or symptoms |
| **Accanto al medico e al farmacista** | Sends every doubt to the pharmacist, the doctor or 112 |
| **Nessun intervento sui farmaci** | Never suggests, compares or doses a medicine |
| **Dati aperti o sintetici** | Uses official open data only. No real health data |

<br>

## Resources
From the challenge's «Risorse utili»:
- **EFPIA Patients W.A.I.T. Indicator 2025**: [the study](https://www.efpia.eu/media/mnfdwzax/efpia-patients-wait-indicator-2025.pdf) and [the press release](https://www.efpia.eu/news-events/the-efpia-view/statements-press-releases/patients-in-europe-waiting-longer-for-new-medicines-as-inequality-grows-between-member-states/)
- **AIFA**: [Contrasto al crimine farmaceutico](https://www.aifa.gov.it/it/web/guest/contrasto-al-crimine-farmaceutico)
- **AIFA**: [Farmaci contraffatti: sei annunci online illeciti su dieci non vengono riconosciuti](https://www.aifa.gov.it/-/farmaci-contraffatti-sei-annunci-online-illeciti-su-dieci-non-vengono-riconosciuti)
- **Ministero della Salute**: [Autorizzazione alla vendita online di medicinali senza obbligo di prescrizione (SOP)](https://www.salute.gov.it/new/it/tema/farmacie/autorizzazione-alla-vendita-line/)
- **Gazzetta Ufficiale**: [D.Lgs. 19 febbraio 2014, n. 17](https://www.gazzettaufficiale.it/eli/id/2014/03/07/14G00027/sg), against falsified medicines in the legal supply chain
- **ClinicalTrials.gov**: [clinical studies worldwide](https://www.clinicaltrials.gov/)
- **Accademia dei Pazienti**: [La ricerca siamo noi](https://laricercasiamonoi.accademiadeipazienti.org/)
- **Fortune Italia**: [Farmaci innovativi, in Italia oltre un anno di attesa dopo l'ok Ue](https://www.fortuneita.com/2026/05/20/farmaci-innovativi-italia-tempi-attesa-ue/)
- **Il Sole 24 Ore**: [Innovative drugs: almost 400 days to get them in Italia](https://en.ilsole24ore.com/art/innovative-drugs-almost-400-days-to-have-them-in-italia-and-now-the-trump-effect-is-feared-AIhr1s9C)

<br>

## License
[PolyForm Noncommercial 1.0.0](LICENSE): use, study and share it, never for commercial purposes.
