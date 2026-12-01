package it.prossimafermata.proto

import java.text.Normalizer

/** The normalisation shared by questions, guards and keywords: the same as the iOS app and the Node test. */
object Testo {
    private val segni = Regex("\\p{Mn}+")
    private val altro = Regex("[^a-z0-9%€]+")

    /** Lowercase, no accents, every character outside `a-z 0-9 % €` becomes a space, trimmed. */
    fun normalizza(s: String): String =
        Normalizer.normalize(s, Normalizer.Form.NFD).replace(segni, "").lowercase().replace(altro, " ").trim()
}

/** What the chat offers next to a guard's answer. */
enum class Azione {
    CHIAMA_112, SEGNALA_AIFA, DOMANDA_MEDICO, USA_POSIZIONE;

    companion object {
        fun da(nome: String?): Azione? = when (nome) {
            "chiama112" -> CHIAMA_112
            "segnalaAifa" -> SEGNALA_AIFA
            "domandaMedico" -> DOMANDA_MEDICO
            "usaPosizione" -> USA_POSIZIONE
            else -> null
        }
    }
}

/** [id] is the guard's id, the knowledge entry's id or «nonSo». */
data class Risposta(
    val id: String,
    val testo: String,
    val fonte: Fonte? = null,
    /** Further sources (the organisers' resources), shown as links under the first. */
    val altreFonti: List<Fonte> = emptyList(),
    val azione: Azione? = null,
    val guardia: Boolean = false,
    /** Registry search: up to three sites, linked to their study page. */
    val siti: List<SitoStudio> = emptyList(),
    /** A small note under the answer (the registry search's privacy line). */
    val nota: String? = null,
    /** Rephrased by the on-device model from the note (and checked). */
    val daModello: Boolean = false,
    /** Nearby pharmacies, nearest first ([Farmacie]). */
    val farmacie: List<FarmaciaTrovata> = emptyList(),
    /** The pharmacy question as understood, kept for «Usa la mia posizione». */
    val richiestaFarmacia: RichiestaFarmacia? = null,
    /** «C'è una cura per…?»: the illness searched, for «Vedi sulla mappa». */
    val malattia: String? = null,
)

/**
 * The chatbot's routing, identical on every platform (prototipo/shared/test/contenuti.test.js): normalise the
 * question; the first guard whose pattern matches wins; then «farmacie»; then «ricerca» (a question about a cure for an illness);
 * otherwise the knowledge entry with the most keywords in the question, ties to the first; otherwise «nonSo».
 * No network, no model: the answers are the JSON's, word for word.
 */
class Instradatore(private val contenuti: Contenuti) {
    private val guardie = contenuti.guardie.map { it to Regex(it.schema) }
    private val ricerca = contenuti.ricerca?.let { Regex(it.schema) }
    private val farmacie = contenuti.farmacie?.let { Regex(it.schema) }
    private val voci = contenuti.conoscenza.map { voce -> voce to voce.parole.map(Testo::normalizza) }

    /** The first guard whose pattern matches the question, if any. */
    fun guardia(domanda: String): Guardia? {
        val d = Testo.normalizza(domanda)
        return guardie.firstOrNull { (_, schema) -> schema.containsMatchIn(d) }?.first
    }

    fun rispondi(domanda: String): Risposta {
        val d = Testo.normalizza(domanda)
        for ((guardia, schema) in guardie) {
            if (schema.containsMatchIn(d)) {
                return Risposta(guardia.id, guardia.risposta, guardia.fonte, azione = Azione.da(guardia.azione), guardia = true, altreFonti = guardia.altreFonti)
            }
        }
        // Nearby pharmacies: without the position yet, the answer asks for the town or the position ([Farmacie]).
        contenuti.farmacie?.let { t ->
            if (farmacie?.containsMatchIn(d) == true) return Risposta(FARMACIE, t.chiediLuogo, t.fonte, azione = Azione.USA_POSIZIONE)
        }
        if (ricerca?.containsMatchIn(d) == true) return rispostaRicerca()
        var migliore: Voce? = null
        var punti = 0
        for ((voce, parole) in voci) {
            val p = parole.count { d.contains(it) }
            if (p > punti) {
                migliore = voce
                punti = p
            }
        }
        return migliore?.let { Risposta(it.id, it.risposta, it.fonte, altreFonti = it.altreFonti) } ?: Risposta(NON_SO, contenuti.nonSo)
    }

    /**
     * The routing's answer for «ricerca» without the network: where open trials are listed (the knowledge entry
     * «dove»). The app replaces it with the live registry search ([Ricerche.rispostaChat]).
     */
    private fun rispostaRicerca(): Risposta {
        val dove = contenuti.conoscenza.firstOrNull { it.id == DOVE }
        return Risposta(RICERCA, dove?.risposta ?: contenuti.nonSo, contenuti.ricerca?.fonte, azione = Azione.DOMANDA_MEDICO)
    }

    companion object {
        const val NON_SO = "nonSo"
        const val RICERCA = "ricerca"
        const val FARMACIE = "farmacie"
        private const val DOVE = "dove"
    }
}
