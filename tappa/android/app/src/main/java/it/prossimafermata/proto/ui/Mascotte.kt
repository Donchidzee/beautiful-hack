package it.prossimafermata.proto.ui

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import kotlin.math.min

/** The step's mood (`umore` in the JSON). */
enum class Umore {
    PENSIERO, ATTESA, VIAGGIO, FESTA;

    companion object {
        fun da(nome: String): Umore = entries.firstOrNull { it.name.equals(nome, ignoreCase = true) } ?: ATTESA
    }
}

/**
 * Tappa, an original character: a small round metro car seen from the front (prototipo/README.md, «The mascot»).
 * Drawn in a 100 × 100 box; res/drawable/tappa.xml is the same drawing for the notification and the launcher icon.
 */
@Composable
fun Mascotte(umore: Umore, modifier: Modifier = Modifier, descrizione: String? = null) {
    val semantica = if (descrizione != null) Modifier.semantics { contentDescription = descrizione } else Modifier
    Canvas(modifier.then(semantica)) {
        val s = min(size.width, size.height) / 100f
        translate((size.width - 100f * s) / 2f, (size.height - 100f * s) / 2f) {
            scale(s, pivot = Offset.Zero) { disegnaTappa(umore) }
        }
    }
}

private val Scuro = Color(0xFF1F2937)

private fun DrawScope.disegnaTappa(umore: Umore) {
    if (umore == Umore.VIAGGIO) {
        for (y in floatArrayOf(40f, 52f, 64f)) {
            drawLine(Colori.TealChiaro, Offset(0f, y), Offset(8f, y), strokeWidth = 3f, cap = StrokeCap.Round)
        }
    }
    // Wheels, then the pantograph on the roof.
    drawCircle(Colori.Ardesia, radius = 7f, center = Offset(32f, 86f))
    drawCircle(Colori.Ardesia, radius = 7f, center = Offset(68f, 86f))
    drawRoundRect(Colori.Ardesia, topLeft = Offset(36f, 4f), size = Size(28f, 4f), cornerRadius = CornerRadius(2f))
    val braccio = Path().apply { moveTo(50f, 20f); lineTo(42f, 13f); lineTo(50f, 6f); lineTo(58f, 13f); close() }
    drawPath(braccio, Colori.Ardesia, style = Stroke(width = 2.6f, join = StrokeJoin.Round))
    drawRect(Colori.Ardesia, topLeft = Offset(43f, 18f), size = Size(14f, 5f))
    // The body, with a lighter top.
    val corpo = Path().apply { addRoundRect(RoundRect(14f, 22f, 86f, 86f, CornerRadius(18f))) }
    drawPath(corpo, Colori.Teal)
    clipPath(corpo) { drawRect(Colori.TealChiaro, topLeft = Offset(14f, 22f), size = Size(72f, 25f)) }
    // The windows are the eyes.
    drawRoundRect(Color.White, topLeft = Offset(21f, 32f), size = Size(25f, 25f), cornerRadius = CornerRadius(7f))
    drawRoundRect(Color.White, topLeft = Offset(54f, 32f), size = Size(25f, 25f), cornerRadius = CornerRadius(7f))
    if (umore == Umore.FESTA) {
        for (x in floatArrayOf(27f, 60f)) {
            drawArc(
                Scuro, startAngle = 200f, sweepAngle = 140f, useCenter = false,
                topLeft = Offset(x, 41f), size = Size(13f, 11f), style = Stroke(width = 3f, cap = StrokeCap.Round),
            )
        }
    } else {
        val su = if (umore == Umore.PENSIERO) -5f else 0f
        drawCircle(Scuro, radius = 5.5f, center = Offset(34.5f, 46f + su))
        drawCircle(Scuro, radius = 5.5f, center = Offset(65.5f, 46f + su))
        drawCircle(Color.White, radius = 1.8f, center = Offset(36.5f, 44f + su))
        drawCircle(Color.White, radius = 1.8f, center = Offset(67.5f, 44f + su))
    }
    // Cheeks and smile.
    drawOval(Colori.Guance, topLeft = Offset(19f, 62.5f), size = Size(10f, 7f))
    drawOval(Colori.Guance, topLeft = Offset(71f, 62.5f), size = Size(10f, 7f))
    if (umore == Umore.FESTA) {
        drawArc(Scuro, startAngle = 0f, sweepAngle = 180f, useCenter = true, topLeft = Offset(40f, 57f), size = Size(20f, 16f))
    } else {
        val sorriso = Path().apply { moveTo(42f, 65f); quadraticTo(50f, 73f, 58f, 65f) }
        drawPath(sorriso, Scuro, style = Stroke(width = 3f, cap = StrokeCap.Round))
    }
}
