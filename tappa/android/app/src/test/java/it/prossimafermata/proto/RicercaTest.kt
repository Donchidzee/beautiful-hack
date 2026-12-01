package it.prossimafermata.proto

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The on-device model's checks, the dictionary, the name cleaning and the registry search, without a phone. */
class RicercaTest {
    private val c = Condivisi.contenuti
    private val fixture = javaClass.classLoader!!.getResource("registro.json")!!.readText()
    private val campania = Regioni.perNome("Campania")

    // ---- soloNome (iOS OnboardingView.soloNome) ----

    @Test
    fun `only the illness's name is repeated`() {
        assertEquals("sclerosi multipla", Malattia.soloNome("Soffro di sclerosi multipla"))
        assertEquals("sclerosi multipla", Malattia.soloNome("Ho una sclerosi multipla."))
        assertEquals("fibrosi cistica", Malattia.soloNome("Mi hanno diagnosticato la fibrosi cistica"))
        assertEquals("emicrania", Malattia.soloNome("l'emicrania"))
        assertEquals("emicrania", Malattia.soloNome("Il medico mi ha detto emicrania!"))
        assertEquals("psoriasi", Malattia.soloNome("psoriasi"))
        assertEquals("ho", Malattia.soloNome("ho"))
    }

    // ---- the dictionary ----

    @Test
    fun `the longest dictionary name found as a whole word`() {
        assertEquals(MalattiaCapita("sclerosi multipla", "multiple sclerosis"), Malattia.dalDizionario("Soffro di sclerosi multipla", c.dizionario))
        assertEquals("fibrosi cistica", Malattia.dalDizionario("C'è una cura per la fibrosi cistica? Vivo in Puglia", c.dizionario)?.malattia)
        assertEquals("diabete di tipo 2", Malattia.dalDizionario("ho il diabete di tipo 2", c.dizionario)?.malattia)
        assertEquals("amyotrophic lateral sclerosis", Malattia.dalDizionario("Mio padre ha la SLA", c.dizionario)?.inglese)
        assertNull("a word inside another word is not a match", Malattia.dalDizionario("isla bonita", c.dizionario))
        assertNull(Malattia.dalDizionario("Qual è la capitale della Francia?", c.dizionario))
        assertTrue(c.dizionario.size >= 50)
    }

    // ---- the model's JSON (capisci) ----

    @Test
    fun `the model's JSON is read and checked`() {
        val valido = """{"malattia": "sclerosi multipla", "inglese": "multiple sclerosis", "ingleseGenerale": "demyelinating diseases", "italianoGenerale": "malattie demielinizzanti"}"""
        assertEquals(
            MalattiaCapita("sclerosi multipla", "multiple sclerosis", "demyelinating diseases", "malattie demielinizzanti"),
            Malattia.leggiCapisci(valido),
        )
        assertEquals("cystic fibrosis", Malattia.leggiCapisci("```json\n{\"malattia\":\"fibrosi cistica\",\"inglese\":\"cystic fibrosis\"}\n```")?.inglese)
    }

    @Test
    fun `broken or empty JSON is a failure`() {
        assertNull(Malattia.leggiCapisci(null))
        assertNull(Malattia.leggiCapisci(""))
        assertNull(Malattia.leggiCapisci("Non so di quale malattia parli."))
        assertNull(Malattia.leggiCapisci("""{"malattia": "emicrania", "inglese": """))
        assertNull(Malattia.leggiCapisci("""{"malattia": "", "inglese": "", "ingleseGenerale": "", "italianoGenerale": ""}"""))
        assertNull(Malattia.leggiCapisci("""{"malattia": "emicrania", "inglese": 42}"""))
        assertNull("only a plain English term may reach the registry", Malattia.leggiCapisci("""{"malattia": "x", "inglese": "migraine; DROP"}"""))
    }

    // ---- ammessa (iOS Chatbot.ammessa) ----

    @Test
    fun `the model's text is shown only if it passes the checks`() {
        val nota = c.conoscenza.first { it.id == "attesa" }.risposta
        assertTrue(Malattia.ammessa("Di solito passa poco più di un anno, circa 393 giorni. Chiedi al tuo medico.", nota, c.vietate))
        assertFalse("a number that is not in the note", Malattia.ammessa("Ci vogliono 200 giorni.", nota, c.vietate))
        assertFalse("a forbidden phrase", Malattia.ammessa("Ti consiglio di aspettare.", nota, c.vietate))
        assertFalse("too long", Malattia.ammessa("a".repeat(501), nota, c.vietate))
        assertFalse("empty", Malattia.ammessa("  ", nota, c.vietate))
    }

    // ---- the registry ----

    @Test
    fun `the registry's JSON gives one site per study, Italy first, nearest first`() {
        val e = Registro.analizza(fixture, campania)
        assertEquals(3, e.totale)
        assertEquals(2, e.studiItalia)
        assertEquals(listOf("NCT00000001", "NCT00000002", "NCT00000003"), e.siti.map { it.nct })
        val primo = e.siti.first()
        assertEquals("Napoli", primo.citta)
        assertEquals("Italia", primo.paese)
        assertEquals(0, primo.km)
        assertEquals("Roma", e.siti[1].citta)
        assertNull("no coordinates, no distance", e.siti[2].km)
        assertEquals("Italia" to 2, e.paesi.first())
        assertTrue("a closed site is skipped", e.siti.none { it.citta == "Bari" })
        assertNull(Registro.analizza(fixture, null).siti.first().km)
    }

