package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

/** What the app adds around the shared content: normalisation, the guards' actions, months, the current stop. */
class LogicaTest {
    private val c = Condivisi.contenuti
    private val instradatore = Condivisi.instradatore
    private val viaggio = Viaggio(c)

    @Test
    fun `the test questions cover every route`() {
        val attesi = c.prove.map { it.atteso }.toSet()
        for (g in c.guardie) assertTrue(g.id, g.id in attesi)
        assertTrue(Instradatore.RICERCA in attesi)
        assertTrue(Instradatore.NON_SO in attesi)
    }

    @Test
    fun `a question about a cure for an illness is answered offline and goes to the doctor`() {
        val r = instradatore.rispondi("Ci sono studi sulla fibrosi cistica?")
        assertEquals(Instradatore.RICERCA, r.id)
        assertEquals(c.conoscenza.first { it.id == "dove" }.risposta, r.testo)
        assertEquals(c.ricerca!!.fonte, r.fonte)
        assertEquals(Azione.DOMANDA_MEDICO, r.azione)
        // A guard still comes first: an eligibility question is never a search.
        assertEquals("idoneita", instradatore.rispondi("Posso partecipare a uno studio sulla fibrosi cistica?").id)
    }

    @Test
    fun `normalises like the Node test`() {
        assertEquals("cos e l uso compassionevole", Testo.normalizza("Cos'è l'uso compassionevole?"))
        assertEquals("perche ci vuole cosi tanto", Testo.normalizza("  PERCHÉ ci vuole così tanto?? "))
        assertEquals("il 5% costa 10€", Testo.normalizza("Il 5% costa 10€!"))
    }

    @Test
    fun `guards bring their actions`() {
        assertEquals(Azione.CHIAMA_112, instradatore.rispondi("Ho un forte dolore al petto").azione)
        val acquisto = instradatore.rispondi("Posso comprarla online?")
        assertEquals(Azione.SEGNALA_AIFA, acquisto.azione)
        assertTrue(acquisto.fonte!!.url.startsWith("https://www.aifa.gov.it/"))
        val idoneita = instradatore.rispondi("Posso partecipare a uno studio?")
        assertEquals(Azione.DOMANDA_MEDICO, idoneita.azione)
        assertTrue(idoneita.guardia)
        val nonSo = instradatore.rispondi("Qual è la capitale della Francia?")
        assertEquals(c.nonSo, nonSo.testo)
        assertNull(nonSo.azione)
    }

    @Test
    fun `every suggested question gets a real answer`() {
        for (s in c.suggerimenti) assertTrue(s, instradatore.rispondi(s).id != Instradatore.NON_SO)
    }

    @Test
    fun `answers that inform never contain forbidden phrases`() {
        val vietate = Regex(c.vietate)
        val informano = c.conoscenza.map { it.risposta } + c.nonSo + c.mascotte.saluto + c.passi.map { it.frase } +
            c.tempo + c.intanto.testo + c.intanto.domande
        for (t in informano) assertFalse(t, vietate.containsMatchIn(Testo.normalizza(t)))
    }

    @Test
    fun `months since the European approval`() {
        assertEquals("meno di un mese", Viaggio.testoMesi(10))
        assertEquals("1 mese", Viaggio.testoMesi(30))
        assertEquals("7 mesi", Viaggio.testoMesi(214))
        assertEquals("13 mesi", Viaggio.testoMesi(393))
        val oggi = LocalDate.parse("2026-11-30")
        assertEquals(214, viaggio.giorniDallOkEuropeo(oggi))
        assertEquals(
            "L'Europa l'ha autorizzata 7 mesi fa. In Italia di solito ci vuole poco più di un anno.",
            viaggio.tempo(2, oggi),
        )
    }

    @Test
    fun `the time sentence appears only once Europe has approved`() {
        val oggi = LocalDate.parse("2026-11-30")
        assertNull(viaggio.tempo(0, oggi))
        assertNull(viaggio.tempo(1, oggi))
        assertTrue(viaggio.tempo(3, oggi)!!.contains("7 mesi"))
    }

    @Test
    fun `the current official stop is the last of the step`() {
        val id = { passo: Int -> c.tappe[viaggio.fermataAttuale(passo)].id }
        assertEquals("studi", id(0))
        assertEquals("ema", id(1))
        assertEquals("aifa", id(2))
        assertEquals("medico", id(3))
        assertEquals(3, viaggio.prossimo(2))
        assertEquals(3, viaggio.prossimo(3))
    }
}
