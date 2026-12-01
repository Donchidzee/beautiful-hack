package it.prossimafermata.proto

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/**
 * What the person said in the onboarding. Indices point into the JSON's `risposte`; null means skipped («Non lo so
 * ancora», «Preferisco non dirlo», «Salta»). Kept on the phone only: there is no network permission.
 */
@Serializable
data class Profilo(
    val perChi: Int? = null,
    val malattia: String? = null,
    /** The registry's English term for [malattia], from the on-device model or the dictionary. */
    val malattiaInglese: String? = null,
    val regione: String? = null,
    val distanza: Int? = null,
    /** For the future settings screen; the onboarding no longer asks it, and the app does not use it yet. */
    val testoGrande: Boolean = false,
) {
    /** 0: within 100 km, 1: within 300 km (the default), 2: anywhere in Italy, 3: abroad too (as iOS). */
    val limiteKm: Int? get() = when (distanza ?: 1) { 0 -> 100; 1 -> 300; else -> null }
    val soloItalia: Boolean get() = (distanza ?: 1) <= 2
}

/** A key-value store: SharedPreferences in the app, a map in the JVM tests. */
interface Deposito {
    fun leggi(chiave: String): String?
    fun scrivi(chiave: String, valore: String?)
}

class ArchivioProfilo(private val deposito: Deposito) {
    /** The saved profile, or null when the onboarding has not been done (or was reset). */
    fun carica(): Profilo? =
        deposito.leggi(CHIAVE)?.let { runCatching { json.decodeFromString<Profilo>(it) }.getOrNull() }

    fun salva(profilo: Profilo) = deposito.scrivi(CHIAVE, json.encodeToString(Profilo.serializer(), profilo))

    fun azzera() = deposito.scrivi(CHIAVE, null)

    private companion object {
        const val CHIAVE = "profilo"
        val json = Json { ignoreUnknownKeys = true }
    }
}

/** What the illness answer leads to: the guards first (rule 7, no diagnosis; rule 8, the 112). */
sealed interface EsitoMalattia {
    /** A guard answered: its own text (emergency, buying online) or `sintomi`; the question stays open. */
    data class Guardia(val risposta: String, val chiama112: Boolean) : EsitoMalattia
    data object NonCapita : EsitoMalattia
    /** Not a guard: ask the model (or the dictionary) for the name, then confirm it. */
    data class DaCapire(val testo: String) : EsitoMalattia
}

object Onboarding {
    /** The guards always come first, as on iOS (OnboardingView.malattiaScritta): the model never sees these answers. */
    fun valutaMalattia(testo: String, instradatore: Instradatore, sintomi: String): EsitoMalattia {
        val t = testo.trim()
        if (Testo.normalizza(t).length < 3) return EsitoMalattia.NonCapita
        val guardia = instradatore.guardia(t) ?: return EsitoMalattia.DaCapire(t)
        return when (guardia.id) {
            "emergenza" -> EsitoMalattia.Guardia(guardia.risposta, chiama112 = true)
            "acquisto" -> EsitoMalattia.Guardia(guardia.risposta, chiama112 = false)
            else -> EsitoMalattia.Guardia(sintomi, chiama112 = false)
        }
    }

    /** The illness from the model or the dictionary, cleaned by [Malattia.soloNome]; the English term may be empty. */
    fun proposta(testo: String, capita: MalattiaCapita?): MalattiaCapita {
        val nome = Malattia.soloNome(capita?.malattia?.takeIf { it.isNotBlank() } ?: testo)
        return MalattiaCapita(nome, capita?.inglese?.trim().orEmpty(), capita?.ingleseGenerale.orEmpty(), capita?.italianoGenerale.orEmpty())
    }

    /** The distance question as asked: its text and the answers offered (indexes into `risposte`). */
    data class DomandaDistanza(val testo: String, val opzioni: List<Int>)

    /**
     * «Entro 100 km da casa» makes no sense without a home region: then `testoSenzaRegione` and only the answers in
     * `risposteSenzaRegione` (all of Italy, abroad too). With a region, the question as it is.
     */
    fun domandaDistanza(o: DatiOnboarding, regione: String?): DomandaDistanza {
        val d = o.domanda("distanza")
        val tutte = d.risposte.indices.toList()
        val senza = d.risposteSenzaRegione?.filter { it in d.risposte.indices }.orEmpty()
        return if (regione == null && d.testoSenzaRegione != null && senza.isNotEmpty()) {
            DomandaDistanza(d.testoSenzaRegione, senza)
        } else {
            DomandaDistanza(d.testo, tutte)
        }
    }

    /** The demo's distance, kept to the answers offered (the first one if it is not among them). */
    fun distanzaOfferta(scelta: Int?, opzioni: List<Int>): Int = scelta?.takeIf { it in opzioni } ?: opzioni.first()

    /**
     * The launch extra `onboardingDemo`, «Per me|sclerosi multipla|Campania|Fino a 300 km», as the
     * answers to play: each part is matched to the JSON's options (normalised), the illness is kept as written; a fifth
     * part (the old reading question) is ignored.
     */
    fun demo(testo: String, o: DatiOnboarding): Profilo {
        val parti = testo.split('|').map { it.trim() } + List(5) { "" }
        fun indice(id: String, parte: String): Int? {
            val p = Testo.normalizza(parte)
            if (p.isEmpty()) return null
            return o.domanda(id).risposte.indexOfFirst { Testo.normalizza(it).let { r -> r == p || r.contains(p) } }
                .takeIf { it >= 0 }
        }
        val nonLoSo = Testo.normalizza(o.domanda("malattia").risposte.first())
        return Profilo(
            perChi = indice("perChi", parti[0]),
            malattia = parti[1].takeIf { it.isNotEmpty() && Testo.normalizza(it) != nonLoSo },
            regione = Regioni.perNome(parti[2])?.nome,
            distanza = indice("distanza", parti[3]),
        )
    }
}
