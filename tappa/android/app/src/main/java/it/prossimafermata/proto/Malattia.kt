package it.prossimafermata.proto

import java.text.Normalizer
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonObject

/** What the person is asking about: the illness in their words and in the registry's English (as iOS MalattiaCapita). */
data class MalattiaCapita(
    val malattia: String,
    val inglese: String,
    val ingleseGenerale: String = "",
    val italianoGenerale: String = "",
)

/** Pure logic around the illness: the model's JSON, the dictionary, the name cleaning, the check on the model's text. */
object Malattia {
    /** Only a plain English term reaches the registry: letters, digits, spaces and a few signs, at most 80 characters. */
    private val termineInglese = Regex("^[A-Za-z][A-Za-z0-9 ,'()/-]{1,79}$")

    /**
     * The answer to `ai.capisci` + `ai.capisciFormato`: a JSON object (possibly inside ``` fences or extra words) with
     * malattia, inglese, ingleseGenerale, italianoGenerale. Null when it is not valid JSON, when it names no illness,
     * or when the English term is not a plain term.
     */
    fun leggiCapisci(risposta: String?): MalattiaCapita? {
        if (risposta.isNullOrBlank()) return null
        val inizio = risposta.indexOf('{')
        val fine = risposta.lastIndexOf('}')
        if (inizio < 0 || fine <= inizio) return null
        val oggetto: JsonObject = runCatching { Json.parseToJsonElement(risposta.substring(inizio, fine + 1)).jsonObject }
            .getOrNull() ?: return null
        fun campo(nome: String): String =
            (oggetto[nome] as? JsonPrimitive)?.takeIf { it.isString }?.content?.trim().orEmpty()
        val malattia = campo("malattia")
        val inglese = campo("inglese")
        if (malattia.isEmpty() || malattia.length > 80 || !termineInglese.matches(inglese)) return null
        val generale = campo("ingleseGenerale").takeIf { termineInglese.matches(it) }.orEmpty()
        return MalattiaCapita(malattia, inglese, generale, if (generale.isEmpty()) "" else campo("italianoGenerale").take(80))
    }

    /** The longest dictionary key found as a whole word in the normalised text (iOS Contenuti.dalDizionario). */
    fun dalDizionario(testo: String, dizionario: Map<String, String>): MalattiaCapita? {
        val t = Testo.normalizza(testo)
        val chiave = dizionario.keys
            .filter { Regex("\\b${Regex.escape(Testo.normalizza(it))}\\b").containsMatchIn(t) }
            .maxByOrNull { it.length } ?: return null
        return MalattiaCapita(chiave, dizionario.getValue(chiave))
    }

    private val prefissi = Regex(
        "^(?i)(ciao|salve|allora|io|ho|ha|soffro di|soffre di|mi hanno (detto|diagnosticato)|gli hanno diagnosticato|" +
            "le hanno diagnosticato|hanno diagnosticato|il medico (mi )?ha detto|vorrei sapere (della|del|di)|" +
            "cerco (una cura per)?|una cura per|è|e|una|uno|un|la|il|lo|l'|di|della|del|mia|mio|sua|suo)\\s+",
    )

    /** «Ho una sclerosi multipla» → «sclerosi multipla»: Tappa repeats only the name (iOS OnboardingView.soloNome). */
    fun soloNome(frase: String): String {
        var t = frase.trim { it.isWhitespace() || it.category.code.startsWith("P") }
        while (true) {
            val m = prefissi.find(t) ?: break
            if (m.range.isEmpty()) break
            t = t.removeRange(m.range)
        }
        if (t.lowercase().startsWith("l'")) t = t.drop(2)
        return t.ifEmpty { frase }
    }

    private val primaDelNome = setOf(
        "la", "il", "lo", "l", "i", "gli", "le", "di", "della", "del", "dello", "delle", "dei", "degli", "un", "una", "uno",
        "mia", "mio", "sua", "suo", "malattia", "chiamata",
    )
    private val dopoIlNome = setOf(
        "vivo", "abito", "sono", "in", "a", "e", "che", "per", "nella", "nel", "vicino", "dove", "qui", "ho", "mi", "mio",
        "mia", "c",
    )

    /**
     * Without the model and outside the dictionary, the chat searches the registry with the name as the person wrote
     * it: the words right after the `ricerca` phrase («C'è una cura per CFTR? Vivo in Puglia» → «CFTR»), with the
     * person's own capitals, at most four words. Null when nothing is left.
     */
    fun nomeNellaDomanda(domanda: String, schema: String): String? {
        // The question normalised one character at a time, so a match's position is the same in the original text.
        val allineata = buildString {
            for (ch in domanda) {
                val base = Normalizer.normalize(ch.toString(), Normalizer.Form.NFD).replace(segni, "").lowercase()
                val c = if (base.length == 1) base[0] else ' '
                append(if (c in 'a'..'z' || c in '0'..'9' || c == '%' || c == '€') c else ' ')
            }
        }
        val trovato = Regex(schema).find(allineata) ?: return null
        val parole = parola.findAll(domanda.substring(trovato.range.last + 1)).map { it.value }.toList()
        return parole
            .dropWhile { Testo.normalizza(it) in primaDelNome }
            .takeWhile { Testo.normalizza(it) !in dopoIlNome }
            .take(4)
            .joinToString(" ")
            .ifBlank { null }
    }

    private val segni = Regex("\\p{Mn}+")
    private val parola = Regex("[\\p{L}\\p{N}]+")

    /**
     * The model's text is shown only if it is short, has no forbidden phrase and every number in it is already in the
     * note: no invented figures (iOS Chatbot.ammessa).
     */
    fun ammessa(testo: String, nota: String, vietate: String): Boolean {
        val t = Testo.normalizza(testo)
        if (t.isEmpty() || testo.length > 500 || Regex(vietate).containsMatchIn(t)) return false
        val n = Testo.normalizza(nota)
        return Regex("[0-9]+").findAll(t).all { n.contains(it.value) }
    }
}
