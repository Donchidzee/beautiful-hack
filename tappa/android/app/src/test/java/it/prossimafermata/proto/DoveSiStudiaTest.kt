package it.prossimafermata.proto

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** «Dove si studia» on the home, with the same cases as `livello()` in shared/test/contenuti.test.js. */
class DoveSiStudiaTest {
    private val d = Condivisi.contenuti.doveSiStudia!!
    private val m = Condivisi.contenuti.mappa!!
    private val luoghi: Luoghi by lazy { Luoghi(File(System.getProperty("luoghi.json") ?: error("luoghi.json not set")).readText()) }
    private val europei by lazy { DoveSiStudia.europei(d, luoghi) }
    private val lazio = 41.9 to 12.5
    private val piemonte = 45.0 to 7.7

    private fun luogo(nome: String, paese: String, lat: Double, lon: Double, studi: Int, livello: Livello = Livello.CITTA) =
        LuogoMappa(nome, paese, lat, lon, livello, List(studi) { StudioMappa("$nome-$it", "CTIS", "", "", true, "", "", "", "") })

    @Test
    fun `Europe beats the rest of the world, Italy beats Europe, near you within the distance chosen`() {
        // Ampulla of Vater, Europe-only case: one CTIS trial in France, three US sites → «In Europa».
        val vater = listOf(luogo("Francia", "Francia", 46.6, 2.4, 1, Livello.PAESE), luogo("Houston", "Stati Uniti", 29.7, -95.4, 3))
        assertEquals(DoveSiStudia.Raggiunto(2, paesi = listOf("Francia")), DoveSiStudia.livello(vater, lazio, 300, europei))
        assertEquals(1, DoveSiStudia.livello(listOf(luogo("Boston", "Stati Uniti", 42.4, -71.1, 2)), null, null, europei).livello)
        val roma = listOf(luogo("Roma", "Italia", 41.88, 12.5, 2), luogo("Milano", "Italia", 45.45, 9.22, 5))
        assertEquals(4, DoveSiStudia.livello(roma, lazio, 100, europei).livello)
        assertEquals(3, DoveSiStudia.livello(roma, piemonte, 100, europei).livello)
        assertEquals(3, DoveSiStudia.livello(roma, null, null, europei).livello)
        // Only an Italy whole-country pin (town unknown): «In Italia», never «Italia, circa 0 km».
        assertEquals(3, DoveSiStudia.livello(listOf(luogo("Italia", "Italia", 41.9, 12.5, 1, Livello.PAESE)), lazio, 100, europei).livello)
        assertEquals(0, DoveSiStudia.livello(emptyList(), null, null, europei).livello)
    }

    @Test
    fun `the home's sentence for Europe never names Italy as the place, and agrees with the map's totals`() {
        val vater = listOf(luogo("Francia", "Francia", 46.6, 2.4, 1, Livello.PAESE), luogo("Houston", "Stati Uniti", 29.7, -95.4, 3))
        val e = DoveSiStudia.esito(EsitoMappa(vater, 4, 7), "tumore dell'ampolla di Vater", lazio, 300, d, luoghi)
        assertEquals(2, e.livello)
        assertEquals(d.titoli[2], e.titolo)
        assertTrue(e.frase, e.frase.startsWith("Ci sono studi aperti in Europa: Francia."))
        assertFalse(e.frase, e.frase.contains("in Italia:") || e.frase.contains("{"))
        assertTrue(e.conteggio, e.conteggio.contains("4") && e.conteggio.contains("7"))
        // Italy with only a country-wide pin: no empty list of towns.
        val soloItalia = DoveSiStudia.esito(EsitoMappa(listOf(luogo("Italia", "Italia", 41.9, 12.5, 1, Livello.PAESE)), 1, 1), "x", null, null, d, luoghi)
        assertEquals("Ci sono studi aperti in Italia.", soloItalia.frase)
    }

    @Test
    fun `CTIS fallback words are specific, never generic`() {
        assertEquals(listOf("ampulla", "vater"), StudiMappa.paroleCtis("ampulla of vater", m.paroleGeneriche))
        assertEquals(listOf("sclerosis"), StudiMappa.paroleCtis("multiple sclerosis", m.paroleGeneriche))
        assertEquals(listOf("breast"), StudiMappa.paroleCtis("breast cancer", m.paroleGeneriche))
        assertEquals("ampulla of vater", Condivisi.contenuti.dizionario["ampolla di vater"])
    }

