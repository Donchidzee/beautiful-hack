package it.prossimafermata.proto

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import kotlin.coroutines.cancellation.CancellationException

/**
 * «Studi sulla mappa», after the EMA trial map (trialmap.ema.europa.eu): the clinical trials on an illness, where they
 * are, in Italy and in the world, from two official public registries queried live:
 *  - CTIS, the EU's Clinical Trials Information System (EMA): every trial authorised in the EU since 2023;
 *  - ClinicalTrials.gov (U.S. National Library of Medicine): the world, with the point of each site.
 * Only the illness's English name is sent. From each trial only the code, status, phase, condition, age groups and
 * start date are read: never the title, the sponsor, the products or the investigators (rules 2 and 10), never a
 * hospital's name. Whether a trial fits a person is for their doctor (rules 7 and 8). Same algorithm as iOS and the
 * reference functions in shared/test/contenuti.test.js.
 */
enum class Livello { CITTA, PAESE }

data class StudioMappa(
    val codice: String,
    val fonte: String,
    val link: String,
    val stato: String,
    val aperto: Boolean,
    val fase: String,
    val condizione: String,
    val eta: String,
    val inizio: String,
)

data class LuogoMappa(
    val nome: String,
    val paese: String,
    val lat: Double,
    val lon: Double,
    val livello: Livello,
    val studi: List<StudioMappa>,
) {
    /** Yellow on the map when at least one trial here is recruiting. */
    val aperto: Boolean get() = studi.any { it.aperto }
}

data class EsitoMappa(val luoghi: List<LuogoMappa>, val studi: Int, val centri: Int)

/** GET when [corpo] is null, otherwise POST of JSON. The real one is [StudiMappa.rete]; the tests pass a fake. */
typealias Scarica = suspend (url: String, corpo: String?) -> String

/** shared/luoghi.json: Italian towns (name, point) and countries (Italian name, centre). */
class Luoghi(testo: String) {
    data class Punto(val nome: String, val lat: Double, val lon: Double)

    private fun leggi(o: JsonObject?): Map<String, Punto> = o.orEmpty().mapValues { (_, v) ->
        val a = v.jsonArray
        Punto(a[0].jsonPrimitive.content, a[1].jsonPrimitive.doubleOrNull ?: 0.0, a[2].jsonPrimitive.doubleOrNull ?: 0.0)
    }

    private val radice = Json.parseToJsonElement(testo).jsonObject
    val paesi: Map<String, Punto> = leggi(radice["paesi"] as? JsonObject)
    val comuni: Map<String, Punto> = leggi(radice["comuni"] as? JsonObject)

    /** A town as a registry writes it («Milano (MI)», «ROMA», «San Giovanni Rotondo FG»): the longest leading run of
     *  words (at least 4 letters) that is an Italian town, also without a final two-letter province code. */
    fun comuneItaliano(citta: String): Punto? {
        val parole = Testo.normalizza(citta).split(" ").filter { it.isNotEmpty() }
        val senzaSigla = if (parole.size > 1 && parole.last().length == 2) parole.dropLast(1) else parole
        for (p in listOf(parole, senzaSigla)) {
            for (n in p.size downTo 1) {
                val nome = p.take(n).joinToString(" ")
                if (nome.length >= 4) comuni[nome]?.let { return it }
            }
        }
        return null
    }
}

object StudiMappa {
    private const val CTIS = "https://euclinicaltrials.eu/ctis-public-api"
    private const val CTGOV = "https://clinicaltrials.gov/api/v2/studies"
    const val FONTE_CTIS = "CTIS"
    const val FONTE_CTGOV = "ClinicalTrials.gov"
    private const val ITALIA = "Italy"
    private const val MAX_RETRIEVE = 25

    /** ClinicalTrials.gov writes some Italian towns in English. */
    private val cittaInglese = mapOf(
        "milan" to "milano", "rome" to "roma", "naples" to "napoli", "turin" to "torino", "florence" to "firenze",
        "genoa" to "genova", "venice" to "venezia", "padua" to "padova", "syracuse" to "siracusa", "mantua" to "mantova",
    )

