package it.prossimafermata.proto

import android.util.Log
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.GenerativeModel
import com.google.mlkit.genai.prompt.SystemInstruction
import com.google.mlkit.genai.prompt.TextPart
import com.google.mlkit.genai.prompt.generateContentRequest
import kotlinx.coroutines.delay

/**
 * The on-device model: Gemini Nano through ML Kit GenAI (AICore). It only finds an illness's name and rephrases a
 * note from the knowledge base; the guards run before it and [Malattia.ammessa] checks what it writes. Used only when
 * its status is AVAILABLE; otherwise the dictionary and the notes themselves are used. Nothing is sent by the model.
 */
object ModelloSulTelefono {
    enum class Stato { DISPONIBILE, SCARICABILE, IN_DOWNLOAD, NON_DISPONIBILE }

    private const val TAG = "ProssimaFermata"

    private val modello: GenerativeModel? by lazy { runCatching { Generation.getClient() }.getOrNull() }

    @Volatile
    var stato: Stato = Stato.NON_DISPONIBILE
        private set

    val disponibile: Boolean get() = stato == Stato.DISPONIBILE

    /** Asks AICore once, at launch. Any error (no AICore, unsupported device) means NON_DISPONIBILE. */
    suspend fun controlla(): Stato {
        stato = try {
            when (modello?.checkStatus()) {
                FeatureStatus.AVAILABLE -> Stato.DISPONIBILE
                FeatureStatus.DOWNLOADABLE -> Stato.SCARICABILE
                FeatureStatus.DOWNLOADING -> Stato.IN_DOWNLOAD
                else -> Stato.NON_DISPONIBILE
            }
        } catch (e: Throwable) {
            Log.i(TAG, "Gemini Nano: ${e.javaClass.simpleName}: ${e.message}")
            Stato.NON_DISPONIBILE
        }
        Log.i(TAG, "Gemini Nano: $stato")
        return stato
    }

    private suspend fun genera(istruzioni: String, testo: String): String? {
        val m = modello?.takeIf { disponibile } ?: return null
        return try {
            val conSistema = runCatching { m.isSystemPromptAvailable() }.getOrDefault(false)
            val richiesta = if (conSistema) {
                generateContentRequest(SystemInstruction(istruzioni), TextPart(testo)) {
                    temperature = 0.2f
                    maxOutputTokens = 256
                }
            } else {
                generateContentRequest(TextPart("$istruzioni\n\n$testo")) {
                    temperature = 0.2f
                    maxOutputTokens = 256
                }
            }
            m.generateContent(richiesta).candidates.firstOrNull()?.text?.trim()
        } catch (e: Throwable) {
            Log.i(TAG, "Gemini Nano non ha risposto: ${e.javaClass.simpleName}")
            null
        }
    }

    /** `ai.capisci` + `ai.capisciFormato`: only the illness's name, as validated JSON; null if anything fails. */
    suspend fun capisci(domanda: String, ai: DatiAi): MalattiaCapita? =
        Malattia.leggiCapisci(genera("${ai.capisci}\n\n${ai.capisciFormato}", domanda))

    /** `farmacie.capisci` + `capisciFormato`: a pharmacy question or not, the town written, on foot. Never advice. */
    suspend fun capisciFarmacia(domanda: String, t: DatiFarmacie): FarmaciaCapita? =
        Farmacie.leggiCapisci(genera("${t.capisci}\n\n${t.capisciFormato}", domanda))

    /** `ai.riformula` on one note; the caller shows it only if [Malattia.ammessa]. */
    suspend fun riformula(domanda: String, nota: String, ai: DatiAi): String? =
        genera(ai.riformula, "NOTA: $nota\n\nDOMANDA: $domanda")

    /**
     * The illness in [perIlModello] (the model) or in [perIlDizionario] (the dictionary): the model once, once more
     * after 1.5 s if it failed (it may still be loading), then the longest dictionary name in the text.
     */
    suspend fun capisciConRiserva(perIlModello: String, perIlDizionario: String, c: Contenuti): MalattiaCapita? {
        val ai = c.ai
        var capita = if (ai != null && disponibile) capisci(perIlModello, ai) else null
        if (capita == null && ai != null && disponibile) {
            delay(1500)
            capita = capisci(perIlModello, ai)
        }
        return capita ?: Malattia.dalDizionario(perIlDizionario, c.dizionario)
    }
}
