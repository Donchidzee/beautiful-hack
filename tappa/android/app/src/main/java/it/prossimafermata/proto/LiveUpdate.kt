package it.prossimafermata.proto

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.util.Log
import androidx.annotation.RequiresApi
import java.time.LocalDate

/**
 * «Avvisami quando cambia»: the Android 16 Live Update. An ongoing notification in the framework's
 * [Notification.ProgressStyle] with one segment and one point per step and the mascot as the tracker icon, which asks
 * to be promoted (status-bar chip, lock screen). Before Android 16 it is a plain progress notification.
 */
object LiveUpdate {
    private const val TAG = "ProssimaFermata"
    private const val CANALE = "strada"
    private const val ID = 1
    private const val SEGMENTO = 100

    /**
     * `Notification.EXTRA_REQUEST_PROMOTED_ONGOING`. The constant and `Notification.Builder.setRequestPromotedOngoing`
     * are public only from API 36.1: the android-36 stubs this app compiles against have neither, so the extra is set
     * by name, as `NotificationCompat` does.
     */
    private const val EXTRA_PROMOZIONE = "android.requestPromotedOngoing"

    private const val TEAL = 0xFF0E7C66.toInt()
    private const val PUNTO = 0xFF07503F.toInt()

    fun preparaCanale(ctx: Context) {
        val canale = NotificationChannel(CANALE, ctx.getString(R.string.canale_nome), NotificationManager.IMPORTANCE_DEFAULT)
        canale.description = ctx.getString(R.string.canale_descrizione)
        canale.setShowBadge(false)
        ctx.getSystemService(NotificationManager::class.java).createNotificationChannel(canale)
    }

    fun attivo(ctx: Context): Boolean =
        ctx.getSystemService(NotificationManager::class.java).activeNotifications.any { it.id == ID }

    fun togli(ctx: Context) = ctx.getSystemService(NotificationManager::class.java).cancel(ID)

    /** Posts or updates the Live Update. [avvisa]: a change of step alerts again (the channel's sound), a re-post doesn't. */
    fun mostra(ctx: Context, contenuti: Contenuti, viaggio: Viaggio, passo: Int, avvisa: Boolean) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val p = contenuti.passi[passo]
        val testo = if (viaggio.europaHaAutorizzato(passo)) {
            ctx.getString(R.string.notifica_testo, contenuti.esempio.principioAttivo, viaggio.mesi(LocalDate.now()))
        } else {
            ctx.getString(R.string.notifica_testo_breve, contenuti.esempio.principioAttivo)
        }
        val apri = PendingIntent.getActivity(
            ctx, 0,
            Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = Notification.Builder(ctx, CANALE)
            .setSmallIcon(R.drawable.ic_notifica)
            .setColor(TEAL)
            .setContentTitle(p.titolo)
            .setContentText(testo)
            .setSubText(ctx.getString(R.string.notifica_medico))
            .setContentIntent(apri)
            .setOngoing(true)
            .setShowWhen(false)
            .setOnlyAlertOnce(!avvisa)
            .addExtras(Bundle().apply { putBoolean(EXTRA_PROMOZIONE, true) })
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
            builder.setStyle(stile(ctx, contenuti.passi.size, passo)).setShortCriticalText(p.breve)
            // Android 16.0 still has the original promotion spec: only colorized notifications are promotable
            // (Notification.hasPromotableCharacteristics). From 36.1 a colorized one is NOT, so only on 36.0.
            // Not a foreground service, so the colour is never actually painted.
            if (Build.VERSION.SDK_INT_FULL < Build.VERSION_CODES_FULL.BAKLAVA + 1) builder.setColorized(true)
        } else {
            builder.setProgress(contenuti.passi.size * SEGMENTO, posizione(passo), false)
        }
        val notifica = builder.build()
        nm.notify(ID, notifica)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
            Log.i(TAG, "Live Update «${p.titolo}»: promotable=${notifica.hasPromotableCharacteristics()}, " +
                "canPostPromotedNotifications=${nm.canPostPromotedNotifications()}")
        }
    }

    /**
     * One equal segment per step, a point where one step ends and the next begins, and the mascot in the middle of
     * the current step's segment (as on the main screen, where the stations sit in the middle of each column).
     */
    @RequiresApi(Build.VERSION_CODES.BAKLAVA)
    private fun stile(ctx: Context, passi: Int, passo: Int): Notification.ProgressStyle =
        Notification.ProgressStyle()
            .setStyledByProgress(true)
            .setProgressSegments(List(passi) { Notification.ProgressStyle.Segment(SEGMENTO).setColor(TEAL) })
            .setProgressPoints(List(passi - 1) { Notification.ProgressStyle.Point((it + 1) * SEGMENTO).setColor(PUNTO) })
            .setProgress(posizione(passo))
            .setProgressTrackerIcon(Icon.createWithResource(ctx, R.drawable.tappa))

    private fun posizione(passo: Int) = passo * SEGMENTO + SEGMENTO / 2
}
