package it.prossimafermata.proto

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StyleSpan
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import java.time.LocalDate
import java.time.format.DateTimeFormatter

/**
 * What the home-screen widget shows: the last «Dove si studia» the app computed, on this phone only. The widget never
 * searches by itself and sends nothing: it shows what the person saw in the app, with the date.
 */
data class StatoWidget(val malattia: String, val livello: Int, val titolo: String, val frase: String, val aggiornato: String)

object WidgetDove {
    private const val PREFS = "widget"
    private val formato = DateTimeFormatter.ofPattern("dd/MM/yyyy")

    /** The state from the home's result: the title of the level, the filled sentence, today's date. */
    fun stato(esito: DoveSiStudia.Esito, malattia: String, oggi: LocalDate): StatoWidget =
        StatoWidget(malattia, esito.livello.coerceIn(0, 4), esito.titolo, esito.frase, oggi.format(formato))

    /** «In Europa, 2 di 4» for TalkBack; the title alone when no step is reached. */
    fun descrizione(s: StatoWidget, d: DatiDoveSiStudia): String {
        val i = s.livello - 1
        val passo = if (i >= 0) ". ${d.passi[i]}, ${i + 1} di ${d.passi.size}" else ""
        return "${s.malattia}: ${s.titolo}$passo."
    }

    /** «Aggiornato il 01/12/2026». */
    fun aggiornato(s: StatoWidget, w: DatiWidget): String = w.aggiornato.replace("{data}", s.aggiornato)

    fun salva(ctx: Context, s: StatoWidget) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString("malattia", s.malattia).putInt("livello", s.livello).putString("titolo", s.titolo)
            .putString("frase", s.frase).putString("aggiornato", s.aggiornato).apply()
        aggiorna(ctx)
    }

    fun leggi(ctx: Context): StatoWidget? {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val malattia = p.getString("malattia", null) ?: return null
        return StatoWidget(malattia, p.getInt("livello", 0), p.getString("titolo", "").orEmpty(),
            p.getString("frase", "").orEmpty(), p.getString("aggiornato", "").orEmpty())
    }

    /** Redraws every Tappa widget on the home screen. */
    fun aggiorna(ctx: Context) {
        val m = AppWidgetManager.getInstance(ctx)
        val ids = m.getAppWidgetIds(ComponentName(ctx, TappaWidget::class.java))
        if (ids.isNotEmpty()) TappaWidget().onUpdate(ctx, m, ids)
    }

    /** «Aggiungi il widget»: the system's own dialog; false when the launcher can't do it (then the steps help). */
    fun chiediAggiunta(ctx: Context): Boolean {
        val m = AppWidgetManager.getInstance(ctx)
        if (!m.isRequestPinAppWidgetSupported) return false
        return m.requestPinAppWidget(ComponentName(ctx, TappaWidget::class.java), null, null)
    }

    fun puoAggiungere(ctx: Context): Boolean = AppWidgetManager.getInstance(ctx).isRequestPinAppWidgetSupported
}

/**
 * «Tappa: dove si studia» on the home screen, in the app's look: the light teal card, the mascot on the four-step
 * track (Nel mondo, In Europa, In Italia, Vicino a te), the title and the sentence. Small (2×2) and wide (4×2).
 * Tapping it opens the app on «La tua cura».
 */
