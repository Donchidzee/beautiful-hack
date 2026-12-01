package it.prossimafermata.proto

/**
 * The onboarding's accessibility, as plain functions so the JVM tests can check them: what TalkBack says for each
 * bubble, the progress and the summary, and how the layout adapts to big fonts.
 */
object Accessibilita {
    /** At this font scale and above, the region grid has one column and paired buttons stack. */
    const val SCALA_GRANDE = 1.3f

    fun tappaDice(a: AccessibilitaOnboarding, testo: String) = a.tappaDice.replace("{testo}", testo)

    fun haiRisposto(a: AccessibilitaOnboarding, testo: String) = a.haiRisposto.replace("{testo}", testo)

    /** «Benvenuto» at the intro (passo -1), then «Domanda n di totale» (the end counts as the last question). */
    fun progresso(a: AccessibilitaOnboarding, passo: Int, totale: Int): String =
        if (passo < 0) a.benvenuto
        else a.progresso.replace("{n}", "${(passo + 1).coerceIn(1, totale)}").replace("{totale}", "$totale")

    /** The summary card as one node: «Riepilogo delle tue risposte: Per me, sclerosi multipla, …». */
    fun riepilogo(a: AccessibilitaOnboarding, righe: List<String>) = "${a.riepilogo}: ${righe.joinToString(", ")}"

    fun colonneRegioni(fontScale: Float) = if (fontScale >= SCALA_GRANDE) 1 else 2

    /** Animations are off when the system animator scale is 0 (developer setting or «Rimuovi animazioni»). */
    fun animazioniRidotte(scalaAnimazioni: Float) = scalaAnimazioni == 0f
}
