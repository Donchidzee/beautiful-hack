package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** «Cure autorizzate»: the counts, the three branches, and the real EMA + AIFA asset. */
class TrattamentiTest {
    private val t = Condivisi.contenuti.trattamenti!!

    private val prova = Trattamenti.da(
        """{"medicinali": [
            [" relapsing forms of multiple sclerosis in adults ", "L04AA", 1, 1],
            [" multiple sclerosis with active disease ", "L04AG", 1, 0],
            [" primary progressive multiple sclerosis ", "L04AA", 0, 0],
            [" amyotrophic lateral sclerosis ", "N07XX", 1, 1],
            [" not multiple sclerosisx ", "X", 1, 1],
            ["bad row"]
        ]}""",
    )

    @Test
    fun `the key is lowercase, alphanumeric and padded`() {
        assertEquals(" multiple sclerosis ", Trattamenti.chiave("Multiple Sclerosis"))
        assertEquals(" type 1 diabetes mellitus ", Trattamenti.chiave("type-1  diabetes, mellitus!"))
    }

    @Test
    fun `counts on a small fixture, whole words only`() {
        assertEquals(Trattamenti.Conteggio(3, 2, 1), prova.conta("multiple sclerosis"))
        assertEquals(Trattamenti.Conteggio(1, 1, 1), prova.conta("amyotrophic lateral sclerosis"))
        assertEquals(Trattamenti.Conteggio(0, 0, 0), prova.conta("migraine disorders"))
        assertEquals("too short to be a term", Trattamenti.Conteggio(0, 0, 0), prova.conta("ms"))
    }

    @Test
    fun `the three branches`() {
        assertEquals(listOf(t.senzaTermine), prova.testo(null, "CFTR", t))
        assertEquals(listOf(t.senzaTermine), prova.testo("  ", "CFTR", t))
        assertEquals(listOf(t.nessuno.replace("{malattia}", "emicrania")), prova.testo("migraine disorders", "emicrania", t))
        assertEquals(
            listOf(
                t.trovati.replace("{n}", "3").replace("{malattia}", "sclerosi multipla"),
                t.italia.replace("{it}", "2").replace("{ssn}", "1"),
                t.medico,
            ),
            prova.testo("multiple sclerosis", "sclerosi multipla", t),
        )
        assertEquals(2, t.fonti.size)
    }

    @Test
    fun `the real asset has medicines for multiple sclerosis`() {
        val percorso = System.getProperty("trattamenti.json") ?: error("system property trattamenti.json not set")
        val vero = Trattamenti.da(File(percorso).readText())
        val n = vero.conta("multiple sclerosis")
        assertTrue("$n", n.europa > 10)
        assertTrue("$n", n.italia <= n.europa && n.ssn <= n.europa)
    }
}
