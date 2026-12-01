package it.prossimafermata.proto

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** «Dove ci si cura in Italia»: the specialty rules, the lines, the nearest regions, and the open data's shape. */
class DoveTest {
    private val c = Condivisi.contenuti
    private val d = c.dove!!
    private val testoReparti = File(System.getProperty("reparti.json") ?: error("system property reparti.json not set")).readText()
    private val reparti = Reparti.da(testoReparti)

    private val prova = Disciplina(
        "neurologia",
        mapOf(
            "Campania" to RepartoRegione(5, mapOf("Napoli" to 3, "Salerno" to 1, "Avellino" to 1, "Caserta" to 1)),
            "Lazio" to RepartoRegione(3, mapOf("Roma" to 3)),
            "Puglia" to RepartoRegione(2, mapOf("Bari" to 2)),
            "Lombardia" to RepartoRegione(10, mapOf("Milano" to 10)),
            "Molise" to RepartoRegione(0, emptyMap()),
        ),
    )

    @Test
    fun `the first matching rule gives the codes`() {
        assertEquals(listOf("32", "75"), Dove.codici("sclerosi multipla", c.specialita))
        assertEquals(listOf("43", "28", "75"), Dove.codici("vescica neurologica", c.specialita))
        assertEquals(emptyList<String>(), Dove.codici("CFTR", c.specialita))
        assertEquals(emptyList<String>(), Dove.codici("", c.specialita))
        for (regola in c.specialita) for (codice in regola.codici) assertNotNull(codice, reparti.discipline[codice])
    }

    @Test
    fun `a line for the person's region`() {
        val riga = Dove.riga(d, prova, Regioni.perNome("Campania"))
        assertEquals(
            d.riga.replace("{specialita}", "Neurologia").replace("{n}", "5").replace("{regione}", "Campania")
                .replace("{comuni}", "Napoli, Avellino e Caserta").replace("{tot}", "20"),
            riga,
        )
        assertEquals(d.rigaItalia.replace("{specialita}", "Neurologia").replace("{tot}", "20"), Dove.riga(d, prova, null))
        assertEquals("a, b e c", Dove.elenco(listOf("a", "b", "c")))
        assertEquals("a e b", Dove.elenco(listOf("a", "b")))
    }

    @Test
    fun `one hospital is singular`() {
        assertEquals("Neurologia: 1 ospedale in Molise, a Isernia. In Italia 11 ospedali.",
            Dove.singolare("Neurologia: 1 ospedali in Molise, a Isernia. In Italia 11 ospedali."))
        val una = prova.copy(regioni = mapOf("Molise" to RepartoRegione(1, mapOf("Isernia" to 1))))
        val riga = Dove.riga(d, una, Regioni.perNome("Molise"))
        assertTrue(riga, !riga.contains("1 ospedali"))
    }

    @Test
    fun `no ward in the region names the two nearest that have it`() {
        val senzaCampania = prova.copy(regioni = prova.regioni + ("Campania" to RepartoRegione(0, emptyMap())))
        val campania = Regioni.perNome("Campania")!!
        assertEquals("Lazio (3), Puglia (2)", Dove.piuVicine(senzaCampania, campania))
        assertEquals(
            d.rigaNessuno.replace("{specialita}", "Neurologia").replace("{regione}", "Campania").replace("{altre}", "Lazio (3), Puglia (2)"),
            Dove.riga(d, senzaCampania, campania),
        )
    }

    @Test
    fun `the section, with and without a rule`() {
        val s = Dove.sezione("sclerosi multipla", "Campania", c, reparti)!!
        assertEquals(d.titolo, s.titolo)
        assertEquals(2, s.righe.size)
        assertTrue(s.righe[0], s.righe[0].startsWith("Neurologia: "))
        assertTrue(s.reparti!!.contains("neurologia e "))
        val ignota = Dove.sezione("CFTR", "Campania", c, reparti)!!
        assertEquals(listOf(d.nonSo), ignota.righe)
        assertEquals(d.medico, ignota.medico)
        assertTrue(Dove.sezione("sclerosi multipla", null, c, reparti)!!.righe.last() == d.senzaRegione)
    }

    @Test
    fun `the open data holds no hospital names`() {
        val discipline = Json.parseToJsonElement(testoReparti).jsonObject.getValue("discipline").jsonObject
        assertTrue(discipline.size > 20)
        for ((codice, disciplina) in discipline) {
            val oggetto = disciplina.jsonObject
            assertEquals(codice, setOf("nome", "regioni"), oggetto.keys)
            for ((regione, dati) in oggetto.getValue("regioni").jsonObject) {
                assertEquals("$codice $regione", setOf("comuni", "ospedali"), (dati as JsonObject).keys)
                assertNotNull(regione, Regioni.perNome(regione))
            }
        }
    }
}