    /**
     * «Manda al tuo medico»: the registry and the code, never a link. Tappa does not send people to a trial's page:
     * the doctor looks it up with the code (`mappa.messaggioMedico`: {registro}, {codice}, {luogo}).
     */
    fun messaggioMedico(m: DatiMappa, s: StudioMappa, luogo: String): String =
        m.messaggioMedico
            .replace("{registro}", if (s.fonte == FONTE_CTIS) "registro europeo CTIS" else "ClinicalTrials.gov")
            .replace("{codice}", s.codice)
            .replace("{luogo}", luogo)
            .replace("{link}", "")

    fun linkCtis(codice: String) = "https://euclinicaltrials.eu/search-for-clinical-trials/?lang=it&EUCT=$codice"
    fun linkCtgov(codice: String) = "https://clinicaltrials.gov/study/$codice"

    /** One plain scale for both registries: «1», «1-2», «2», «2-3», «3», «4» or «altro». */
    fun fase(testo: String?): String {
        val t = (testo ?: "").uppercase()
        return when {
            Regex("PHASE ?I AND PHASE ?II\\b(?! AND)|PHASE1.*PHASE2|PHASE ?I/II\\b").containsMatchIn(t) -> "1-2"
            Regex("PHASE ?II AND PHASE ?III|PHASE2.*PHASE3|PHASE ?II/III").containsMatchIn(t) -> "2-3"
            Regex("PHASE ?IV\\b|PHASE4").containsMatchIn(t) -> "4"
            Regex("PHASE ?III\\b|PHASE3").containsMatchIn(t) -> "3"
            Regex("PHASE ?II\\b|PHASE2").containsMatchIn(t) -> "2"
            Regex("PHASE ?I\\b|PHASE1").containsMatchIn(t) -> "1"
            else -> "altro"
        }
    }

    /** The CTIS search body: only the condition and the status (4 = recruiting; 2, 3, 5 = authorised, not yet, ended). */
    fun corpoCtis(termine: String, soloAperti: Boolean): String {
        val stati = if (soloAperti) "[4]" else "[2,3,4,5]"
        val t = Json.encodeToString(JsonPrimitive.serializer(), JsonPrimitive(termine))
        return """{"pagination":{"page":1,"size":100},"sort":{"property":"decisionDate","direction":"DESC"},""" +
            """"searchCriteria":{"medicalCondition":$t,"status":$stati}}"""
    }

    fun urlCtgov(termine: String, soloAperti: Boolean): String {
        fun c(v: String) = URLEncoder.encode(v, "UTF-8").replace("+", "%20")
        val stati = if (soloAperti) "RECRUITING|NOT_YET_RECRUITING" else "RECRUITING|NOT_YET_RECRUITING|ACTIVE_NOT_RECRUITING|ENROLLING_BY_INVITATION"
        val campi = "NCTId,OverallStatus,Phase,Condition,MinimumAge,MaximumAge,StartDate,Keyword,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint"
        return "$CTGOV?query.cond=${c(termine)}&filter.overallStatus=${c(stati)}&pageSize=200&fields=${c(campi)}"
    }

    /** A CTIS search result, reduced to what Tappa may show. */
    data class ProvaCtis(val studio: StudioMappa, val stato: Int, val paesi: List<Pair<String, Int>>)

    fun analizzaCtis(testo: String, m: DatiMappa): List<ProvaCtis> {
        val dati = (Json.parseToJsonElement(testo) as? JsonObject)?.get("data") as? JsonArray ?: return emptyList()
        return dati.mapNotNull { e ->
            val o = e as? JsonObject ?: return@mapNotNull null
            val codice = o.testo("ctNumber") ?: return@mapNotNull null
            val stato = (o["ctStatus"] as? JsonPrimitive)?.intOrNull ?: 0
            val paesi = (o["trialCountries"] as? JsonArray).orEmpty().mapNotNull { p ->
                val v = (p as? JsonPrimitive)?.content ?: return@mapNotNull null
                val i = v.lastIndexOf(':')
                if (i < 0) v to 1 else v.substring(0, i) to (v.substring(i + 1).toIntOrNull() ?: 1)
            }
            val studio = StudioMappa(
                codice = codice,
                fonte = FONTE_CTIS,
                link = linkCtis(codice),
                stato = m.stati["ctis$stato"].orEmpty(),
                aperto = stato == 4,
                fase = m.fasi[fase(o.testo("trialPhase"))].orEmpty(),
                condizione = o.testo("conditions").orEmpty().take(120),
                eta = o.testo("ageGroup").orEmpty().replace("years", "anni"),
                inizio = o.testo("startDateEU").orEmpty(),
            )
            ProvaCtis(studio, stato, paesi)
        }
    }

