# FarmacoSicuro
Warns you before you buy medicine from an illegal seller, in any app on your iPhone.

<br>

## The Idea
- **Problem**: 69% of Italians have bought medicine online, but only 43% of illegal ads are recognized as illegal
- **Solution**: FarmacoSicuro reads your screen on your iPhone, checks every shop and ad against Italy's official lists, and warns you in the Dynamic Island before you buy

<br>

## The Challenge
Beautiful Hack 2026, December 1: **Farmaci Online Sicuri – il clic giusto**.
| The challenge asks | FarmacoSicuro |
|--------------------|---------------|
| **«far riconoscere in modo semplice se una farmacia online è autorizzata»** | Checks every shop on screen against the list of authorized sellers |
| **«aiutare a valutare offerte, annunci e messaggi sui social prima di comprare»** | Reads ads in any app, including Instagram, TikTok, and WhatsApp, and says why one is illegal |
| **«sensibilizzare giovani e famiglie sui rischi dei canali non autorizzati»** | Explains in plain words how to spot an illegal pharmacy and how the protection works |

<br>

## How It Works
- **It sees what you see.** A broadcast extension reads the screen of any app, about every second and a half
- **The rules decide.** A Swift rules engine checks each shop and ad against AIFA's medicines and the authorized online sellers. No AI is involved
- **Nothing leaves your iPhone.** There's no account, no server, and no tracking
- **You stay in control.** If a site is flagged by mistake, you can mark it as safe
- **A person has the last word.** Every warning ends with “Not sure? Ask your pharmacist or doctor. In an emergency, call 112.”

<br>

## The Verdicts
| Verdict | When |
|---------|------|
| **Illegal Sale in Italy** | A prescription medicine is for sale online, on any site |
| **Site Posing as an Authorized Pharmacy** | The address hides an authorized one inside a longer one |
| **Suspicious Address** | The address is one or two letters, or the ending, away from an authorized one |
| **Unverified Seller** | A medicine is for sale on a site that isn't on the list |
| **Authorized Seller** | The site is on the list |
Medicines are named by their active ingredient, never by their brand.

<br>

## Try It
1. **Open** `FarmacoSicuro.xcodeproj` in Xcode 27
2. **Run** on an iPhone with iOS 26 or later. The screen reader doesn't run in Simulator
3. **Protect**: tap Turn On Protection, then open an ad. On stage, tap Test Alert and leave the app: a made-up ad is checked with the real rules
```sh
swift test                                # test the rules engine, without Xcode
sh scripts/check.sh                       # check the three targets in Swift 6, data races included
python3 scripts/build_official_lists.py   # rebuild the official lists
```

<br>

## The Official Lists
- **AIFA**: 160,079 authorized packs, 10,513 medicines, and 3,184 active ingredients, each with whether it needs a prescription. CC BY 4.0
- **Authorized online sellers**: the Ministry of Health's site blocks scripts, so save its national list once from [its search page](https://www.salute.gov.it/LogoCommercioElettronico/CercaSitoEComm) into `data/raw/`, in a file whose name starts with `ministero-`. Until then, the app uses the 92 sellers in Regione Puglia's open data

<br>

## Project Layout
| Folder | Contents |
|--------|----------|
| `FarmacoSicuro/` | The app: the protection, the threat history, and the articles |
| `ScreenReader/` | The broadcast upload extension that reads the screen |
| `LiveActivity/` | The Dynamic Island and the Lock Screen |
| `Rules/` | The rules engine and the official lists |
| `Shared/` | The protection's state, shared by all three targets |
| `RulesTests/` | The rules engine's tests |
| `scripts/` | The official lists' build and the Swift 6 check |

<br>

## The Challenge Rules
| Rule | How FarmacoSicuro follows it |
|------|------------------------------|
| **Non commerciali** | No business model, ads, sales, or marketing data |
| **Senza marchi** | Names the active ingredient, never a brand |
| **Open source** | The code is on GitHub |
| **Nel rispetto delle regole** | Never helps get a prescription medicine |
| **Nessuna vetrina** | Checks channels only: no products, prices, or places to buy |
| **Fonti ufficiali, nessuna accusa** | Checks sellers only against official lists. Warnings stay on your iPhone |
| **Non diagnostiche** | Checks shops and ads, never people or symptoms |
| **Accanto al medico e al farmacista** | Sends every doubt to a pharmacist, a doctor, or 112 |
| **Nessun intervento sui farmaci** | Never suggests, compares, or doses a medicine |
| **Dati aperti o sintetici** | Uses official open data only, and no real health data |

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
