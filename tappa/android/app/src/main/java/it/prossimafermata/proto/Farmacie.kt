package it.prossimafermata.proto

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.location.LocationManager
import android.os.CancellationSignal
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.double
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.net.URLEncoder
import java.util.Locale
import kotlin.coroutines.resume
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * «Dov'è la farmacia più vicina?». The Ministry of Health's register of pharmacies (shared/farmacie.json, built by
 * shared/strumenti/farmacie.mjs), searched on the phone: by the town written in the question, or by the person's
 * position when they allow it. The position never leaves the phone. Sorted by distance only: never «the best», never
 * where to buy a medicine (rules 2 and 5); always the pharmacist and the 112 (rule 8). Same algorithm as
 * shared/test/contenuti.test.js and Farmacie.swift.
 */
data class FarmaciaTrovata(val indirizzo: String, val comune: String, val lat: Double, val lon: Double, val km: Double?) {
    /** The phone's map app on the point, or on the address when the register has no reliable point. */
    val mappa: String
        get() = if (lat != 0.0) "geo:$lat,$lon?q=$lat,$lon(Farmacia)"
        else "geo:0,0?q=" + URLEncoder.encode("Farmacia, $indirizzo, $comune", "UTF-8").replace("+", "%20")
}

/** What the person asked: the town, a place that is not a town, on foot. */
data class RichiestaFarmacia(val comune: String? = null, val luogoScritto: String? = null, val aPiedi: Boolean = false)

/** The on-device model's reading of a question. */
data class FarmaciaCapita(val farmacia: Boolean, val luogo: String, val aPiedi: Boolean)

class ElencoFarmacie(testo: String) {
    val comuni: List<String>
    private val indirizzi: List<String>
    private val comuneDi: IntArray
    private val lat: DoubleArray
    private val lon: DoubleArray
    private val indice: Map<String, Int>

    init {
        val o = Json.parseToJsonElement(testo).jsonObject
        comuni = o.getValue("comuni").jsonArray.map { it.jsonPrimitive.content }
        val righe = o.getValue("farmacie").jsonArray
        indirizzi = righe.map { it.jsonArray[0].jsonPrimitive.content }
        comuneDi = IntArray(righe.size) { righe[it].jsonArray[1].jsonPrimitive.int }
        lat = DoubleArray(righe.size) { righe[it].jsonArray[2].jsonPrimitive.double }
        lon = DoubleArray(righe.size) { righe[it].jsonArray[3].jsonPrimitive.double }
        indice = comuni.withIndex().associate { (i, c) -> Testo.normalizza(c) to i }
    }

    val size: Int get() = indirizzi.size

    /** After «a», «in», «vicino», «farmacie»…: the longest run of up to five words that is a town, never a common word. */
    fun comune(domanda: String, t: DatiFarmacie): String? {
        val parole = Testo.normalizza(domanda).split(" ")
        for (i in parole.indices) {
            if (parole[i] !in t.preposizioni) continue
            for (n in minOf(5, parole.size - i - 1) downTo 1) {
                val nome = parole.subList(i + 1, i + 1 + n).joinToString(" ")
                val k = indice[nome]
                if (k != null && nome !in t.nonComuni) return comuni[k]
            }
        }
        return null
    }

    /** A town as the model wrote it («Roma», «a Bologna»), if it is in the register. */
    fun comuneDaNome(nome: String, t: DatiFarmacie): String? {
        val n = Testo.normalizza(nome)
        return indice[n]?.let { comuni[it] } ?: comune("a $n", t)
    }

    private fun trovata(i: Int, da: Pair<Double, Double>?): FarmaciaTrovata {
        val km = if (da != null && lat[i] != 0.0) km(da.first, da.second, lat[i], lon[i]) else null
        return FarmaciaTrovata(indirizzi[i], comuni[comuneDi[i]], lat[i], lon[i], km)
    }

    /** The pharmacies with a reliable point within [raggio] km, nearest first. */
    fun vicine(da: Pair<Double, Double>, raggio: Double): List<FarmaciaTrovata> =
        indirizzi.indices.filter { lat[it] != 0.0 }.map { trovata(it, da) }
            .filter { (it.km ?: Double.MAX_VALUE) <= raggio }.sortedBy { it.km }

    /** A town's pharmacies; nearest first when the position is known, otherwise in the register's order. */
    fun nelComune(nome: String, da: Pair<Double, Double>?): List<FarmaciaTrovata> {
        val k = comuni.indexOf(nome).takeIf { it >= 0 } ?: return emptyList()
        val tutte = indirizzi.indices.filter { comuneDi[it] == k }.map { trovata(it, da) }
        return if (da == null) tutte else tutte.sortedBy { it.km ?: Double.MAX_VALUE }
    }

    companion object {
        fun km(a: Double, b: Double, c: Double, d: Double): Double {
            val r = Math.PI / 180
            val x = sin((c - a) * r / 2).pow(2) + cos(a * r) * cos(c * r) * sin((d - b) * r / 2).pow(2)
            return 12742 * asin(sqrt(x))
        }
    }
}

object Farmacie {
    fun richiesta(domanda: String, t: DatiFarmacie, elenco: ElencoFarmacie): RichiestaFarmacia =
        RichiestaFarmacia(elenco.comune(domanda, t), aPiedi = Regex(t.aPiediSchema).containsMatchIn(Testo.normalizza(domanda)))

    /** «350 metri», «1,4 km», «12 km». */
    fun distanza(km: Double): String = when {
        km < 1 -> "${maxOf(50, (km * 1000 / 50).roundToInt() * 50)} metri"
        km < 10 -> String.format(Locale.ITALY, "%.1f km", km)
        else -> "${km.roundToInt()} km"
    }

