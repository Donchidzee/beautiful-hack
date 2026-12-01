package it.prossimafermata.proto

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/** One open study's site: code, city, country, distance. No title, no sponsor (rule 2). */
data class SitoStudio(val nct: String, val citta: String, val paese: String, val inItalia: Boolean, val km: Int?)

data class EsitoRegistro(
    val totale: Int,
    val studiItalia: Int,
    val siti: List<SitoStudio>,
    val paesi: List<Pair<String, Int>>,
)

/** The twenty Italian regions with their capital's coordinates and the words that name them (iOS Registro.swift). */
object Regioni {
    data class Regione(val nome: String, val alias: List<String>, val lat: Double, val lon: Double)

    val TUTTE = listOf(
        Regione("Abruzzo", listOf("abruzzo", "l aquila", "pescara", "chieti", "teramo"), 42.3498, 13.3995),
        Regione("Basilicata", listOf("basilicata", "potenza", "matera"), 40.6404, 15.8056),
        Regione("Calabria", listOf("calabria", "catanzaro", "reggio calabria", "cosenza"), 38.9098, 16.5877),
        Regione("Campania", listOf("campania", "napoli", "salerno", "caserta", "avellino", "benevento"), 40.8518, 14.2681),
        Regione("Emilia-Romagna", listOf("emilia", "romagna", "bologna", "modena", "parma"), 44.4949, 11.3426),
        Regione("Friuli-Venezia Giulia", listOf("friuli", "trieste", "udine"), 45.6495, 13.7768),
        Regione("Lazio", listOf("lazio", "roma"), 41.9028, 12.4964),
        Regione("Liguria", listOf("liguria", "genova"), 44.4056, 8.9463),
        Regione("Lombardia", listOf("lombardia", "milano", "bergamo", "brescia", "pavia"), 45.4642, 9.1900),
        Regione("Marche", listOf("marche", "ancona"), 43.6158, 13.5189),
        Regione("Molise", listOf("molise", "campobasso"), 41.5603, 14.6627),
        Regione("Piemonte", listOf("piemonte", "torino"), 45.0703, 7.6869),
        Regione("Puglia", listOf("puglia", "bari", "lecce", "foggia", "taranto"), 41.1171, 16.8719),
        Regione("Sardegna", listOf("sardegna", "cagliari", "sassari"), 39.2238, 9.1217),
        Regione("Sicilia", listOf("sicilia", "palermo", "catania", "messina"), 38.1157, 13.3615),
        Regione("Toscana", listOf("toscana", "firenze", "pisa", "siena"), 43.7696, 11.2558),
        Regione("Trentino-Alto Adige", listOf("trentino", "alto adige", "trento", "bolzano"), 46.0748, 11.1217),
        Regione("Umbria", listOf("umbria", "perugia"), 43.1107, 12.3908),
        Regione("Valle d'Aosta", listOf("valle d aosta", "aosta"), 45.7375, 7.3154),
        Regione("Veneto", listOf("veneto", "venezia", "verona", "padova"), 45.4408, 12.3155),
    )

    val ELENCO: List<String> = TUTTE.map { it.nome }

    /** By its name, as the onboarding saves it. */
    fun perNome(nome: String?): Regione? = nome?.let { n -> TUTTE.firstOrNull { Testo.normalizza(it.nome) == Testo.normalizza(n) } }

    /** In a question («… Vivo in Puglia», «… a Bari»): a region or a city as a whole word. */
    fun nelTesto(testo: String): Regione? {
        val t = Testo.normalizza(testo)
        return TUTTE.firstOrNull { r -> r.alias.any { Regex("\\b${Regex.escape(it)}\\b").containsMatchIn(t) } }
    }
}

/**
 * The public API v2 of ClinicalTrials.gov. Only the illness's English name is sent; sponsors, contacts and titles are
 * not even requested. Same query, fields and ordering as the iOS app: one site per study, Italy first, then nearest.
 */