    /** A CTIS trial's record: the towns of its Italian sites. Never the organisation's name. */
    fun cittaItalianeCtis(testo: String): List<String> {
        val radice = Json.parseToJsonElement(testo) as? JsonObject ?: return emptyList()
        val parti = (radice["authorizedApplication"] as? JsonObject)?.get("authorizedPartsII") as? JsonArray ?: return emptyList()
        return parti.mapNotNull { it as? JsonObject }
            .filter { (it["mscInfo"] as? JsonObject)?.testo("countryName") == ITALIA }
            .flatMap { (it["trialSites"] as? JsonArray).orEmpty() }
            .mapNotNull { s -> (((s as? JsonObject)?.get("organisationAddressInfo") as? JsonObject)?.get("address") as? JsonObject)?.testo("city") }
            .map { it.replace("​", "").trim() }
            .filter { it.isNotEmpty() }
    }

    /** Where the pins go, merged by (country, town); the studies of a place keep their first order, without repeats. */
    private class Raccolta(val luoghi: Luoghi) {
        private class Voce(val nome: String, val paese: String, val lat: Double, val lon: Double, val livello: Livello) {
            val studi = LinkedHashMap<String, StudioMappa>()
        }
        private val voci = LinkedHashMap<String, Voce>()
        val codici = mutableSetOf<String>()
        var centri = 0

        fun aggiungi(nome: String, paese: String, lat: Double, lon: Double, livello: Livello, studio: StudioMappa) {
            val chiave = "${Testo.normalizza(paese)}|${if (livello == Livello.PAESE) "*" else Testo.normalizza(nome)}"
            val v = voci.getOrPut(chiave) { Voce(nome, paese, lat, lon, livello) }
            v.studi.putIfAbsent(studio.codice, studio)
            codici += studio.codice
        }

        fun paese(inglese: String, studio: StudioMappa) {
            val p = luoghi.paesi[inglese] ?: return
            aggiungi(p.nome, p.nome, p.lat, p.lon, Livello.PAESE, studio)
        }

        fun esito() = EsitoMappa(
            voci.values.map { LuogoMappa(it.nome, it.paese, it.lat, it.lon, it.livello, it.studi.values.toList()) },
            codici.size,
            centri,
        )
    }

    /**
     * CTIS matches the condition as written: «ampulla of vater» finds nothing where «vater» finds the French trial.
     * The fallback words: lowercase, split on anything but letters and digits, at least 5 letters, not generic
     * (`mappa.paroleGeneriche`). Same as `paroleCtis()` in shared/test/contenuti.test.js.
     */
    fun paroleCtis(termine: String, generiche: List<String>): List<String> =
        termine.lowercase().split(Regex("[^a-z0-9]+")).filter { it.length >= 5 && it !in generiche }

