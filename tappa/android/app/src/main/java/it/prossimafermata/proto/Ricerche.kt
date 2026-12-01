package it.prossimafermata.proto

import kotlin.coroutines.cancellation.CancellationException

/** A registry search: (term, field, origin) → result. The real one is [Registro.cerca]; the tests pass a fake. */
typealias CercaRegistro = suspend (String, String, Regioni.Regione?) -> EsitoRegistro

/** The two searches of the public trial registry, ported from the iOS app (Chatbot.rispostaRicerca, PerTe.swift). */
object Ricerche {
    private fun EsitoRegistro.paesiInBreve() = paesi.take(4).joinToString(", ") { "${it.first} (${it.second})" }

    /**
     * «C'è una cura per…?» in the chat: the open studies on the illness, the nearest site to the region named in the
     * question, the doctor. Only the illness's name goes to the registry: the English term from the model or the
     * dictionary, otherwise the name as the person wrote it (gene names and acronyms such as CFTR work that way).
     * No studies is an answer («nessuno»), not an error; `errore` is only for a network or HTTP failure.
     */
    suspend fun rispostaChat(domanda: String, c: Contenuti, capita: MalattiaCapita?, cerca: CercaRegistro): Risposta {
        val r = c.ricerca ?: return Risposta(Instradatore.RICERCA, c.nonSo)
        val conTermine = capita?.takeIf { it.inglese.isNotBlank() }
        val scritto = if (conTermine == null) Malattia.nomeNellaDomanda(domanda, r.schema) else null
        val termine = conTermine?.inglese ?: scritto ?: return Risposta(Instradatore.RICERCA, r.nonCapito)
        val regione = Regioni.nelTesto(domanda)
        return try {
            var esito = cerca(termine, "query.cond", regione)
            if (esito.totale == 0) esito = cerca(termine, "query.term", regione)
            val malattia = conTermine?.malattia ?: termine
            val generale = conTermine ?: MalattiaCapita(malattia, termine)
            var etichetta = malattia
            val righe = mutableListOf<String>()
            if (esito.totale == 0 && generale.ingleseGenerale.isNotBlank()) {
                val piuAmpio = cerca(generale.ingleseGenerale, "query.cond", regione)
                if (piuAmpio.totale > 0) {
                    righe += r.nessuno.replace("{condizione}", malattia) + " " +
                        r.allargo.replace("{generale}", generale.italianoGenerale)
                    esito = piuAmpio
                    etichetta = generale.italianoGenerale
                }
            }
            righe += when {
                esito.totale == 0 -> r.nessuno.replace("{condizione}", etichetta)
                esito.studiItalia > 0 -> r.italia.replace("{n}", "${esito.studiItalia}").replace("{condizione}", etichetta)
                else -> r.estero.replace("{condizione}", etichetta).replace("{paesi}", esito.paesiInBreve())
            }
            val primo = esito.siti.firstOrNull()
            val km = primo?.km
            when {
                primo != null && km != null && km < 10 -> righe += r.vicinoZona.replace("{luogo}", "${primo.citta}, ${primo.paese}")
                primo != null && km != null -> righe += r.vicino.replace("{luogo}", "${primo.citta}, ${primo.paese}").replace("{km}", "$km")
                regione == null && esito.totale > 0 -> righe += r.chiediRegione
            }
            righe += r.chiusura
            Risposta(Instradatore.RICERCA, righe.joinToString("\n\n"), r.fonte, siti = esito.siti.take(3), nota = r.privacy, malattia = malattia)
        } catch (e: Exception) {
            if (e is CancellationException) throw e
            Risposta(Instradatore.RICERCA, r.errore)
        }
    }

    /** [totale] is the registry's count (0 also on failure); [errore] tells a real failure from «no studies». */
    data class PerTeEsito(val testo: String, val siti: List<SitoStudio>, val totale: Int = 0, val errore: Boolean = false)

    /**
     * The «Per te» card: the studies on the profile's illness, within the distance chosen, nearest first. [termine] is
     * the English term, or the name as written when neither the model nor the dictionary had one.
     */
    suspend fun perTe(p: Profilo, termine: String, t: PerTe, r: Ricerca, cerca: CercaRegistro): PerTeEsito {
        val inglese = termine
        val malattia = p.malattia.orEmpty()
        val regione = Regioni.perNome(p.regione)
        return try {
            var esito = cerca(inglese, "query.cond", regione)
            if (esito.totale == 0) esito = cerca(inglese, "query.term", regione)
            var scelti = esito.siti.filter { !p.soloItalia || it.inItalia }
            val limite = p.limiteKm
            if (limite != null) scelti = scelti.filter { (it.km ?: Int.MAX_VALUE) <= limite }
            val righe = mutableListOf<String>()
            when {
                esito.totale == 0 -> righe += r.nessuno.replace("{condizione}", malattia)
                esito.studiItalia > 0 -> {
                    righe += t.trovati.replace("{n}", "${esito.studiItalia}").replace("{malattia}", malattia)
                    if (limite != null) righe += t.entro.replace("{n}", "${scelti.size}")
                }
                else -> righe += t.nessunoItalia.replace("{malattia}", malattia).replace("{paesi}", esito.paesiInBreve())
            }
            val mostrati = if (scelti.isEmpty() && !p.soloItalia) esito.siti else scelti
            val primo = mostrati.firstOrNull() ?: esito.siti.firstOrNull()
            val km = primo?.km
            if (primo != null && km != null && km < 10) {
                righe += t.vicinoZona.replace("{luogo}", primo.citta)
            } else if (primo != null && km != null) {
                righe += t.vicino.replace("{luogo}", "${primo.citta}, ${primo.paese}").replace("{km}", "$km")
            }
            PerTeEsito(righe.joinToString(" "), mostrati.take(3), esito.totale)
        } catch (e: Exception) {
            if (e is CancellationException) throw e
            PerTeEsito(r.errore, emptyList(), errore = true)
        }
    }
}
