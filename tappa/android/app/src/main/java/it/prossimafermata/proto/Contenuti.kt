package it.prossimafermata.proto

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/**
 * The content shared with the iOS prototype: prototipo/shared/contenuti.json, copied into the assets at build time.
 * Field names follow the JSON; fields this app doesn't use are ignored.
 */
@Serializable
data class Contenuti(
    val avvertenza: String,
    val mascotte: DatiMascotte,
    val esempio: Esempio,
    val passi: List<Passo>,
    val tempo: String,
    val riferimento: Riferimento,
    val intanto: Intanto,
    val dettagliTitolo: String,
    val tappe: List<Fermata>,
    val guardie: List<Guardia>,
    val ricerca: Ricerca? = null,
    val farmacie: DatiFarmacie? = null,
    val mappa: DatiMappa? = null,
    val doveSiStudia: DatiDoveSiStudia? = null,
    val widget: DatiWidget? = null,
    val vietate: String,
    val conoscenza: List<Voce>,
    val nonSo: String,
    val suggerimenti: List<String>,
    val prove: List<Prova> = emptyList(),
    val onboarding: DatiOnboarding? = null,
    /** Italian illness names → the registry's English terms: the fallback when the on-device model is not there. */
    val dizionario: Map<String, String> = emptyMap(),
    val ai: DatiAi? = null,
    /** «Dove ci si cura in Italia»: ordered rules, the illness's words → official specialty codes. */
    val specialita: List<RegolaSpecialita> = emptyList(),
    val dove: DatiDove? = null,
    val trattamenti: DatiTrattamenti? = null,
) {
    companion object {
        private val json = Json { ignoreUnknownKeys = true }
        fun da(testo: String): Contenuti = json.decodeFromString<Contenuti>(testo)
    }
}

@Serializable data class Fonte(val nome: String, val url: String)

/**
 * «Dove si studia»: the home's tracker (Nel mondo → In Europa → In Italia → Vicino a te), computed from the same
 * places the trial map shows ([DoveSiStudia]). `titoli` and `frasi` are indexed by the level, 0 (no open study) to 4.
 */
/** The home-screen widget and the guide that explains how to add it (TappaWidget, ui/LaTuaCura.kt). */
@Serializable data class DatiWidget(
    val nome: String,
    val descrizione: String,
    val vuoto: String,
    val aggiornato: String,
    val apri: String,
    val guidaTitolo: String,
    val guidaIntro: String,
    val iphone: List<String>,
    val android: List<String>,
    val aggiungiOra: String,
    /** «Oppure, a mano:» before the steps, when the phone can add the widget with one tap. */
    val aMano: String = "",
    val nota: String,
)

@Serializable data class DatiDoveSiStudia(
    val titolo: String,
    val passi: List<String>,
    val titoli: List<String>,
    val frasi: List<String>,
    val conteggio: String,
    val cerca: String,
    val errore: String,
    val medico: String,
    /** English country names (as in luoghi.json) that count as Europe. */
    val europa: List<String>,
)

/** «Studi sulla mappa»: texts, status and phase labels, sources ([StudiMappa]). Shared with iOS and the Node test. */
@Serializable data class DatiMappa(
    val tab: String,
    val titolo: String,
    val intro: String,
    val campo: String,
    val esempio: String,
    val cerca: String,
    val soloAperti: String,
    val studi: String,
    val centri: String,
    val legendaAperto: String,
    val legendaAltro: String,
    val caricamento: String,
    val cercato: String,
    val nessuno: String,
    val errore: String,
    val nonCapito: String,
    val unoQui: String,
    val tantiQui: String,
    val paeseNota: String,
    val codice: String,
    val fase: String,
    val eta: String,
    val inizio: String,
    val condizione: String,
    /** No longer shown: Tappa never opens a study's page (no links to trials or third parties). */
    val apri: String = "",
    val medico: String,
    val condividi: String,
    val messaggioMedico: String,
    val privacy: String,
    val vediMappa: String,
    val stati: Map<String, String>,
    val fasi: Map<String, String>,
    val fonti: List<Fonte>,
    /** Words too generic to search CTIS with alone («cancer», «disease»…): see [StudiMappa.paroleCtis]. */
    val paroleGeneriche: List<String> = emptyList(),
    /** Suggestions while typing: their sources, a heading for TalkBack, «detto anche: {sinonimo}». */
    val suggerimentiFonte: String = "",
    val suggerimentiAiuto: String = "",
    val ancheDetto: String = "",
)

/** «Dov'è la farmacia più vicina?»: texts and limits, shared with iOS and the Node test ([Farmacie]). */
@Serializable data class DatiFarmacie(
    val schema: String,
    val aPiediSchema: String,
    val preposizioni: List<String>,
    val nonComuni: List<String>,
    val aPiediKm: Double,
    val raggioKm: Double,
    val quante: Int,
    val vicine: String,
    val vicineAPiedi: String,
    val lontaneAPiedi: String,
    val comune: String,
    val comuneVicine: String,
    val tempo: String,
    val chiediLuogo: String,
    val luogoNonTrovato: String,
    val posizioneNegata: String,
    val nessunaVicina: String,
    val chiusura: String,
    val privacy: String,
    val usaPosizione: String,
    val capisci: String,
    val capisciFormato: String,
    val fonte: Fonte,
)

