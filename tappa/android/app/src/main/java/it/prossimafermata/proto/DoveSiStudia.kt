package it.prossimafermata.proto

import kotlin.math.roundToInt

/**
 * «Dove si studia una cura per…»: the home's tracker, from the SAME places the trial map shows (StudiMappa, solo
 * aperti), so the home and the map always agree. Levels: 0 no open study, 1 in the world, 2 in Europe, 3 in Italy,
 * 4 near you (the nearest Italian place within the distance chosen in the onboarding, from the region's point).
 * Italy beats Europe, Europe beats the rest of the world: studies only in France give «In Europa», never «Italia».
 * Same algorithm as `livello()` in shared/test/contenuti.test.js and DoveSiStudia.swift.
 */
object DoveSiStudia {
    data class Raggiunto(val livello: Int, val paesi: List<String> = emptyList(), val luogo: String? = null, val km: Int? = null)

    /** What the home shows: the reached level, its title and sentence, and the map's totals. */
    data class Esito(val livello: Int, val titolo: String, val frase: String, val conteggio: String)

    /** The Italian names of the countries in `doveSiStudia.europa` (the map stores places with Italian names). */
    fun europei(d: DatiDoveSiStudia, luoghi: Luoghi): Set<String> = d.europa.mapNotNull { luoghi.paesi[it]?.nome }.toSet()

    fun livello(luoghi: List<LuogoMappa>, regione: Pair<Double, Double>?, limiteKm: Int?, europei: Set<String>): Raggiunto {
        if (luoghi.isEmpty()) return Raggiunto(0)
        val italia = luoghi.filter { it.paese == "Italia" }
        if (italia.isNotEmpty()) {
            if (regione != null && limiteKm != null) {
                // Only real towns: a whole-country pin (a CTIS site whose town is unknown) is never «vicino a te».
                val vicino = italia.filter { it.livello == Livello.CITTA }
                    .map { it to ElencoFarmacie.km(regione.first, regione.second, it.lat, it.lon) }.minByOrNull { it.second }
                if (vicino != null && vicino.second <= limiteKm) return Raggiunto(4, luogo = vicino.first.nome, km = vicino.second.roundToInt())
            }
            return Raggiunto(3)
        }
        val perPaese = LinkedHashMap<String, Int>()
        for (l in luoghi) perPaese[l.paese] = (perPaese[l.paese] ?: 0) + l.studi.size
        val ordinati = perPaese.entries.sortedByDescending { it.value }.map { it.key }
        val inEuropa = ordinati.filter { it in europei }
        return if (inEuropa.isNotEmpty()) Raggiunto(2, paesi = inEuropa.take(4)) else Raggiunto(1, paesi = ordinati.take(4))
    }

    /** The texts for the home: `frasi[livello]` filled in, and the totals of the map's search. */
    fun esito(
        mappa: EsitoMappa,
        malattia: String,
        regione: Pair<Double, Double>?,
        limiteKm: Int?,
        d: DatiDoveSiStudia,
        luoghi: Luoghi,
    ): Esito {
        val l = livello(mappa.luoghi, regione, limiteKm, europei(d, luoghi))
        // Up to three Italian towns with the most studies; a country-wide Italian pin is not a town.
        val citta = mappa.luoghi.filter { it.paese == "Italia" && it.livello == Livello.CITTA }
            .sortedByDescending { it.studi.size }.take(3).map { it.nome }
        var frase = d.frasi[l.livello]
        frase = if (citta.isEmpty()) frase.replace(": {luoghi}", "") else frase.replace("{luoghi}", citta.joinToString(", "))
        frase = frase.replace("{malattia}", malattia)
            .replace("{paesi}", l.paesi.joinToString(", "))
            .replace("{luogo}", l.luogo.orEmpty())
            .replace("{km}", l.km?.toString().orEmpty())
        val conteggio = d.conteggio.replace("{studi}", "${mappa.studi}").replace("{centri}", "${mappa.centri}")
        return Esito(l.livello, d.titoli[l.livello], frase, conteggio)
    }
}
