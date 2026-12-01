package it.prossimafermata.proto

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.io.IOException

/** «Studi sulla mappa» on the JVM: same phases and towns as shared/test/contenuti.test.js, and both registries faked. */
class StudiMappaTest {
    private val m = Condivisi.contenuti.mappa!!
    private val luoghi: Luoghi by lazy { Luoghi(File(System.getProperty("luoghi.json") ?: error("luoghi.json not set")).readText()) }

    @Test
    fun `phases from both registries become one plain scale`() {
        assertEquals("3", StudiMappa.fase("Therapeutic confirmatory  (Phase III)"))
        assertEquals("2", StudiMappa.fase("Therapeutic exploratory (Phase II)"))
        assertEquals("1", StudiMappa.fase("Human Pharmacology (Phase I)- First administration to humans"))
        assertEquals("1-2", StudiMappa.fase("Phase I and Phase II (Integrated)- Other"))
        assertEquals("2-3", StudiMappa.fase("Phase II and Phase III (Integrated)"))
        assertEquals("4", StudiMappa.fase("Therapeutic use (Phase IV)"))
        assertEquals("2-3", StudiMappa.fase("PHASE2,PHASE3"))
        assertEquals("altro", StudiMappa.fase("NA"))
        assertEquals(setOf("1", "1-2", "2", "2-3", "3", "4", "altro"), m.fasi.keys)
    }

    @Test
    fun `Italian towns written by the registries land on the right town`() {
        assertEquals("Milano", luoghi.comuneItaliano("Milano (MI)")?.nome)
        assertEquals("Roma", luoghi.comuneItaliano("ROMA")?.nome)
        assertEquals("Rozzano", luoghi.comuneItaliano("Rozzano")?.nome)
        assertEquals("San Giovanni Rotondo", luoghi.comuneItaliano("San Giovanni Rotondo FG")?.nome)
        assertEquals("Napoli", luoghi.comuneItaliano("Napoli")?.nome)
        assertNull(luoghi.comuneItaliano("Nowhere"))
        assertEquals("Francia", luoghi.paesi["France"]?.nome)
    }

    private val ricercaCtis = """{"data":[
        {"ctNumber":"2026-000001-01-00","ctStatus":4,"trialPhase":"Therapeutic confirmatory  (Phase III)","conditions":"Multiple sclerosis",
         "ageGroup":"18-64 years","startDateEU":"19/11/2026","trialCountries":["Italy:2","France:3"]},
        {"ctNumber":"2026-000002-02-00","ctStatus":3,"trialPhase":"Therapeutic exploratory (Phase II)","conditions":"Multiple sclerosis",
         "ageGroup":"65+ years","trialCountries":["Germany:4"]}]}"""
    private val schedaCtis = """{"authorizedApplication":{"authorizedPartsII":[
        {"mscInfo":{"countryName":"Italy"},"trialSites":[
            {"organisationAddressInfo":{"organisation":{"name":"NON MOSTRARE"},"address":{"city":"Milano (MI)"}}},
            {"organisationAddressInfo":{"organisation":{"name":"NON MOSTRARE"},"address":{"city":"Roma​"}}}]},
        {"mscInfo":{"countryName":"France"},"trialSites":[{"organisationAddressInfo":{"address":{"city":"Paris"}}}]}]}}"""
    private val ctgov = """{"studies":[{"protocolSection":{
        "identificationModule":{"nctId":"NCT00000001"},
        "statusModule":{"overallStatus":"RECRUITING","startDateStruct":{"date":"2025-11-25"}},
        "conditionsModule":{"conditions":["Multiple Sclerosis"]},"designModule":{"phases":["PHASE2"]},
        "eligibilityModule":{"minimumAge":"18 Years","maximumAge":"75 Years"},
        "contactsLocationsModule":{"locations":[
            {"status":"RECRUITING","city":"Milan","country":"Italy","geoPoint":{"lat":45.46,"lon":9.19}},
            {"status":"COMPLETED","city":"Boston","country":"United States","geoPoint":{"lat":42.36,"lon":-71.06}},
            {"status":"RECRUITING","city":"Senza punto","country":"Spain"}]}}}]}"""