    private suspend fun ctis(termine: String, soloAperti: Boolean, m: DatiMappa, r: Raccolta, scarica: Scarica) = coroutineScope {
        var prove = analizzaCtis(scarica("$CTIS/search", corpoCtis(termine, soloAperti)), m)
        // Nothing for the whole term: once per specific word, merged without repeats (same trial, same code).
        if (prove.isEmpty()) {
            val trovate = LinkedHashMap<String, ProvaCtis>()
            for (parola in paroleCtis(termine, m.paroleGeneriche).filter { it != termine.lowercase() }) {
                for (p in analizzaCtis(scarica("$CTIS/search", corpoCtis(parola, soloAperti)), m)) trovate.putIfAbsent(p.studio.codice, p)
            }
            prove = trovate.values.toList()
        }
        val italia = r.luoghi.paesi[ITALIA]
        // The Italian sites' towns, for at most MAX_RETRIEVE trials, all at once; a failed record falls back to Italy.
        val citta = prove.filter { p -> p.paesi.any { it.first == ITALIA } }.take(MAX_RETRIEVE).map { p ->
            async {
                p.studio.codice to try {
                    cittaItalianeCtis(scarica("$CTIS/retrieve/${p.studio.codice}", null))
                } catch (e: Exception) {
                    if (e is CancellationException) throw e
                    emptyList()
                }
            }
        }.awaitAll().toMap()
        for (p in prove) {
            for ((paese, quanti) in p.paesi) {
                val nomi = citta[p.studio.codice]
                if (paese == ITALIA && !nomi.isNullOrEmpty()) {
                    for (nome in nomi) {
                        val punto = r.luoghi.comuneItaliano(nome)
                        if (punto != null) r.aggiungi(punto.nome, italia?.nome ?: "Italia", punto.lat, punto.lon, Livello.CITTA, p.studio)
                        else r.paese(ITALIA, p.studio)
                        r.centri++
                    }
                } else {
                    r.paese(paese, p.studio)
                    r.centri += quanti
                }
            }
        }
    }

    /** ClinicalTrials.gov: every site with a point; with «solo aperti» only the sites that recruit or will soon. */
    /**
     * ClinicalTrials.gov also matches synonyms: «ampulla of vater» brought a duodenum-cancer study in Milan. A study
     * counts only if its conditions and keywords name one of the term's specific words ([paroleCtis]); a term with no
     * specific word keeps everything. Same as `pertinente()` in shared/test/contenuti.test.js.
     */
    fun pertinente(termine: String, condizioniEParole: List<String>, generiche: List<String>): Boolean {
        val parole = paroleCtis(termine, generiche)
        if (parole.isEmpty()) return true
        val testo = condizioniEParole.joinToString(" ").lowercase()
        return parole.any { testo.contains(it) }
    }

    fun analizzaCtgov(
        testo: String,
        soloAperti: Boolean,
        m: DatiMappa,
        luoghi: Luoghi,
        termine: String = "",
        aggiungi: (LuogoMappa) -> Unit,
    ): Int {
        val studi = (Json.parseToJsonElement(testo) as? JsonObject)?.get("studies") as? JsonArray ?: return 0
        var centri = 0
        for (s in studi) {
            val sezione = (s as? JsonObject)?.get("protocolSection") as? JsonObject ?: continue
            val codice = (sezione["identificationModule"] as? JsonObject)?.testo("nctId") ?: continue
            val statoGenerale = (sezione["statusModule"] as? JsonObject)?.testo("overallStatus").orEmpty()
            val inizio = ((sezione["statusModule"] as? JsonObject)?.get("startDateStruct") as? JsonObject)?.testo("date").orEmpty()
            val fasi = ((sezione["designModule"] as? JsonObject)?.get("phases") as? JsonArray).orEmpty()
                .mapNotNull { (it as? JsonPrimitive)?.content }.joinToString(",")
            val moduloCondizioni = sezione["conditionsModule"] as? JsonObject
            val elencoCondizioni = (moduloCondizioni?.get("conditions") as? JsonArray).orEmpty().mapNotNull { (it as? JsonPrimitive)?.content }
            val parole = (moduloCondizioni?.get("keywords") as? JsonArray).orEmpty().mapNotNull { (it as? JsonPrimitive)?.content }
            if (termine.isNotBlank() && !pertinente(termine, elencoCondizioni + parole, m.paroleGeneriche)) continue
            val condizioni = elencoCondizioni.joinToString(", ").take(120)
            val eleggibilita = sezione["eligibilityModule"] as? JsonObject
            val eta = eta(eleggibilita?.testo("minimumAge"), eleggibilita?.testo("maximumAge"))
            val posti = ((sezione["contactsLocationsModule"] as? JsonObject)?.get("locations") as? JsonArray).orEmpty()
            for (l in posti) {
                val o = l as? JsonObject ?: continue
                val g = o["geoPoint"] as? JsonObject ?: continue
                val lat = (g["lat"] as? JsonPrimitive)?.doubleOrNull ?: continue
                val lon = (g["lon"] as? JsonPrimitive)?.doubleOrNull ?: continue
                val stato = o.testo("status") ?: statoGenerale
                if (soloAperti && stato != "RECRUITING" && stato != "NOT_YET_RECRUITING") continue
                val paeseInglese = o.testo("country").orEmpty()
                val paese = luoghi.paesi[paeseInglese]?.nome ?: paeseInglese
                var citta = o.testo("city").orEmpty()
                var punto = lat to lon
                if (paeseInglese == ITALIA) {
                    // In Italy the town's own point wins: the registry put a Milan site in Umbria (NCT07199127, 1 Dec).
                    val n = Testo.normalizza(citta)
                    luoghi.comuneItaliano(cittaInglese[n] ?: n)?.let { citta = it.nome; punto = it.lat to it.lon }
                }
                centri++
                aggiungi(
                    LuogoMappa(
                        citta, paese, punto.first, punto.second, Livello.CITTA,
                        listOf(
                            StudioMappa(
                                codice, FONTE_CTGOV, linkCtgov(codice), m.stati[stato].orEmpty(), stato == "RECRUITING",
                                m.fasi[fase(fasi)].orEmpty(), condizioni, eta, inizio,
                            ),
                        ),
                    ),
                )
            }
        }
        return centri
    }

