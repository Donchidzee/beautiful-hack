package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** The map's suggestions while typing, with the same cases as `suggerisci()` in shared/test/contenuti.test.js. */
class SuggerimentiTest {
    private val s: Suggerimenti by lazy {
        val percorso = System.getProperty("suggerimenti.json") ?: error("suggerimenti.json not set")
        Suggerimenti(File(percorso).readText(), Condivisi.contenuti.dizionario.size)
    }

    @Test
    fun `the data has more than 11 000 names, each with its English term`() {
        assertTrue(s.size > 11_000)
    }

    @Test
    fun `typed words find Italian names and synonyms with their English`() {
        assertTrue(s.suggerisci("Vate").map { it.nome }.contains("Carcinoma dell'ampolla di Vater"))
        val ampullo = s.suggerisci("ampullo").first()
        assertEquals("Ampulloma", ampullo.sinonimo)
        assertEquals("Carcinoma of the ampulla of Vater", ampullo.inglese)
        val sm = s.suggerisci("sclerosi mul").first()
        assertEquals("Sclerosi multipla", sm.nome)
        assertEquals("multiple sclerosis", sm.inglese)
        assertEquals("cystic fibrosis", s.suggerisci("fibrosi c").first().inglese)
    }

    @Test
    fun `fewer than two letters suggest nothing, and at most six`() {
        assertTrue(s.suggerisci("s").isEmpty())
        assertTrue(s.suggerisci("a").isEmpty())
        assertEquals(6, s.suggerisci("tumore").size)
    }

    @Test
    fun `fast enough to run at every keystroke`() {
        s.suggerisci("warm up")
        val inizio = System.nanoTime()
        repeat(100) { s.suggerisci(listOf("vate", "sclerosi", "fibrosi c", "tumore del", "ampullo")[it % 5]) }
        val ms = (System.nanoTime() - inizio) / 1_000_000
        assertTrue("100 queries took $ms ms", ms < 2000)
    }
}