    private fun finto(ctisGiu: Boolean = false, ctgovGiu: Boolean = false): Scarica = { url, corpo ->
        when {
            url.endsWith("/search") -> if (ctisGiu) throw IOException("giù") else {
                assertTrue(corpo!!.contains("\"medicalCondition\":\"multiple sclerosis\""))
                ricercaCtis
            }
            url.contains("/retrieve/2026-000001-01-00") -> schedaCtis
            url.contains("clinicaltrials.gov") -> if (ctgovGiu) throw IOException("giù") else ctgov
            else -> error("unexpected $url")
        }
    }

    @Test
    fun `both registries become places merged by town with totals and official links`() = runBlocking {
        val e = StudiMappa.cerca("multiple sclerosis", true, m, luoghi, finto())
        assertEquals(3, e.studi)
        // CTIS: 2 Italian sites + France 3 + Germany 4; ClinicalTrials.gov: Milan (the US site is closed, Spain has no point).
        assertEquals(2 + 3 + 4 + 1, e.centri)
        val milano = e.luoghi.single { it.nome == "Milano" }
        assertEquals(Livello.CITTA, milano.livello)
        assertEquals(listOf("2026-000001-01-00", "NCT00000001"), milano.studi.map { it.codice })
        assertTrue(milano.aperto)
        assertTrue(e.luoghi.any { it.nome == "Roma" })
        val francia = e.luoghi.single { it.paese == "Francia" }
        assertEquals(Livello.PAESE, francia.livello)
        val germania = e.luoghi.single { it.paese == "Germania" }
        assertFalse(germania.aperto)
        assertEquals(m.stati["ctis3"], germania.studi.single().stato)
        val ctis = milano.studi.first()
        assertEquals("https://euclinicaltrials.eu/search-for-clinical-trials/?lang=it&EUCT=2026-000001-01-00", ctis.link)
        assertEquals(m.fasi["3"], ctis.fase)
        assertEquals("18-64 anni", ctis.eta)
        val nct = milano.studi.last()
        assertEquals("https://clinicaltrials.gov/study/NCT00000001", nct.link)
        assertEquals("da 18 a 75 anni", nct.eta)
        assertEquals(m.fasi["2"], nct.fase)
        assertTrue(e.luoghi.none { it.nome.contains("Boston") })
    }

    @Test
    fun `rules 2 and 10 - only code, status, phase, condition, ages and start reach the screen`() = runBlocking {
        val e = StudiMappa.cerca("multiple sclerosis", true, m, luoghi, finto())
        val campi = StudioMappa::class.java.declaredFields.map { it.name }.filter { !it.startsWith("$") }.toSet()
        assertEquals(setOf("codice", "fonte", "link", "stato", "aperto", "fase", "condizione", "eta", "inizio"), campi)
        assertTrue(e.luoghi.none { l -> l.nome.contains("MOSTRARE") || l.studi.any { it.toString().contains("MOSTRARE") } })
    }

    @Test
    fun `one registry down still shows the other, both down is an error`() = runBlocking {
        val soloCtgov = StudiMappa.cerca("multiple sclerosis", true, m, luoghi, finto(ctisGiu = true))
        assertEquals(1, soloCtgov.studi)
        val soloCtis = StudiMappa.cerca("multiple sclerosis", true, m, luoghi, finto(ctgovGiu = true))
        assertEquals(2, soloCtis.studi)
        val errore = runCatching { StudiMappa.cerca("multiple sclerosis", true, m, luoghi, finto(ctisGiu = true, ctgovGiu = true)) }
        assertTrue(errore.isFailure)
    }

    @Test
    fun `request shapes - recruiting only or every open status`() {
        assertTrue(StudiMappa.corpoCtis("multiple sclerosis", true).contains("\"status\":[4]"))
        assertTrue(StudiMappa.corpoCtis("x \"y\"", false).contains("\"status\":[2,3,4,5]"))
        assertTrue(StudiMappa.corpoCtis("x \"y\"", false).contains("\"medicalCondition\":\"x \\\"y\\\"\""))
        assertTrue(StudiMappa.urlCtgov("multiple sclerosis", true).contains("query.cond=multiple%20sclerosis"))
        assertFalse(StudiMappa.urlCtgov("multiple sclerosis", true).contains("ACTIVE_NOT_RECRUITING"))
        assertTrue(StudiMappa.urlCtgov("multiple sclerosis", false).contains("ACTIVE_NOT_RECRUITING"))
    }
}