    @Test
    fun `distance in km`() {
        assertEquals(0, Registro.distanza(41.9, 12.5, 41.9, 12.5))
        val napoliRoma = Registro.distanza(40.8518, 14.2681, 41.9028, 12.4964)
        assertTrue("$napoliRoma", napoliRoma in 185..195)
    }

    @Test
    fun `regions are found in a question by name or city`() {
        assertEquals("Puglia", Regioni.nelTesto("C'è una cura per la fibrosi cistica? Vivo in Puglia")?.nome)
        assertEquals("Campania", Regioni.nelTesto("abito a Napoli")?.nome)
        assertNull(Regioni.nelTesto("Ci sono studi sulla fibrosi cistica?"))
    }

    // ---- the two searches, with the fixture instead of the network ----

    private val finto: CercaRegistro = { _, _, origine -> Registro.analizza(fixture, origine) }

    @Test
    fun `the chat's search answer`() = runBlocking {
        val r = c.ricerca!!
        val capita = Malattia.dalDizionario("C'è una cura per la sclerosi multipla? Vivo in Campania", c.dizionario)
        val risposta = Ricerche.rispostaChat("C'è una cura per la sclerosi multipla? Vivo in Campania", c, capita, finto)
        assertTrue(risposta.testo, risposta.testo.contains(r.italia.replace("{n}", "2").replace("{condizione}", "sclerosi multipla")))
        assertTrue(risposta.testo, risposta.testo.contains(r.vicinoZona.replace("{luogo}", "Napoli, Italia")))
        assertTrue(risposta.testo.endsWith(r.chiusura))
        assertEquals(3, risposta.siti.size)
        assertEquals(r.privacy, risposta.nota)
        assertEquals(r.nonCapito, Ricerche.rispostaChat("Come sta la mia vicina?", c, null, finto).testo)
        val senzaRete: CercaRegistro = { _, _, _ -> throw java.io.IOException("offline") }
        assertEquals(r.errore, Ricerche.rispostaChat("x", c, capita, senzaRete).testo)
    }

    @Test
    fun `the Per te card applies the distance`() = runBlocking {
        val t = c.onboarding!!.perTe
        val p = Profilo(malattia = "sclerosi multipla", malattiaInglese = "multiple sclerosis", regione = "Campania", distanza = 0)
        val esito = Ricerche.perTe(p, "multiple sclerosis", t, c.ricerca!!, finto)
        assertEquals(listOf("Napoli"), esito.siti.map { it.citta })
        assertTrue(esito.testo, esito.testo.contains(t.entro.replace("{n}", "1")))
        assertTrue(esito.testo, esito.testo.contains(t.vicinoZona.replace("{luogo}", "Napoli")))
        val ovunque = Ricerche.perTe(p.copy(distanza = 3), "multiple sclerosis", t, c.ricerca!!, finto)
        assertEquals(3, ovunque.siti.size)
        assertNotNull(ovunque.testo)
    }

    // ---- the name as written, and «no studies» versus «error» ----

    private val vuoto: CercaRegistro = { _, _, _ -> EsitoRegistro(0, 0, emptyList(), emptyList()) }
    private val rotto: CercaRegistro = { _, _, _ -> throw java.io.IOException("HTTP 503") }

    @Test
    fun `the illness's name is read from the question`() {
        val schema = c.ricerca!!.schema
        assertEquals("CFTR", Malattia.nomeNellaDomanda("C'è una cura per CFTR? Vivo in Puglia", schema))
        assertEquals("fibrosi cistica", Malattia.nomeNellaDomanda("Ci sono studi sulla fibrosi cistica?", schema))
        assertEquals("Fabry", Malattia.nomeNellaDomanda("Esiste una terapia per la malattia di Fabry e dove?", schema))
        assertNull(Malattia.nomeNellaDomanda("Che cos'è uno studio clinico?", schema))
    }

    @Test
    fun `without a term the chat searches the name as written, and no studies is not an error`() = runBlocking {
        val r = c.ricerca!!
        val cercati = mutableListOf<Pair<String, String>>()
        val registra: CercaRegistro = { termine, campo, _ -> cercati += termine to campo; EsitoRegistro(0, 0, emptyList(), emptyList()) }
        val risposta = Ricerche.rispostaChat("C'è una cura per CFTR? Vivo in Puglia", c, null, registra)
        assertEquals(listOf("CFTR" to "query.cond", "CFTR" to "query.term"), cercati)
        assertTrue(risposta.testo, risposta.testo.startsWith(r.nessuno.replace("{condizione}", "CFTR")))
        assertEquals(r.errore, Ricerche.rispostaChat("C'è una cura per CFTR?", c, null, rotto).testo)
        val conStudi = Ricerche.rispostaChat("C'è una cura per CFTR? Vivo in Puglia", c, null, finto)
        assertTrue(conStudi.testo.contains(r.italia.replace("{n}", "2").replace("{condizione}", "CFTR")))
    }

    @Test
    fun `the Per te card tells no studies from an error`() = runBlocking {
        val t = c.onboarding!!.perTe
        val r = c.ricerca!!
        val p = Profilo(malattia = "CFTR", regione = "Puglia", distanza = 2)
        val nessuno = Ricerche.perTe(p, "CFTR", t, r, vuoto)
        assertEquals(r.nessuno.replace("{condizione}", "CFTR"), nessuno.testo)
        assertEquals(0, nessuno.totale)
        assertFalse(nessuno.errore)
        val errore = Ricerche.perTe(p, "CFTR", t, r, rotto)
        assertEquals(r.errore, errore.testo)
        assertTrue(errore.errore)
        assertEquals(3, Ricerche.perTe(p, "CFTR", t, r, finto).totale)
    }
}