    @Test
    fun `nothing for the whole term in CTIS, one search per specific word, merged without repeats`() = runBlocking {
        val cercati = mutableListOf<String>()
        val prova = """{"data":[{"ctNumber":"2024-511070-68-01","ctStatus":4,"trialPhase":"Phase II","conditions":"ampulla","ageGroup":"18-64 years","trialCountries":["France:1"]}]}"""
        val esito = StudiMappa.cerca("ampulla of vater", true, m, luoghi) { url, corpo ->
            when {
                corpo != null -> {
                    val parola = Regex("\"medicalCondition\":\"([^\"]+)\"").find(corpo)!!.groupValues[1]
                    cercati += parola
                    if (parola == "ampulla of vater") """{"data":[]}""" else prova
                }
                else -> """{"studies":[]}"""
            }
        }
        assertEquals(listOf("ampulla of vater", "ampulla", "vater"), cercati)
        assertEquals(1, esito.studi)
        assertEquals(2, DoveSiStudia.livello(esito.luoghi, lazio, 300, DoveSiStudia.europei(d, luoghi)).livello)
    }

    @Test
    fun `no study path gives a link, the message for the doctor has the registry and the code, never http`() {
        val s = StudioMappa("2024-511070-68-01", StudiMappa.FONTE_CTIS, StudiMappa.linkCtis("2024-511070-68-01"), "", true, "", "", "", "")
        val testo = StudiMappa.messaggioMedico(m, s, "Francia")
        assertTrue(testo, testo.contains("2024-511070-68-01") && testo.contains("CTIS") && testo.contains("Francia"))
        assertFalse(testo, testo.contains("http") || testo.contains("{"))
        val g = StudioMappa("NCT07199127", StudiMappa.FONTE_CTGOV, "", "", true, "", "", "", "")
        assertFalse(StudiMappa.messaggioMedico(m, g, "Milano (Italia)").contains("http"))
        assertFalse(m.fonti.isEmpty())
    }

    @Test
    fun `an Italian site goes on its town's point, not on a wrong registry point`() {
        val json = """{"studies":[{"protocolSection":{"identificationModule":{"nctId":"NCT07199127"},
            "statusModule":{"overallStatus":"RECRUITING"},
            "contactsLocationsModule":{"locations":[{"status":"RECRUITING","city":"Milan","country":"Italy","geoPoint":{"lat":42.78235,"lon":12.59836}}]}}}]}"""
        val posti = mutableListOf<LuogoMappa>()
        StudiMappa.analizzaCtgov(json, true, m, luoghi) { posti += it }
        assertEquals("Milano", posti.single().nome)
        assertTrue(posti.single().lat > 45.0)
        // From Lazio, Milan is far beyond 300 km: «In Italia», not «vicino a te».
        assertEquals(3, DoveSiStudia.livello(posti, lazio, 300, europei).livello)
    }

    @Test
    fun `a ClinicalTrials gov study counts only if it names the illness`() {
        val g = m.paroleGeneriche
        assertFalse(StudiMappa.pertinente("ampulla of vater", listOf("Duodenum Cancer", "Familial Adenomatous Polyposis", "Duodenal Polyposis"), g))
        assertTrue(StudiMappa.pertinente("ampulla of vater", listOf("Ampullary Carcinoma", "Ampulla of Vater Cancer"), g))
        assertTrue(StudiMappa.pertinente("multiple sclerosis", listOf("Relapsing Multiple Sclerosis"), g))
        assertTrue(StudiMappa.pertinente("breast cancer", listOf("Breast Neoplasms"), g))
        assertTrue(StudiMappa.pertinente("cancer", listOf("Lung Cancer"), g))
        // In the parser: the Milan duodenum study is dropped for «ampulla of vater».
        val json = """{"studies":[{"protocolSection":{"identificationModule":{"nctId":"NCT07199127"},
            "statusModule":{"overallStatus":"RECRUITING"},"conditionsModule":{"conditions":["Duodenum Cancer"]},
            "contactsLocationsModule":{"locations":[{"status":"RECRUITING","city":"Milan","country":"Italy","geoPoint":{"lat":45.46,"lon":9.19}}]}}}]}"""
        val posti = mutableListOf<LuogoMappa>()
        StudiMappa.analizzaCtgov(json, true, m, luoghi, "ampulla of vater") { posti += it }
        assertTrue(posti.isEmpty())
    }
}