@Serializable data class DatiMascotte(val nome: String, val saluto: String)

/** The simulated therapy: invented name and dates, [passo] is the step it starts from. */
@Serializable data class Esempio(val principioAttivo: String, val etichetta: String, val okEuropeo: String, val passo: Int)

/** One of the four steps on the main screen, like a parcel tracker; [tappe] are the official stops it groups. */
@Serializable data class Passo(
    val id: String,
    val breve: String,
    val titolo: String,
    val umore: String,
    val tappe: List<String>,
    val frase: String,
)

@Serializable data class Riferimento(val giorni: Int, val testo: String, val dettaglio: String, val fonte: Fonte)

@Serializable data class Intanto(val titolo: String, val testo: String, val domande: List<String>)

/** One of the eight official stops, shown in «Come funziona il viaggio di una cura». */
@Serializable data class Fermata(val id: String, val breve: String, val titolo: String, val testo: String, val umore: String)

@Serializable data class Guardia(
    val id: String,
    val schema: String,
    val risposta: String,
    val azione: String? = null,
    val fonte: Fonte? = null,
    val altreFonti: List<Fonte> = emptyList(),
)

/** «C'è una cura per…?»: a live search of the public trial registry, with these texts. */
@Serializable data class Ricerca(
    val schema: String,
    val fonte: Fonte,
    val nessuno: String = "",
    val allargo: String = "",
    val italia: String = "",
    val estero: String = "",
    val vicino: String = "",
    val vicinoZona: String = "",
    val chiediRegione: String = "",
    val chiusura: String = "",
    val privacy: String = "",
    val nonCapito: String = "",
    val errore: String = "",
)

/** The instructions for the on-device model (Gemini Nano). */
@Serializable data class DatiAi(
    val capisci: String,
    val capisciFormato: String,
    val riformula: String,
    val prefissoMalattia: String,
)

@Serializable data class Voce(val id: String, val parole: List<String>, val risposta: String, val fonte: Fonte? = null, val altreFonti: List<Fonte> = emptyList())

@Serializable data class Prova(val domanda: String, val atteso: String)

/** The first-launch chat with Tappa: five questions, answers kept on the phone only. */
@Serializable data class DatiOnboarding(
    val intro: List<String>,
    val iniziamo: String,
    val salta: String,
    val domande: List<DomandaOnboarding>,
    val commenti: Map<String, String>,
    val conferma: String,
    val confermaSi: String,
    val confermaNo: String,
    val nonCapita: String,
    val sintomi: String,
    val fine: String,
    val riepilogo: String,
    val inizia: String,
    val privacy: String,
    val perTe: PerTe,
    val accessibilita: AccessibilitaOnboarding = AccessibilitaOnboarding(),
) {
    fun domanda(id: String): DomandaOnboarding = domande.first { it.id == id }
}

/** What TalkBack says in the onboarding (onboarding.accessibilita), the same strings as iOS VoiceOver. */
@Serializable data class AccessibilitaOnboarding(
    val tappaDice: String = "{testo}",
    val haiRisposto: String = "{testo}",
    val progresso: String = "{n} / {totale}",
    val benvenuto: String = "",
    val scrive: String = "",
    val saltaAiuto: String = "",
    val campoMalattia: String = "",
    val campoAiuto: String = "",
    val invia: String = "",
    val regioniAiuto: String = "",
    val chiama112: String = "",
    val riepilogo: String = "",
)

@Serializable data class DomandaOnboarding(
    val id: String,
    val testo: String,
    val aiuto: String? = null,
    val risposte: List<String>,
    /** The distance question without a region: another wording and only some answers (indexes into [risposte]). */
    val testoSenzaRegione: String? = null,
    val risposteSenzaRegione: List<Int>? = null,
)

/** The «Per te» card on the home: the live search on the person's illness. */
@Serializable data class PerTe(
    val titoli: List<String>,
    val medico: String,
    val senzaMalattia: String,
    val aggiungi: String,
    val cerca: String = "",
    val trovati: String = "",
    val entro: String = "",
    val nessunoItalia: String = "",
    val nessuno: String = "",
    val vicino: String = "",
    val vicinoZona: String = "",
    val senzaTermine: String = "",
)

@Serializable data class RegolaSpecialita(val parole: List<String>, val codici: List<String>)

@Serializable data class DatiDove(
    val titolo: String,
    val reparti: String,
    val riga: String,
    val rigaNessuno: String,
    val rigaItalia: String,
    val senzaRegione: String,
    val nonSo: String,
    val medico: String,
    val fonte: Fonte,
)

/** «Cure autorizzate» on the «Per te» card: counts only, never a medicine's name. */
@Serializable data class DatiTrattamenti(
    val titolo: String,
    val trovati: String,
    val italia: String,
    val nessuno: String,
    val senzaTermine: String,
    val limite: String,
    val medico: String,
    val fonti: List<Fonte>,
)