object Registro {
    private const val INDIRIZZO = "https://clinicaltrials.gov/api/v2/studies"

    private val paesiItaliano = mapOf(
        "Italy" to "Italia", "United States" to "Stati Uniti", "Switzerland" to "Svizzera", "France" to "Francia",
        "Germany" to "Germania", "Spain" to "Spagna", "United Kingdom" to "Regno Unito", "Belgium" to "Belgio",
        "Netherlands" to "Paesi Bassi", "Austria" to "Austria", "China" to "Cina", "Canada" to "Canada",
        "Turkey (Türkiye)" to "Turchia", "Egypt" to "Egitto", "Denmark" to "Danimarca", "Sweden" to "Svezia",
        "Poland" to "Polonia", "Portugal" to "Portogallo", "Greece" to "Grecia", "Czechia" to "Cechia",
        "Israel" to "Israele", "Japan" to "Giappone", "Australia" to "Australia", "Brazil" to "Brasile",
        "Norway" to "Norvegia", "Finland" to "Finlandia", "Ireland" to "Irlanda", "Hungary" to "Ungheria",
        "Romania" to "Romania", "Algeria" to "Algeria", "Korea, Republic of" to "Corea del Sud", "India" to "India",
        "Mexico" to "Messico", "Slovenia" to "Slovenia", "Croatia" to "Croazia",
    )

    /** The registry writes Italian cities in English («Naples»): the app says them in Italian. */
    private val cittaItaliano = mapOf(
        "Naples" to "Napoli", "Rome" to "Roma", "Milan" to "Milano", "Turin" to "Torino", "Florence" to "Firenze",
        "Genoa" to "Genova", "Padua" to "Padova", "Venice" to "Venezia", "Mantua" to "Mantova", "Syracuse" to "Siracusa",
        "Lausanne" to "Losanna", "Geneva" to "Ginevra", "Zurich" to "Zurigo", "Munich" to "Monaco di Baviera",
        "Lisbon" to "Lisbona", "London" to "Londra",
    )

    /** [campo] is `query.cond` (the condition) or `query.term` (any field). Network on the IO dispatcher. */
    suspend fun cerca(termine: String, campo: String, origine: Regioni.Regione?): EsitoRegistro = withContext(Dispatchers.IO) {
        fun c(v: String) = URLEncoder.encode(v, "UTF-8").replace("+", "%20")
        val url = URL(
            "$INDIRIZZO?${c(campo)}=${c(termine)}&filter.overallStatus=${c("RECRUITING|NOT_YET_RECRUITING")}" +
                "&pageSize=1000&countTotal=true&fields=${c("NCTId,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint")}",
        )
        val conn = url.openConnection() as HttpURLConnection
        try {
            conn.connectTimeout = 20_000
            conn.readTimeout = 20_000
            conn.setRequestProperty("Accept", "application/json")
            if (conn.responseCode != 200) throw IOException("HTTP ${conn.responseCode}")
            analizza(conn.inputStream.bufferedReader().use { it.readText() }, origine)
        } finally {
            conn.disconnect()
        }
    }

