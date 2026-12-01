package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/** Nearby pharmacies on the JVM, with the same files and cases as shared/test/contenuti.test.js. */
class FarmacieTest {
    private val t = Condivisi.contenuti.farmacie!!
    private val elenco: ElencoFarmacie by lazy {
        ElencoFarmacie(File(System.getProperty("farmacie.json") ?: error("farmacie.json not set")).readText())
    }
    private val maxxi = 41.9283 to 12.4667

    @Test
    fun `the town is found in the question, never a common word`() {
        assertEquals("Bologna", elenco.comune("farmacie a Bologna", t))
        assertEquals("Roma", elenco.comune("Mi serve una farmacia di turno a Roma", t))
        assertEquals("San Lazzaro Di Savena", elenco.comune("una farmacia vicino a San Lazzaro di Savena, a piedi", t))
        assertNull(elenco.comune("C'è una farmacia vicino a me?", t))
        assertNull(elenco.comune("farmacia a piedi da casa", t))
        assertNull(elenco.comune("farmacia aperta ora in zone tranquille", t))
        assertEquals("Bologna", elenco.comuneDaNome("a Bologna", t))
    }

    @Test
    fun `near the MAXXI the nearest pharmacy is within walking distance`() {
        val r = Farmacie.risposta(RichiestaFarmacia(aPiedi = true), maxxi, t, elenco)
        assertEquals(t.quante, r.farmacie.size)
        assertTrue(r.farmacie.all { (it.km ?: 99.0) <= t.aPiediKm })
        assertTrue(r.farmacie.zipWithNext().all { (a, b) -> a.km!! <= b.km!! })
        assertTrue(r.testo, r.testo.contains("minuti a piedi"))
        assertTrue(r.testo.contains("farmacista") && r.testo.contains("112"))
        assertEquals(t.privacy, r.nota)
    }

    @Test
    fun `without a town or a position Tappa asks for them, with the button`() {
        val r = Farmacie.risposta(RichiestaFarmacia(), null, t, elenco)
        assertEquals(Azione.USA_POSIZIONE, r.azione)
        assertTrue(r.farmacie.isEmpty())
        val roma = Farmacie.risposta(RichiestaFarmacia(comune = "Roma"), null, t, elenco)
        assertEquals(t.quante, roma.farmacie.size)
        assertTrue(roma.testo.startsWith("A Roma ci sono"))
        val quartiere = Farmacie.risposta(RichiestaFarmacia(luogoScritto = "Trastevere"), null, t, elenco)
        assertTrue(quartiere.testo.contains("Trastevere"))
    }

    @Test
    fun `plain Italian numbers and the model's JSON`() {
        assertEquals("350 metri", Farmacie.distanza(0.34))
        assertEquals("1,4 km", Farmacie.distanza(1.42))
        assertEquals("12 km", Farmacie.distanza(12.2))
        val c = Farmacie.leggiCapisci("```json\n{\"farmacia\": true, \"luogo\": \"Bologna\", \"aPiedi\": false}\n```")
        assertNotNull(c)
        assertEquals("Bologna", c!!.luogo)
        assertNull(Farmacie.leggiCapisci("non lo so"))
    }

    @Test
    fun `pharmacy questions are routed after the safety guards`() {
        assertEquals(Instradatore.FARMACIE, Condivisi.instradatore.rispondi("Dov'è la farmacia più vicina?").id)
        assertEquals("emergenza", Condivisi.instradatore.rispondi("Ho un forte dolore al petto, dov'è la farmacia?").id)
        assertEquals("acquisto", Condivisi.instradatore.rispondi("Posso comprarla in una farmacia online?").id)
    }
}
