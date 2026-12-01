package it.prossimafermata.proto

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** A name suggested while the person types: the Italian name, the registries' English, the synonym that matched. */
data class Suggerimento(val nome: String, val inglese: String, val sinonimo: String? = null)

/**
 * The trial map's suggestions while typing, like the EMA trial map: shared/suggerimenti.json (Tappa's dictionary of
 * common illnesses first, then Orphanet's nomenclature of rare diseases, CC BY 4.0), built by
 * shared/strumenti/suggerimenti.mjs. Same algorithm as `suggerisci()` in shared/test/contenuti.test.js: every typed
 * word must start a word of the name or of one synonym; the first matching name of an entry wins; order: names that
 * start with what was typed, then the dictionary before Orphanet, then the shorter name; at most six.
 */
class Suggerimenti(testo: String, private val nDizionario: Int) {
    private class Voce(val nome: String, val inglese: String, val nomi: List<Pair<String, List<String>>>)

    private val voci: List<Voce> = Json.parseToJsonElement(testo).jsonObject.getValue("voci").jsonArray.map { v ->
        val a = v.jsonArray
        val nome = a[0].jsonPrimitive.content
        val tutti = listOf(nome) + a[2].jsonArray.map { it.jsonPrimitive.content }
        // Each name with its normalised form first, then its words.
        Voce(nome, a[1].jsonPrimitive.content, tutti.map { n -> Testo.normalizza(n).let { nn -> n to (listOf(nn) + nn.split(" ")) } })
    }

    val size: Int get() = voci.size

    fun suggerisci(scritto: String, quanti: Int = 6): List<Suggerimento> {
        val q = Testo.normalizza(scritto)
        if (q.length < 2) return emptyList()
        val pezzi = q.split(" ")
        data class Trovato(val s: Suggerimento, val inizio: Int, val dizionario: Int, val lunghezza: Int)
        val trovati = ArrayList<Trovato>()
        voci.forEachIndexed { i, v ->
            for ((n, forma) in v.nomi) {
                val nn = forma[0]
                val parole = forma.subList(1, forma.size)
                if (!pezzi.all { p -> parole.any { it.startsWith(p) } }) continue
                trovati += Trovato(
                    Suggerimento(v.nome, v.inglese, if (n == v.nome) null else n),
                    if (nn.startsWith(q)) 0 else 1, if (i < nDizionario) 0 else 1, nn.length,
                )
                break
            }
        }
        return trovati.sortedWith(compareBy<Trovato> { it.inizio }.thenBy { it.dizionario }.thenBy { it.lunghezza })
            .take(quanti).map { it.s }
    }
}
