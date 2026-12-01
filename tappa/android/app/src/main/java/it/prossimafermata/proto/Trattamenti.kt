package it.prossimafermata.proto

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.intOrNull

/**
 * «Cure autorizzate» (iOS Trattamenti.swift): whether medicines authorised in Europe (EMA) have the illness among their
 * indications, how many are on the Italian market and how many the national health service pays for (AIFA, class A
 * or H). prototipo/shared/trattamenti.json rows: [indication text without the medicine's name, ATC, Italy 0/1,
 * class A or H 0/1]. Counts only: no medicine is ever named (rules 2, 5, 9).
 */
class Trattamenti(private val righe: List<Riga>) {
    data class Riga(val indicazioni: String, val italia: Boolean, val ssn: Boolean)
    data class Conteggio(val europa: Int, val italia: Int, val ssn: Int)

    /** The rows whose indications contain the English term as whole words. */
    fun conta(termine: String): Conteggio {
        val k = chiave(termine)
        if (k.length <= 4) return Conteggio(0, 0, 0)
        val trovati = righe.filter { it.indicazioni.contains(k) }
        return Conteggio(trovati.size, trovati.count { it.italia }, trovati.count { it.ssn })
    }

    /** The section's lines: `senzaTermine`, `nessuno`, or `trovati` + `italia` + `medico`. */
    fun testo(termine: String?, malattia: String, t: DatiTrattamenti): List<String> {
        if (termine.isNullOrBlank()) return listOf(t.senzaTermine)
        val n = conta(termine)
        if (n.europa == 0) return listOf(t.nessuno.replace("{malattia}", malattia))
        return listOf(
            t.trovati.replace("{n}", "${n.europa}").replace("{malattia}", malattia),
            t.italia.replace("{it}", "${n.italia}").replace("{ssn}", "${n.ssn}"),
            t.medico,
        )
    }

    companion object {
        private val nonAlfanumerici = Regex("[^a-z0-9]+")

        /** « multiple sclerosis »: lowercase, everything else a space, padded so it only matches whole words. */
        fun chiave(termine: String): String = " " + termine.lowercase().replace(nonAlfanumerici, " ").trim() + " "

        fun da(testo: String): Trattamenti {
            val radice = Json.parseToJsonElement(testo) as? JsonObject ?: return Trattamenti(emptyList())
            val righe = (radice["medicinali"] as? JsonArray).orEmpty().mapNotNull { r ->
                val campi = r as? JsonArray ?: return@mapNotNull null
                if (campi.size != 4) return@mapNotNull null
                val testoRiga = (campi[0] as? JsonPrimitive)?.takeIf { it.isString }?.content ?: return@mapNotNull null
                val it = (campi[2] as? JsonPrimitive)?.intOrNull ?: return@mapNotNull null
                val ssn = (campi[3] as? JsonPrimitive)?.intOrNull ?: return@mapNotNull null
                Riga(testoRiga, it == 1, ssn == 1)
            }
            return Trattamenti(righe)
        }
    }
}

/** What the card shows in «Cure autorizzate». */
data class SezioneCure(val titolo: String, val righe: List<String>, val limite: String, val fonti: List<Fonte>)
