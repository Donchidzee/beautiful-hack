package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

/** The home-screen widget's state: the same «Dove si studia» as the app, its texts from contenuti.json. */
class WidgetTest {
    private val c = Condivisi.contenuti
    private val d = c.doveSiStudia!!
    private val w = c.widget!!
    private val oggi = LocalDate.of(2026, 12, 1)

    private fun esito(livello: Int, frase: String = d.frasi[livello]) = DoveSiStudia.Esito(livello, d.titoli[livello], frase, "")

    @Test
    fun `each level saves its title from the JSON, the filled sentence and today's date`() {
        for (livello in 0..4) {
            val frase = d.frasi[livello].replace("{malattia}", "sclerosi multipla").replace("{paesi}", "Francia")
                .replace("{luoghi}", "Milano").replace("{luogo}", "Roma").replace("{km}", "3")
            val s = WidgetDove.stato(esito(livello, frase), "sclerosi multipla", oggi)
            assertEquals(livello, s.livello)
            assertEquals(d.titoli[livello], s.titolo)
            assertFalse(s.frase, s.frase.contains("{"))
            assertFalse(s.frase.contains("http"))
            assertEquals("01/12/2026", s.aggiornato)
            assertEquals("Aggiornato il 01/12/2026", WidgetDove.aggiornato(s, w))
        }
    }

    @Test
    fun `TalkBack hears the step as on the home («In Europa, 2 di 4»)`() {
        val s = WidgetDove.stato(esito(2), "tumore dell'ampolla di Vater", oggi)
        assertEquals("tumore dell'ampolla di Vater: ${d.titoli[2]}. ${d.passi[1]}, 2 di 4.", WidgetDove.descrizione(s, d))
        assertEquals("In Europa", d.passi[1])
        val nessuno = WidgetDove.stato(esito(0), "x", oggi)
        assertEquals("x: ${d.titoli[0]}.", WidgetDove.descrizione(nessuno, d))
    }

    @Test
    fun `the four step labels and the empty text come from the shared content`() {
        assertEquals(listOf("Nel mondo", "In Europa", "In Italia", "Vicino a te"), d.passi)
        assertTrue(w.vuoto.isNotBlank())
        assertTrue(w.android.size >= 3 && w.iphone.size >= 3)
        assertTrue(w.nota.contains("dati"))   // the doctor and the 112 are in the guide's warning line
        for (t in listOf(w.nome, w.descrizione, w.vuoto, w.guidaIntro, w.nota) + w.android + w.iphone) assertFalse(t, t.contains("http"))
    }
}
