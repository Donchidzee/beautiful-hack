package it.prossimafermata.proto

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import it.prossimafermata.proto.ui.Colori
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.max
import kotlin.math.min

/** The onboarding's accessibility: what TalkBack says, how the layout adapts to big fonts, and text contrast. */
class AccessibilitaTest {
    private val a = Condivisi.contenuti.onboarding!!.accessibilita

    @Test
    fun `the strings come from the shared content`() {
        for (s in listOf(a.tappaDice, a.haiRisposto, a.progresso, a.benvenuto, a.scrive, a.saltaAiuto, a.campoMalattia,
            a.campoAiuto, a.invia, a.regioniAiuto, a.chiama112, a.riepilogo)) assertTrue(s.isNotBlank())
        assertTrue(a.chiama112.contains("112"))
    }

    @Test
    fun `bubbles say who is speaking`() {
        assertEquals("Tappa dice: Ciao, sono Tappa!", Accessibilita.tappaDice(a, "Ciao, sono Tappa!"))
        assertEquals("Hai risposto: Per me", Accessibilita.haiRisposto(a, "Per me"))
    }

    @Test
    fun `progress is welcome at the intro, then question n of 4`() {
        assertEquals(a.benvenuto, Accessibilita.progresso(a, -1, 4))
        assertEquals("Domanda 1 di 4", Accessibilita.progresso(a, 0, 4))
        assertEquals("Domanda 4 di 4", Accessibilita.progresso(a, 3, 4))
        assertEquals("the end counts as the last question", "Domanda 4 di 4", Accessibilita.progresso(a, 4, 4))
    }

    @Test
    fun `the summary is one sentence`() {
        assertEquals(
            "Riepilogo delle tue risposte: Per me, sclerosi multipla, Campania, Fino a 300 km",
            Accessibilita.riepilogo(a, listOf("Per me", "sclerosi multipla", "Campania", "Fino a 300 km")),
        )
    }

    @Test
    fun `big fonts and reduced motion`() {
        assertEquals(2, Accessibilita.colonneRegioni(1.0f))
        assertEquals(2, Accessibilita.colonneRegioni(1.15f))
        assertEquals(1, Accessibilita.colonneRegioni(1.3f))
        assertEquals(1, Accessibilita.colonneRegioni(2.0f))
        assertTrue(Accessibilita.animazioniRidotte(0f))
        assertFalse(Accessibilita.animazioniRidotte(1f))
        assertFalse(Accessibilita.animazioniRidotte(0.5f))
    }

    private fun contrasto(a: Color, b: Color): Double {
        val la = a.luminance().toDouble()
        val lb = b.luminance().toDouble()
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    @Test
    fun `every text colour passes AA on its background`() {
        val coppie = listOf(
            Color.White to Colori.Teal, // filled buttons
            Color.White to Colori.Rosso, // the emergency button
            Colori.TealScuro to Color.White, // links, outlined buttons, headings
            Colori.TealScuro to Colori.TealTenue, // the summary card, the «Per te» card
            Colori.TealScuro to Colori.Sfondo,
            Colori.Inchiostro to Color.White,
            Colori.Inchiostro to Colori.TealTenue,
            Colori.Inchiostro to Colori.RossoTenue,
            Colori.Inchiostro to Colori.Avviso, // the footer
            Colori.TestoTenue to Color.White,
            Colori.TestoTenue to Colori.Sfondo, // «Salta», the example label
            Colori.TestoTenue to Colori.TealTenue,
            Colori.TestoTenue to Colori.Avviso,
        )
        for ((testo, sfondo) in coppie) {
            val r = contrasto(testo, sfondo)
            assertTrue("$testo on $sfondo: $r", r >= 4.5)
        }
        assertTrue(contrasto(Colori.TealScuro, Color.White) > 6.0)
    }
}