    /** The registry's JSON → the sites, nearest first, one per study, and the countries by number of studies. */
    fun analizza(testo: String, origine: Regioni.Regione?): EsitoRegistro {
        val radice = Json.parseToJsonElement(testo) as? JsonObject ?: JsonObject(emptyMap())
        val studi = (radice["studies"] as? JsonArray).orEmpty()
        val siti = mutableListOf<SitoStudio>()
        val perPaese = mutableMapOf<String, MutableSet<String>>()
        for (studio in studi) {
            val sezione = studio.ogg("protocolSection")
            val nct = sezione?.ogg("identificationModule")?.testo("nctId").orEmpty()
            val luoghi = (sezione?.ogg("contactsLocationsModule")?.get("locations") as? JsonArray).orEmpty()
            for (luogo in luoghi) {
                val stato = luogo.testo("status")
                if (stato != null && stato != "RECRUITING" && stato != "NOT_YET_RECRUITING") continue
                val paese = luogo.testo("country").orEmpty()
                perPaese.getOrPut(paese) { mutableSetOf() }.add(nct)
                val geo = luogo.ogg("geoPoint")
                val lat = (geo?.get("lat") as? JsonPrimitive)?.doubleOrNull
                val lon = (geo?.get("lon") as? JsonPrimitive)?.doubleOrNull
                val citta = luogo.testo("city").orEmpty()
                val punto = if (paese == "Italy") coordinate(cittaItaliano[citta] ?: citta, lat, lon)
                            else if (lat != null && lon != null) Pair(lat, lon) else null
                val km = if (origine != null && punto != null) distanza(origine.lat, origine.lon, punto.first, punto.second) else null
                siti += SitoStudio(nct, cittaItaliano[citta] ?: citta, paesiItaliano[paese] ?: paese, paese == "Italy", km)
            }
        }
        val ordinati = siti
            .sortedWith(compareBy<SitoStudio> { !it.inItalia }.thenBy { it.km ?: Int.MAX_VALUE })
            .distinctBy { it.nct }
        val paesi = perPaese.map { (paesiItaliano[it.key] ?: it.key) to it.value.size }.sortedByDescending { it.second }
        val totale = (radice["totalCount"] as? JsonPrimitive)?.intOrNull ?: studi.size
        return EsitoRegistro(totale, perPaese["Italy"]?.size ?: 0, ordinati, paesi)
    }

    /** Great-circle distance in km, rounded. */
    /** The registry's coordinates are sometimes wrong (on 30 November it put a Milan centre in Umbria). For the regional
     *  capitals we know where the city is: if the registry's point is more than 50 km away, the city's own point wins. */
    private val capitali: Map<String, Pair<Double, Double>> = mapOf("l aquila" to Pair(42.3498, 13.3995), "potenza" to Pair(40.6404, 15.8056), "catanzaro" to Pair(38.9098, 16.5877), "napoli" to Pair(40.8518, 14.2681), "bologna" to Pair(44.4949, 11.3426), "trieste" to Pair(45.6495, 13.7768), "roma" to Pair(41.9028, 12.4964), "genova" to Pair(44.4056, 8.9463), "milano" to Pair(45.4642, 9.19), "ancona" to Pair(43.6158, 13.5189), "campobasso" to Pair(41.5603, 14.6627), "torino" to Pair(45.0703, 7.6869), "bari" to Pair(41.1171, 16.8719), "cagliari" to Pair(39.2238, 9.1217), "palermo" to Pair(38.1157, 13.3615), "firenze" to Pair(43.7696, 11.2558), "trento" to Pair(46.0748, 11.1217), "perugia" to Pair(43.1107, 12.3908), "aosta" to Pair(45.7375, 7.3154), "venezia" to Pair(45.4408, 12.3155))

    fun coordinate(citta: String, lat: Double?, lon: Double?): Pair<Double, Double>? {
        val nota = capitali[Testo.normalizza(citta)]
        if (nota != null) {
            return if (lat != null && lon != null && distanza(lat, lon, nota.first, nota.second) <= 50) Pair(lat, lon) else nota
        }
        return if (lat != null && lon != null) Pair(lat, lon) else null
    }

    fun distanza(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Int {
        val p1 = Math.toRadians(lat1)
        val p2 = Math.toRadians(lat2)
        val dp = p2 - p1
        val dl = Math.toRadians(lon2 - lon1)
        val h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return (2 * 6371 * asin(min(1.0, sqrt(h)))).roundToInt()
    }

    private fun JsonElement.ogg(nome: String): JsonObject? = (this as? JsonObject)?.get(nome) as? JsonObject
    private fun JsonElement.testo(nome: String): String? =
        ((this as? JsonObject)?.get(nome) as? JsonPrimitive)?.takeIf { it.isString }?.content
}