    /** Walking at 4.5 km/h, with a quarter more for streets that are never straight. */
    fun minuti(km: Double): Int = maxOf(1, (km * 1.25 / 4.5 * 60).roundToInt())

    fun tempo(km: Double, t: DatiFarmacie): String = if (km <= t.aPiediKm) t.tempo.replace("{minuti}", "${minuti(km)}") else ""

    /** The model's JSON (`farmacie.capisciFormato`), possibly inside fences or words; null if it is not valid. */
    fun leggiCapisci(risposta: String?): FarmaciaCapita? {
        if (risposta.isNullOrBlank()) return null
        val inizio = risposta.indexOf('{')
        val fine = risposta.lastIndexOf('}')
        if (inizio < 0 || fine <= inizio) return null
        val o: JsonObject = runCatching { Json.parseToJsonElement(risposta.substring(inizio, fine + 1)).jsonObject }.getOrNull() ?: return null
        val farmacia = (o["farmacia"] as? JsonPrimitive)?.booleanOrNull ?: return null
        val luogo = (o["luogo"] as? JsonPrimitive)?.takeIf { it.isString }?.content?.trim().orEmpty().take(60)
        val aPiedi = (o["aPiedi"] as? JsonPrimitive)?.booleanOrNull ?: false
        return FarmaciaCapita(farmacia, luogo, aPiedi)
    }

    /** The answer in plain Italian: up to `quante` pharmacies, the closing (pharmacist, 112) and the source. */
    fun risposta(r: RichiestaFarmacia, posizione: Pair<Double, Double>?, t: DatiFarmacie, elenco: ElencoFarmacie): Risposta {
        fun riempi(s: String, vararg valori: Pair<String, String>) = valori.fold(s) { acc, (k, v) -> acc.replace("{$k}", v) }
        var lista: List<FarmaciaTrovata> = emptyList()
        var azione: Azione? = null
        val testo: String
        val comune = r.comune
        val scritto = r.luogoScritto
        if (comune != null) {
            val tutte = elenco.nelComune(comune, posizione)
            lista = tutte.take(t.quante)
            val primo = tutte.firstOrNull()?.km
            if (posizione != null && primo != null) {
                testo = riempi(t.comuneVicine, "comune" to comune, "totale" to "${tutte.size}", "n" to "${lista.size}",
                    "distanza" to distanza(primo), "tempo" to tempo(primo, t))
            } else {
                testo = riempi(t.comune, "comune" to comune, "totale" to "${tutte.size}", "n" to "${lista.size}")
                azione = Azione.USA_POSIZIONE
            }
        } else if (!scritto.isNullOrBlank() && posizione == null) {
            testo = riempi(t.luogoNonTrovato, "luogo" to scritto)
            azione = Azione.USA_POSIZIONE
        } else if (posizione != null) {
            val tutte = elenco.vicine(posizione, t.raggioKm)
            val primo = tutte.firstOrNull()?.km
            val aPiedi = tutte.filter { (it.km ?: Double.MAX_VALUE) <= t.aPiediKm }
            testo = when {
                primo == null -> t.nessunaVicina
                r.aPiedi && aPiedi.isNotEmpty() -> {
                    lista = aPiedi.take(t.quante)
                    riempi(t.vicineAPiedi, "totale" to "${aPiedi.size}", "distanza" to distanza(primo), "tempo" to tempo(primo, t))
                }
                r.aPiedi -> {
                    lista = tutte.take(t.quante)
                    riempi(t.lontaneAPiedi, "distanza" to distanza(primo), "n" to "${lista.size}")
                }
                else -> {
                    lista = tutte.take(t.quante)
                    riempi(t.vicine, "distanza" to distanza(primo), "tempo" to tempo(primo, t), "n" to "${lista.size}")
                }
            }
        } else {
            testo = t.chiediLuogo
            azione = Azione.USA_POSIZIONE
        }
        return Risposta(
            Instradatore.FARMACIE, "$testo\n\n${t.chiusura}", t.fonte, azione = azione,
            nota = if (posizione != null) t.privacy else null, farmacie = lista, richiestaFarmacia = r,
        )
    }
}

/** The person's position, used only on the phone and only after they allow it. */
object Posizione {
    val permessi = arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)

    fun autorizzata(ctx: Context): Boolean =
        permessi.any { ContextCompat.checkSelfPermission(ctx, it) == PackageManager.PERMISSION_GRANTED }

    /** One position (latitude, longitude), or null: not allowed, location off, or nothing within 15 seconds. */
    @SuppressLint("MissingPermission")
    suspend fun attuale(ctx: Context): Pair<Double, Double>? {
        if (!autorizzata(ctx)) return null
        val lm = ctx.getSystemService(LocationManager::class.java) ?: return null
        val fornitore = listOf("fused", LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)
            .firstOrNull { it in lm.allProviders && lm.isProviderEnabled(it) } ?: return null
        val punto = withTimeoutOrNull(15_000) {
            suspendCancellableCoroutine { cont ->
                val annulla = CancellationSignal()
                cont.invokeOnCancellation { annulla.cancel() }
                LocationManagerCompat.getCurrentLocation(lm, fornitore, annulla, ContextCompat.getMainExecutor(ctx)) { l ->
                    if (cont.isActive) cont.resume(l)
                }
            }
        } ?: lm.getLastKnownLocation(fornitore)
        return punto?.let { it.latitude to it.longitude }
    }
}
