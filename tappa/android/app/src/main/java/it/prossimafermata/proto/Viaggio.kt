package it.prossimafermata.proto

import java.time.LocalDate
import java.time.temporal.ChronoUnit
import kotlin.math.roundToInt

/** Where the example therapy is: its step, its official stop, the months since the European approval. */
class Viaggio(private val contenuti: Contenuti) {
    val ultimoPasso: Int get() = contenuti.passi.lastIndex

    /** The step that holds the European approval («ue»): from there on, counting the months makes sense. */
    private val passoOkEuropeo = contenuti.passi.indexOfFirst { "ue" in it.tappe }.coerceAtLeast(0)

    fun europaHaAutorizzato(passo: Int): Boolean = passo >= passoOkEuropeo

    fun giorniDallOkEuropeo(oggi: LocalDate): Long =
        ChronoUnit.DAYS.between(LocalDate.parse(contenuti.esempio.okEuropeo), oggi).coerceAtLeast(0)

    fun mesi(oggi: LocalDate): String = testoMesi(giorniDallOkEuropeo(oggi))

    /** The `tempo` sentence, or null before the European approval. */
    fun tempo(passo: Int, oggi: LocalDate): String? =
        if (europaHaAutorizzato(passo)) contenuti.tempo.replace("{mesi}", mesi(oggi)) else null

    /** The official stop the therapy is at: the last of its step (in «Italia», the review in Italy). */
    fun fermataAttuale(passo: Int): Int = contenuti.tappe.indexOfFirst { it.id == contenuti.passi[passo].tappe.last() }

    fun prossimo(passo: Int): Int = (passo + 1).coerceAtMost(ultimoPasso)

    companion object {
        /** «7 mesi», «1 mese», «meno di un mese»: days / 30.44, rounded. */
        fun testoMesi(giorni: Long): String = when (val mesi = (giorni / 30.44).roundToInt()) {
            0 -> "meno di un mese"
            1 -> "1 mese"
            else -> "$mesi mesi"
        }
    }
}