    /** «18 Years», «75 Years» → «da 18 a 75 anni»; months stay months. */
    fun eta(minima: String?, massima: String?): String {
        fun leggi(s: String?): String? {
            val m = Regex("(\\d+)\\s*(Year|Month|Week|Day)", RegexOption.IGNORE_CASE).find(s ?: return null) ?: return null
            val unita = when (m.groupValues[2].lowercase()) { "year" -> "anni"; "month" -> "mesi"; "week" -> "settimane"; else -> "giorni" }
            return "${m.groupValues[1]} $unita"
        }
        val a = leggi(minima)
        val b = leggi(massima)
        return when {
            a != null && b != null -> if (a.substringAfter(' ') == b.substringAfter(' ')) "da ${a.substringBefore(' ')} a $b" else "da $a a $b"
            a != null -> "da $a"
            b != null -> "fino a $b"
            else -> ""
        }
    }

    /**
     * Both registries, each on its own: one failing still shows the other; both failing throws (the screen says
     * `errore`). No studies at all is an answer, not an error.
     */
    suspend fun cerca(termine: String, soloAperti: Boolean, m: DatiMappa, luoghi: Luoghi, scarica: Scarica): EsitoMappa {
        val r = Raccolta(luoghi)
        var guasti = 0
        try {
            ctis(termine, soloAperti, m, r, scarica)
        } catch (e: Exception) {
            if (e is CancellationException) throw e
            guasti++
        }
        try {
            r.centri += analizzaCtgov(scarica(urlCtgov(termine, soloAperti), null), soloAperti, m, luoghi, termine) { l ->
                r.aggiungi(l.nome, l.paese, l.lat, l.lon, l.livello, l.studi.first())
            }
        } catch (e: Exception) {
            if (e is CancellationException) throw e
            guasti++
        }
        if (guasti == 2) throw IOException("registri non raggiungibili")
        return r.esito()
    }

    /** The real network, on the IO dispatcher. */
    val rete: Scarica = { indirizzo, corpo ->
        withContext(Dispatchers.IO) {
            val conn = URL(indirizzo).openConnection() as HttpURLConnection
            try {
                conn.connectTimeout = 20_000
                conn.readTimeout = 30_000
                conn.setRequestProperty("Accept", "application/json")
                if (corpo != null) {
                    conn.requestMethod = "POST"
                    conn.doOutput = true
                    conn.setRequestProperty("Content-Type", "application/json")
                    conn.outputStream.use { it.write(corpo.toByteArray()) }
                }
                if (conn.responseCode != 200) throw IOException("HTTP ${conn.responseCode}")
                conn.inputStream.bufferedReader().use { it.readText() }
            } finally {
                conn.disconnect()
            }
        }
    }

    private fun JsonObject.testo(nome: String): String? = (this[nome] as? JsonPrimitive)?.takeIf { it.isString }?.content
}
