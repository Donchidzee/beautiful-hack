package it.prossimafermata.proto

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

/**
 * prototipo/shared/reparti.json: the Ministry of Health's open data (beds per hospital and specialty), reduced to how
 * many hospitals have each ward in each region and in which towns. No hospital names.
 */
@Serializable
data class Reparti(val discipline: Map<String, Disciplina>) {
    companion object {
        private val json = Json { ignoreUnknownKeys = true }
        fun da(testo: String): Reparti = json.decodeFromString<Reparti>(testo)
    }
}

@Serializable data class Disciplina(val nome: String, val regioni: Map<String, RepartoRegione>)

@Serializable data class RepartoRegione(val ospedali: Int, val comuni: Map<String, Int>)

/** The «Dove ci si cura in Italia» section of the «Per te» card. */
data class SezioneDove(
    val titolo: String,
    val reparti: String?,
    val righe: List<String>,
    val medico: String,
    val fonte: Fonte,
)

object Dove {
    /** The first rule with a keyword contained in the normalised illness name: its codes (at most 3) that exist. */
    fun codici(malattia: String, regole: List<RegolaSpecialita>, reparti: Reparti? = null): List<String> {
        val n = Testo.normalizza(malattia)
        if (n.isEmpty()) return emptyList()
        val regola = regole.firstOrNull { r -> r.parole.any { n.contains(Testo.normalizza(it)) } } ?: return emptyList()
        return regola.codici.filter { reparti == null || it in reparti.discipline }.take(3)
    }

    /** «a», «a e b», «a, b e c». */
    fun elenco(voci: List<String>): String = when (voci.size) {
        0 -> ""
        1 -> voci[0]
        else -> voci.dropLast(1).joinToString(", ") + " e " + voci.last()
    }

    private fun maiuscola(s: String) = s.replaceFirstChar { it.uppercase() }

    /** The two nearest regions (between the regional capitals) that have the ward: «Lazio (3), Puglia (2)». */
    fun piuVicine(disciplina: Disciplina, da: Regioni.Regione, quante: Int = 2): String =
        Regioni.TUTTE
            .filter { it.nome != da.nome && (disciplina.regioni[it.nome]?.ospedali ?: 0) > 0 }
            .sortedBy { Registro.distanza(da.lat, da.lon, it.lat, it.lon) }
            .take(quante)
            .joinToString(", ") { "${it.nome} (${disciplina.regioni.getValue(it.nome).ospedali})" }

    private val unOspedali = Regex("\\b1 ospedali\\b")

    /** «1 ospedali» → «1 ospedale» (whole words: «11 ospedali» stays), as on iOS. */
    fun singolare(riga: String): String = riga.replace(unOspedali, "1 ospedale")

    /** One line per specialty, for the person's region or for Italy. */
    fun riga(d: DatiDove, disciplina: Disciplina, regione: Regioni.Regione?): String = singolare(componi(d, disciplina, regione))

    private fun componi(d: DatiDove, disciplina: Disciplina, regione: Regioni.Regione?): String {
        val specialita = maiuscola(disciplina.nome)
        val tot = disciplina.regioni.values.sumOf { it.ospedali }
        if (regione == null) return d.rigaItalia.replace("{specialita}", specialita).replace("{tot}", "$tot")
        val qui = disciplina.regioni[regione.nome]
        val n = qui?.ospedali ?: 0
        if (n == 0) {
            return d.rigaNessuno.replace("{specialita}", specialita).replace("{regione}", regione.nome)
                .replace("{altre}", piuVicine(disciplina, regione))
        }
        val comuni = qui!!.comuni.entries.sortedWith(compareByDescending<Map.Entry<String, Int>> { it.value }.thenBy { it.key })
            .take(3).map { it.key }
        return d.riga.replace("{specialita}", specialita).replace("{n}", "$n").replace("{regione}", regione.nome)
            .replace("{comuni}", elenco(comuni)).replace("{tot}", "$tot")
    }

    /** The whole section for an illness and an optional region (the region's name as the onboarding saves it). */
    fun sezione(malattia: String, regione: String?, c: Contenuti, reparti: Reparti): SezioneDove? {
        val d = c.dove ?: return null
        val codici = codici(malattia, c.specialita, reparti)
        if (codici.isEmpty()) return SezioneDove(d.titolo, null, listOf(d.nonSo), d.medico, d.fonte)
        val discipline = codici.map { reparti.discipline.getValue(it) }
        val r = Regioni.perNome(regione)
        val righe = discipline.map { riga(d, it, r) } + listOfNotNull(d.senzaRegione.takeIf { r == null })
        return SezioneDove(d.titolo, d.reparti.replace("{specialita}", elenco(discipline.map { it.nome })), righe, d.medico, d.fonte)
    }
}
