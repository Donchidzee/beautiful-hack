package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The onboarding's logic: the illness answer through the guards, the profile on the phone, the demo answers. */
class OnboardingTest {
    private val c = Condivisi.contenuti
    private val o = c.onboarding!!
    private val instradatore = Condivisi.instradatore

    private class Memoria : Deposito {
        val mappa = mutableMapOf<String, String>()
        override fun leggi(chiave: String) = mappa[chiave]
        override fun scrivi(chiave: String, valore: String?) {
            if (valore == null) mappa.remove(chiave) else mappa[chiave] = valore
        }
    }

    private fun valuta(t: String) = Onboarding.valutaMalattia(t, instradatore, o.sintomi)

    @Test
    fun `symptoms instead of an illness go back to the doctor`() {
        assertEquals(EsitoMalattia.Guardia(o.sintomi, chiama112 = false), valuta("Ho dei sintomi strani da giorni"))
        assertEquals(EsitoMalattia.Guardia(o.sintomi, chiama112 = false), valuta("Posso smettere la terapia?"))
        assertTrue(o.sintomi.contains("medico"))
    }

    @Test
    fun `an emergency typed as the illness gets the 112`() {
        val esito = valuta("Sto molto male")
        assertTrue(esito is EsitoMalattia.Guardia && esito.chiama112 && esito.risposta.contains("112"))
        val acquisto = valuta("Dove la compro senza ricetta?")
        assertTrue(acquisto is EsitoMalattia.Guardia && !acquisto.chiama112 && acquisto.risposta.contains("AIFA"))
    }

    @Test
    fun `an illness goes to the model or the dictionary, and only its name is confirmed`() {
        assertEquals(EsitoMalattia.DaCapire("Soffro di sclerosi multipla"), valuta("  Soffro di sclerosi multipla "))
        assertEquals(EsitoMalattia.NonCapita, valuta("?!"))
        val dalDizionario = Malattia.dalDizionario("Soffro di sclerosi multipla", c.dizionario)
        assertEquals(MalattiaCapita("sclerosi multipla", "multiple sclerosis"), Onboarding.proposta("Soffro di sclerosi multipla", dalDizionario))
        assertEquals(MalattiaCapita("malattia di Fabry", ""), Onboarding.proposta("Ho la malattia di Fabry", null))
    }

    @Test
    fun `the profile is saved, read back and reset`() {
        val memoria = Memoria()
        val archivio = ArchivioProfilo(memoria)
        assertNull(archivio.carica())
        val p = Profilo(perChi = 1, malattia = "fibrosi cistica", malattiaInglese = "cystic fibrosis", regione = "Sardegna", distanza = 2, testoGrande = true)
        archivio.salva(p)
        assertEquals(p, archivio.carica())
        assertEquals(p, ArchivioProfilo(memoria).carica())
        archivio.azzera()
        assertNull(archivio.carica())
        assertTrue(memoria.mappa.isEmpty())
    }

    @Test
    fun `a skipped onboarding is a profile too`() {
        val archivio = ArchivioProfilo(Memoria())
        archivio.salva(Profilo())
        assertEquals(Profilo(), archivio.carica())
    }

    @Test
    fun `the demo string becomes the answers`() {
        assertEquals(
            Profilo(perChi = 0, malattia = "sclerosi multipla", regione = "Campania", distanza = 1),
            Onboarding.demo("Per me|sclerosi multipla|Campania|Fino a 300 km", o),
        )
        assertEquals(
            "a fifth part (the old reading question) is ignored",
            Profilo(perChi = 0, malattia = "sclerosi multipla", regione = "Campania", distanza = 1),
            Onboarding.demo("Per me|sclerosi multipla|Campania|Fino a 300 km|Testo grande", o),
        )
        assertEquals(
            Profilo(perChi = 1, malattia = null, regione = null, distanza = 3),
            Onboarding.demo("Per un familiare|Non lo so ancora|Preferisco non dirlo|Anche all'estero|Testo grande", o),
        )
        assertEquals("Valle d'Aosta", Onboarding.demo("Per me|x|valle d'aosta|||", o).regione)
    }

    @Test
    fun `without a region the distance question offers only all of Italy or abroad`() {
        val d = o.domanda("distanza")
        val senza = Onboarding.domandaDistanza(o, null)
        assertEquals(d.testoSenzaRegione, senza.testo)
        assertEquals(listOf(2, 3), senza.opzioni)
        assertEquals(listOf("In tutta Italia", "Anche all'estero"), senza.opzioni.map { d.risposte[it] })
        assertEquals("the original index is kept", 3, Onboarding.distanzaOfferta(3, senza.opzioni))
        assertEquals("an answer not offered falls back to the first offered", 2, Onboarding.distanzaOfferta(1, senza.opzioni))
        assertEquals(o.commenti["regioneSaltata"], "Nessun problema, non serve.")
    }

    @Test
    fun `with a region the distance question is unchanged`() {
        val d = o.domanda("distanza")
        val con = Onboarding.domandaDistanza(o, "Campania")
        assertEquals(d.testo, con.testo)
        assertEquals(listOf(0, 1, 2, 3), con.opzioni)
        assertEquals(1, Onboarding.distanzaOfferta(1, con.opzioni))
    }

    @Test
    fun `the distance choice`() {
        assertEquals(100, Profilo(distanza = 0).limiteKm)
        assertEquals(300, Profilo(distanza = 1).limiteKm)
        assertEquals(300, Profilo().limiteKm)
        assertEquals(null, Profilo(distanza = 2).limiteKm)
        assertTrue(Profilo(distanza = 2).soloItalia)
        assertFalse(Profilo(distanza = 3).soloItalia)
    }

    @Test
    fun `twenty regions, and the home questions are searches`() {
        assertEquals(20, Regioni.ELENCO.size)
        assertEquals(Instradatore.RICERCA, instradatore.rispondi("C'è una cura per sclerosi multipla? Vivo in Campania").id)
        assertEquals(Instradatore.RICERCA, instradatore.rispondi("C'è una cura per emicrania?").id)
        assertEquals(Instradatore.RICERCA, instradatore.rispondi("Cerca studi su fibrosi cistica").id)
    }

    @Test
    fun `the onboarding texts never contain forbidden phrases`() {
        val vietate = Regex(c.vietate)
        val testi = o.intro + o.domande.flatMap { listOfNotNull(it.testo, it.aiuto) + it.risposte } + o.commenti.values +
            listOf(o.conferma, o.nonCapita, o.sintomi, o.fine, o.riepilogo, o.privacy, o.perTe.medico, o.perTe.senzaMalattia)
        for (t in testi) assertFalse(t, vietate.containsMatchIn(Testo.normalizza(t)))
        assertEquals(listOf("perChi", "malattia", "regione", "distanza"), o.domande.map { it.id })
    }
}