class TappaWidget : AppWidgetProvider() {
    override fun onUpdate(ctx: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, viste(ctx, manager.getAppWidgetOptions(id)))
    }

    override fun onAppWidgetOptionsChanged(ctx: Context, manager: AppWidgetManager, id: Int, nuove: Bundle) {
        manager.updateAppWidget(id, viste(ctx, nuove))
    }

    private fun viste(ctx: Context, opzioni: Bundle?): RemoteViews {
        val c = runCatching { ctx.assets.open("contenuti.json").bufferedReader().use { Contenuti.da(it.readText()) } }.getOrNull()
        val stato = WidgetDove.leggi(ctx)
        val piccola = { costruisci(ctx, R.layout.widget_tappa_piccolo, c, stato, piccolo = true) }
        val larga = { costruisci(ctx, R.layout.widget_tappa, c, stato, piccolo = false) }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            RemoteViews(mapOf(SizeF(110f, 110f) to piccola(), SizeF(250f, 110f) to larga()))
        } else {
            val larghezza = opzioni?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
            if (larghezza in 1 until 250) piccola() else larga()
        }
    }

    private fun costruisci(ctx: Context, layout: Int, c: Contenuti?, s: StatoWidget?, piccolo: Boolean): RemoteViews {
        val v = RemoteViews(ctx.packageName, layout)
        val apri = Intent(ctx, MainActivity::class.java).putExtra("schermata", "cura")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        v.setOnClickPendingIntent(R.id.widget_radice,
            PendingIntent.getActivity(ctx, 0, apri, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
        val d = c?.doveSiStudia
        val w = c?.widget
        if (s == null || d == null || w == null || s.livello <= 0) {
            v.setViewVisibility(R.id.widget_contenuto, View.GONE)
            v.setViewVisibility(R.id.widget_vuoto, View.VISIBLE)
            val testo = if (s != null && s.livello == 0 && s.frase.isNotBlank()) "${s.malattia}: ${s.frase}" else (w?.vuoto ?: "")
            v.setTextViewText(R.id.widget_vuoto_testo, testo)
            v.setContentDescription(R.id.widget_radice, testo)
            return v
        }
        v.setViewVisibility(R.id.widget_contenuto, View.VISIBLE)
        v.setViewVisibility(R.id.widget_vuoto, View.GONE)
        v.setTextViewText(R.id.widget_malattia, s.malattia)
        v.setTextViewText(R.id.widget_titolo, s.titolo)
        v.setTextViewText(R.id.widget_aggiornato, WidgetDove.aggiornato(s, w))
        if (!piccolo) v.setTextViewText(R.id.widget_frase, s.frase)
        val attuale = s.livello - 1
        val teal = 0xFF0E7C66.toInt()
        val spento = 0xFFC3CCD3.toInt()
        for (i in 0 until 4) {
            v.setViewVisibility(MASCOTTE[i], if (i == attuale) View.VISIBLE else View.INVISIBLE)
            v.setImageViewResource(PUNTI[i], if (i <= attuale) R.drawable.widget_punto_pieno else R.drawable.widget_punto_vuoto)
            // The track: the half to the left of a station is teal when that station is reached.
            v.setInt(SINISTRA[i], "setBackgroundColor", if (i <= attuale) teal else spento)
            v.setInt(DESTRA[i], "setBackgroundColor", if (i < attuale) teal else spento)
            v.setViewVisibility(SINISTRA[i], if (i == 0) View.INVISIBLE else View.VISIBLE)
            v.setViewVisibility(DESTRA[i], if (i == 3) View.INVISIBLE else View.VISIBLE)
            if (!piccolo) {
                val etichetta = SpannableString(d.passi[i])
                if (i == attuale) etichetta.setSpan(StyleSpan(Typeface.BOLD), 0, etichetta.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                v.setTextViewText(ETICHETTE[i], etichetta)
                v.setTextColor(ETICHETTE[i], if (i == attuale) 0xFF0B6A57.toInt() else 0xFF4B5563.toInt())
            }
        }
        v.setContentDescription(R.id.widget_radice, WidgetDove.descrizione(s, d))
        return v
    }

    private companion object {
        val MASCOTTE = intArrayOf(R.id.widget_tappa_0, R.id.widget_tappa_1, R.id.widget_tappa_2, R.id.widget_tappa_3)
        val PUNTI = intArrayOf(R.id.widget_punto_0, R.id.widget_punto_1, R.id.widget_punto_2, R.id.widget_punto_3)
        val SINISTRA = intArrayOf(R.id.widget_sx_0, R.id.widget_sx_1, R.id.widget_sx_2, R.id.widget_sx_3)
        val DESTRA = intArrayOf(R.id.widget_dx_0, R.id.widget_dx_1, R.id.widget_dx_2, R.id.widget_dx_3)
        val ETICHETTE = intArrayOf(R.id.widget_etichetta_0, R.id.widget_etichetta_1, R.id.widget_etichetta_2, R.id.widget_etichetta_3)
    }
}
