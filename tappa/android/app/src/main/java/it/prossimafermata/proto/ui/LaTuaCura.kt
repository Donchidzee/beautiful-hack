@file:OptIn(ExperimentalMaterial3Api::class)

package it.prossimafermata.proto.ui

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.KeyboardArrowUp
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import it.prossimafermata.proto.Contenuti
import it.prossimafermata.proto.DatiDoveSiStudia
import it.prossimafermata.proto.StatoDove
import androidx.compose.ui.semantics.heading
import it.prossimafermata.proto.WidgetDove
import it.prossimafermata.proto.StatoWidget
import it.prossimafermata.proto.DatiWidget
import it.prossimafermata.proto.DatiOnboarding
import it.prossimafermata.proto.Profilo
import it.prossimafermata.proto.Ricerche
import it.prossimafermata.proto.SezioneCure
import it.prossimafermata.proto.SezioneDove
import it.prossimafermata.proto.Schermata
import it.prossimafermata.proto.Fermata
import it.prossimafermata.proto.Intanto
import it.prossimafermata.proto.Passo
import it.prossimafermata.proto.ProtoViewModel
import it.prossimafermata.proto.R
import kotlinx.coroutines.launch
import java.time.LocalDate
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * «La tua cura»: one question, «A che punto è la cura?», answered by Tappa in one sentence, on a four-step bar.
 * One main action (the doctor), one secondary action (the Live Update), the official stops folded away.
 */
@Composable
fun LaTuaCura(vm: ProtoViewModel, modifier: Modifier = Modifier) {
    val c = vm.contenuti
    val ctx = LocalContext.current
    var negate by remember { mutableStateOf(false) }
    val permesso = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { concesso ->
        negate = !concesso
        if (concesso) vm.avvisami(true)
    }
    val oggi = remember { LocalDate.now() }

    Column(
        modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp)
            .padding(top = 4.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        Intestazione(ultimo = vm.passo == vm.viaggio.ultimoPasso, vm::passoSuccessivo, vm::ricomincia, { vm.rifaiOnboarding() })
        // «Dove si studia»: the same search as the map, so the home and the map always say the same thing.
        val ds = c.doveSiStudia
        val malattiaProfilo = vm.profilo?.malattia
        if (ds != null && malattiaProfilo != null) {
            LaunchedEffect(vm.profilo) { vm.caricaDoveSiStudia() }
            SchedaDoveSiStudia(ds, malattiaProfilo, vm.doveSiStudia, c.mappa?.vediMappa, onRiprova = vm::caricaDoveSiStudia, onMappa = vm::apriMappaDaCasa)
        }
        // «Metti Tappa sulla schermata Home»: the guide to the widget, which shows this same card.
        c.widget?.let { w ->
            OutlinedButton(
                onClick = { vm.guidaWidgetAperta = true },
                modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp),
                shape = RoundedCornerShape(18.dp),
                border = BorderStroke(1.5.dp, Colori.TealScuro),
            ) { Text(w.apri, style = MaterialTheme.typography.labelLarge, color = Colori.TealScuro) }
        }
        c.onboarding?.let { o ->
            LaunchedEffect(vm.profilo) { vm.caricaPerTe() }
            PerTeScheda(
                o, vm.profilo, vm.perTe, vm.dove, vm.cure, vm.perTeCarica,
                onChiedi = { domanda -> vm.schermata = Schermata.CHAT; vm.chiedi(domanda) },
            ) { vm.rifaiOnboarding() }
        }
        Text(
            "${c.esempio.principioAttivo} · ${c.esempio.etichetta}",
            Modifier.padding(top = 4.dp, start = 4.dp),
            style = MaterialTheme.typography.bodySmall,
            color = Colori.TestoTenue,
        )
        SchedaPasso(c, vm.passo)
        vm.viaggio.tempo(vm.passo, oggi)?.let {
            Text(it, Modifier.padding(horizontal = 4.dp), style = MaterialTheme.typography.bodyLarge)
        }
        Button(
            onClick = { vm.intantoAperto = true },
            modifier = Modifier.fillMaxWidth().heightIn(min = 60.dp),
            shape = RoundedCornerShape(18.dp),
        ) {
            Text(c.intanto.titolo, style = MaterialTheme.typography.labelLarge, fontSize = 19.sp)
        }
        Avvisami(vm.avvisi) { attivi ->
            if (attivi && servePermesso(ctx)) {
                permesso.launch(Manifest.permission.POST_NOTIFICATIONS)
            } else {
                negate = false
                vm.avvisami(attivi)
            }
        }
        if (negate) {
            Text(stringResource(R.string.notifiche_negate), style = MaterialTheme.typography.bodyMedium, color = Colori.Rosso)
        }
        Dettagli(c, vm.viaggio.fermataAttuale(vm.passo), vm.dettagliAperti) { vm.dettagliAperti = !vm.dettagliAperti }
    }
    if (vm.intantoAperto) FoglioIntanto(c.intanto) { vm.intantoAperto = false }
    val w = c.widget
    val ds = c.doveSiStudia
    if (vm.guidaWidgetAperta && w != null && ds != null) {
        val pronto = vm.doveSiStudia as? StatoDove.Pronto
        // While «Dove si studia» is still loading, the preview shows the last saved answer (what the widget shows now).
        val stato = pronto?.let { WidgetDove.stato(it.esito, it.malattia, oggi) } ?: remember { WidgetDove.leggi(ctx) }
        FoglioWidget(w, ds, stato, puoAggiungere = remember { WidgetDove.puoAggiungere(ctx) }, avvertenza = c.avvertenza,
            onAggiungi = { WidgetDove.chiediAggiunta(ctx) }) { vm.guidaWidgetAperta = false }
    }
}

/**
 * «Tappa sulla schermata Home»: what the widget shows (a preview with the person's own data), the Android steps with
 * «Aggiungi il widget» (the system's dialog, when the launcher supports it), the iPhone steps for family members, and
 * the note: the widget shows only what the app shows, on the phone, and the doctor decides.
 */
@Composable
private fun FoglioWidget(
    w: DatiWidget,
    d: DatiDoveSiStudia,
    stato: StatoWidget?,
    puoAggiungere: Boolean,
    avvertenza: String,
    onAggiungi: () -> Unit,
    onChiudi: () -> Unit,
) {
    val foglio = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val scope = rememberCoroutineScope()
    ModalBottomSheet(onDismissRequest = onChiudi, sheetState = foglio, containerColor = Color.White) {
        Column(
            Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp)
                .padding(bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(20.dp),
        ) {
            // Title, one line, the widget itself, then one tap to add it (or three short steps by hand).
            Text(w.guidaTitolo, Modifier.semantics { heading() }, style = MaterialTheme.typography.headlineMedium)
            Text(w.guidaIntro, style = MaterialTheme.typography.titleMedium, color = Colori.TestoTenue)
            AnteprimaWidget(w, d, stato)
            if (puoAggiungere) {
                Button(
                    onClick = onAggiungi,
                    modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp),
                    shape = RoundedCornerShape(18.dp),
                ) { Text(w.aggiungiOra, style = MaterialTheme.typography.labelLarge) }
                Text(w.aMano, style = MaterialTheme.typography.bodyMedium, color = Colori.TestoTenue)
            }
            PassiGuida(w.android)
            Text("🔒 ${w.nota}", style = MaterialTheme.typography.bodyMedium, color = Colori.TestoTenue)
            // Rule 8 on every screen: the doctor or the pharmacist, and the 112.
            if (avvertenza.isNotBlank()) Text(avvertenza, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
            TextButton(
                onClick = { scope.launch { foglio.hide() }.invokeOnCompletion { onChiudi() } },
                modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp),
            ) { Text(stringResource(R.string.chiudi), style = MaterialTheme.typography.labelLarge) }
        }
    }
}

/** Three short numbered steps, light: a teal number in a pale circle, the sentence next to it, no boxes. */
@Composable
private fun PassiGuida(passi: List<String>) {
    Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
        passi.forEachIndexed { i, passo ->
            Row(Modifier.semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.Top) {
                Box(Modifier.size(32.dp).background(Colori.TealTenue, CircleShape), contentAlignment = Alignment.Center) {
                    Text("${i + 1}", color = Colori.TealScuro, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                }
                Spacer(Modifier.width(14.dp))
                Text(passo, Modifier.padding(top = 4.dp), style = MaterialTheme.typography.bodyLarge)
            }
        }
    }
}

/** What the widget looks like, drawn in the app with the same data: the light teal card, the track, the title. */
@Composable
private fun AnteprimaWidget(w: DatiWidget, d: DatiDoveSiStudia, stato: StatoWidget?) {
    Surface(
        shape = RoundedCornerShape(24.dp),
        color = Colori.TealTenue,
        border = BorderStroke(1.dp, Colori.TealScuro),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            if (stato == null || stato.livello <= 0) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Mascotte(Umore.ATTESA, Modifier.size(48.dp))
                    Spacer(Modifier.width(10.dp))
                    Text(stato?.let { "${it.malattia}: ${it.frase}" } ?: w.vuoto, style = MaterialTheme.typography.bodyLarge)
                }
            } else {
                Text(stato.malattia, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold, color = Colori.TealScuro)
                Text(stato.titolo, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, color = Colori.Inchiostro)
                val indice = stato.livello - 1
                Binario(d.passi, indice, if (stato.livello >= 3) Umore.FESTA else Umore.VIAGGIO, WidgetDove.descrizione(stato, d))
                Text(stato.frase, style = MaterialTheme.typography.bodyMedium, color = Colori.Inchiostro, maxLines = 2)
                Text(WidgetDove.aggiornato(stato, w), style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
            }
        }
    }
}

private fun servePermesso(ctx: Context) = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
    ContextCompat.checkSelfPermission(ctx, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED

@Composable
private fun Intestazione(ultimo: Boolean, onPassoSuccessivo: () -> Unit, onRicomincia: () -> Unit, onRifai: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            stringResource(R.string.titolo_cura),
            Modifier.weight(1f).padding(top = 8.dp),
            style = MaterialTheme.typography.headlineMedium,
        )
        MenuDemo(ultimo, onPassoSuccessivo, onRicomincia, onRifai)
    }
}

/** The overflow menu: redo the onboarding, and the demo controls, which never sit on the screen. */
@Composable
private fun MenuDemo(ultimo: Boolean, onPassoSuccessivo: () -> Unit, onRicomincia: () -> Unit, onRifai: () -> Unit) {
    var aperto by remember { mutableStateOf(false) }
    Box {
        IconButton(onClick = { aperto = true }) {
            Icon(Icons.Filled.MoreVert, contentDescription = stringResource(R.string.menu), tint = Colori.TestoTenue)
        }
        DropdownMenu(expanded = aperto, onDismissRequest = { aperto = false }, containerColor = Color.White) {
            DropdownMenuItem(
                text = { Text(stringResource(R.string.rifai_onboarding), style = MaterialTheme.typography.bodyLarge) },
                onClick = { aperto = false; onRifai() },
            )
            HorizontalDivider(color = Colori.Bordo)
            Text(
                stringResource(R.string.demo),
                Modifier.padding(horizontal = 16.dp, vertical = 6.dp),
                style = MaterialTheme.typography.labelMedium,
                color = Colori.TestoTenue,
            )
            DropdownMenuItem(
                text = { Text(stringResource(R.string.demo_passo_successivo), style = MaterialTheme.typography.bodyLarge) },
                onClick = { aperto = false; onPassoSuccessivo() },
                enabled = !ultimo,
            )
            DropdownMenuItem(
                text = { Text(stringResource(R.string.demo_ricomincia), style = MaterialTheme.typography.bodyLarge) },
                onClick = { aperto = false; onRicomincia() },
            )
        }
    }
}

/** The step's title in big type, Tappa's sentence in a bubble pointing at Tappa, Tappa on the current step. */
@Composable
private fun SchedaPasso(c: Contenuti, indice: Int) {
    val passo = c.passi[indice]
    Surface(
        shape = RoundedCornerShape(24.dp),
        color = Color.White,
        border = BorderStroke(1.dp, Colori.Bordo),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 18.dp, bottom = 14.dp)) {
            Text(passo.titolo, style = MaterialTheme.typography.headlineSmall, color = Colori.TealScuro)
            Spacer(Modifier.height(12.dp))
            Surface(
                shape = Fumetto((indice + 0.5f) / c.passi.size),
                color = Colori.TealTenue,
                modifier = Modifier.fillMaxWidth(),
            ) {
                Text(
                    passo.frase,
                    Modifier.padding(start = 16.dp, end = 16.dp, top = 14.dp, bottom = 14.dp + CODA),
                    style = MaterialTheme.typography.bodyLarge,
                    color = Colori.Inchiostro,
                )
            }
            BarraPassi(c.passi, indice)
        }
    }
}

private val CODA = 12.dp
private val BINARIO = 74.dp
private val TAPPA = 64.dp

/** A rounded bubble with its tail at [codaX] (0–1 of the width), pointing down at the mascot. */
private class Fumetto(private val codaX: Float) : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density): Outline {
        val r = with(density) { 20.dp.toPx() }
        val h = with(density) { CODA.toPx() }
        val fondo = size.height - h
        val x = (size.width * codaX).coerceIn(r + h, size.width - r - h)
        val corpo = Path().apply { addRoundRect(RoundRect(0f, 0f, size.width, fondo, CornerRadius(r))) }
        val coda = Path().apply { moveTo(x - h, fondo - 1f); lineTo(x, size.height); lineTo(x + h, fondo - 1f); close() }
        return Outline.Generic(Path.combine(PathOperation.Union, corpo, coda))
    }
}

/** The parcel-tracker bar: four stations, the track teal up to the current one, Tappa standing on it. */
@Composable
private fun BarraPassi(passi: List<Passo>, indice: Int) {
    Binario(passi.map { it.breve }, indice, Umore.da(passi[indice].umore), stringResource(R.string.passo_di, indice + 1, passi.size, passi[indice].breve))
}

/** The track itself, for any list of stations; [indice] −1 = no station reached yet (no mascot on the track). */
@Composable
private fun Binario(etichette: List<String>, indice: Int, umore: Umore, descrizione: String) {
    val n = etichette.size
    Column(Modifier.fillMaxWidth().clearAndSetSemantics { contentDescription = descrizione }) {
        BoxWithConstraints(Modifier.fillMaxWidth().height(BINARIO)) {
            val colonna = maxWidth / n
            Canvas(Modifier.fillMaxSize()) {
                val y = size.height - 8.dp.toPx()
                val passo = size.width / n
                fun x(i: Int) = passo * (i + 0.5f)
                val spessore = 6.dp.toPx()
                drawLine(Colori.Spento, Offset(x(0), y), Offset(x(n - 1), y), spessore, StrokeCap.Round)
                if (indice > 0) drawLine(Colori.Teal, Offset(x(0), y), Offset(x(indice), y), spessore, StrokeCap.Round)
                for (i in 0 until n) {
                    val centro = Offset(x(i), y)
                    if (i <= indice) {
                        drawCircle(Colori.Teal, 8.dp.toPx(), centro)
                    } else {
                        drawCircle(Colori.Spento, 8.dp.toPx(), centro)
                        drawCircle(Color.White, 4.dp.toPx(), centro)
                    }
                }
            }
            // The wheels (the bottom 7% of the drawing) rest on the track.
            if (indice >= 0) {
                Mascotte(
                    umore,
                    Modifier
                        .size(TAPPA)
                        .offset(x = colonna * (indice + 0.5f) - TAPPA / 2, y = BINARIO - 8.dp - 2.dp - TAPPA * 0.93f),
                )
            }
        }
        EtichettePassi(etichette, indice)
    }
}

/** The step names under their stations, centred, never cut: the first and last stay inside the bar. */
@Composable
private fun EtichettePassi(etichette: List<String>, indice: Int) {
    Layout(
        content = {
            etichette.forEachIndexed { i, p ->
                Text(
                    p,
                    style = MaterialTheme.typography.bodyMedium,
                    fontWeight = if (i == indice) FontWeight.Bold else FontWeight.Normal,
                    color = when {
                        i == indice -> Colori.TealScuro
                        i < indice -> Colori.Inchiostro
                        else -> Colori.TestoTenue
                    },
                    maxLines = 1,
                    softWrap = false,
                )
            }
        },
        modifier = Modifier.fillMaxWidth().padding(top = 4.dp),
    ) { misurabili, vincoli ->
        val larghezza = vincoli.maxWidth
        val testi = misurabili.map { it.measure(Constraints()) }
        layout(larghezza, testi.maxOfOrNull { it.height } ?: 0) {
            testi.forEachIndexed { i, t ->
                val centro = larghezza * (i + 0.5f) / testi.size
                t.placeRelative((centro - t.width / 2f).roundToInt().coerceIn(0, max(0, larghezza - t.width)), 0)
            }
        }
    }
}

/**
 * «Per te»: the onboarding's answers on the home, with the open studies on the person's illness from the public
 * registry, nearest first and within the distance chosen (as iOS PerTe.swift); always «decide il tuo medico».
 */
@Composable
private fun PerTeScheda(
    o: DatiOnboarding,
    profilo: Profilo?,
    esito: Ricerche.PerTeEsito?,
    dove: SezioneDove?,
    cure: SezioneCure?,
    carica: Boolean,
    onChiedi: (String) -> Unit,
    onAggiungi: () -> Unit,
) {
    val titolo = o.perTe.titoli.getOrElse(profilo?.perChi ?: 0) { o.perTe.titoli.first() }
    val malattia = profilo?.malattia
    val regione = profilo?.regione
    Surface(
        shape = RoundedCornerShape(24.dp),
        color = Colori.TealTenue,
        border = BorderStroke(1.dp, Colori.TealScuro),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(Modifier.padding(18.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(titolo, style = MaterialTheme.typography.titleLarge, color = Colori.TealScuro)
            if (malattia != null) {
                Text(
                    listOfNotNull(malattia, regione).joinToString(" · "),
                    style = MaterialTheme.typography.headlineSmall,
                    color = Colori.Inchiostro,
                )
                // The open studies are in «Dove si studia» above (both registries, like the map): no second list here
                // that could say something different.
                Text(o.perTe.medico, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = Colori.TealScuro)
                val domanda = if (regione != null) stringResource(R.string.cura_per_regione, malattia, regione)
                else stringResource(R.string.cura_per, malattia)
                Button(
                    onClick = { onChiedi(domanda) },
                    modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp),
                    shape = RoundedCornerShape(18.dp),
                ) {
                    Text(domanda, style = MaterialTheme.typography.labelLarge)
                }
                cure?.let { SezioneCureAutorizzate(it) }
                dove?.let { SezioneDoveCurarsi(it) }
            } else {
                Text(o.perTe.senzaMalattia, style = MaterialTheme.typography.bodyLarge)
                OutlinedButton(
                    onClick = onAggiungi,
                    modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp),
                    shape = RoundedCornerShape(18.dp),
                    border = BorderStroke(1.5.dp, Colori.TealScuro),
                ) {
                    Text(o.perTe.aggiungi, style = MaterialTheme.typography.labelLarge, color = Colori.TealScuro)
                }
            }
        }
    }
}

/**
 * «Cure autorizzate»: how many medicines authorised in Europe have the illness among their indications, how many are
 * on sale in Italy and how many the national health service pays for. Counts only, never a medicine's name.
 */
@Composable
private fun SezioneCureAutorizzate(s: SezioneCure) {
    Column(Modifier.fillMaxWidth().padding(top = 8.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        HorizontalDivider(color = Colori.Teal.copy(alpha = 0.4f))
        Text(s.titolo, style = MaterialTheme.typography.titleLarge, color = Colori.TealScuro)
        s.righe.forEach { Text(it, style = MaterialTheme.typography.bodyLarge) }
        Text(s.limite, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
        s.fonti.forEach { FonteLink(it) }
    }
}

/**
 * «Dove ci si cura in Italia»: the wards that usually treat the illness and how many hospitals have them in the
 * person's region and in which towns, from the Ministry of Health's open data; no hospital names; the doctor decides.
 */
@Composable
private fun SezioneDoveCurarsi(s: SezioneDove) {
    Column(Modifier.fillMaxWidth().padding(top = 8.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        HorizontalDivider(color = Colori.Teal.copy(alpha = 0.4f))
        Text(s.titolo, style = MaterialTheme.typography.titleLarge, color = Colori.TealScuro)
        s.reparti?.let { Text(it, style = MaterialTheme.typography.bodyLarge) }
        s.righe.forEach { riga ->
            Row(verticalAlignment = Alignment.Top) {
                Box(Modifier.padding(top = 9.dp).size(8.dp).background(Colori.Teal, CircleShape))
                Spacer(Modifier.width(10.dp))
                Text(riga, style = MaterialTheme.typography.bodyLarge)
            }
        }
        Text(s.medico, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = Colori.TealScuro)
        FonteLink(s.fonte)
    }
}

/** «Avvisami quando cambia»: one toggle for the Live Update, on and off. */
@Composable
private fun Avvisami(attivi: Boolean, onCambia: (Boolean) -> Unit) {
    Surface(
        checked = attivi,
        onCheckedChange = onCambia,
        shape = RoundedCornerShape(18.dp),
        color = if (attivi) Colori.TealTenue else Color.White,
        border = BorderStroke(1.5.dp, if (attivi) Colori.Teal else Colori.Bordo),
        modifier = Modifier.fillMaxWidth().semantics { role = Role.Switch },
    ) {
        Row(Modifier.heightIn(min = 60.dp).padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Notifications, contentDescription = null, tint = Colori.Teal)
            Spacer(Modifier.width(12.dp))
            Text(
                stringResource(R.string.avvisami),
                Modifier.weight(1f),
                style = MaterialTheme.typography.labelLarge,
                color = Colori.Inchiostro,
            )
            Switch(checked = attivi, onCheckedChange = null)
        }
    }
}

/** «Come funziona il viaggio di una cura», closed until asked: the eight official stops and the source. */
@Composable
private fun Dettagli(c: Contenuti, attuale: Int, aperti: Boolean, onCambia: () -> Unit) {
    Column(Modifier.fillMaxWidth()) {
        Surface(
            onClick = onCambia,
            shape = RoundedCornerShape(18.dp),
            color = Color.White,
            border = BorderStroke(1.dp, Colori.Bordo),
            modifier = Modifier.fillMaxWidth(),
        ) {
            Row(Modifier.heightIn(min = 60.dp).padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(c.dettagliTitolo, Modifier.weight(1f), style = MaterialTheme.typography.labelLarge, color = Colori.Inchiostro)
                Icon(
                    if (aperti) Icons.Filled.KeyboardArrowUp else Icons.Filled.KeyboardArrowDown,
                    contentDescription = null,
                    tint = Colori.TestoTenue,
                )
            }
        }
        AnimatedVisibility(visible = aperti) {
            Column(Modifier.padding(top = 16.dp, start = 4.dp, end = 4.dp)) {
                c.tappe.forEachIndexed { i, t -> RigaFermata(t, i, c.tappe.lastIndex, attuale) }
                Text(c.riferimento.dettaglio, style = MaterialTheme.typography.bodyMedium)
                Spacer(Modifier.height(6.dp))
                FonteLink(c.riferimento.fonte)
            }
        }
    }
}

/** One official stop on a vertical metro line: passed stops filled teal, the current one bigger, the next ones grey. */
@Composable
private fun RigaFermata(t: Fermata, i: Int, ultima: Int, attuale: Int) {
    val stato = stringResource(
        when {
            i < attuale -> R.string.stato_passata
            i == attuale -> R.string.stato_attuale
            else -> R.string.stato_futura
        },
    )
    Row(
        Modifier
            .fillMaxWidth()
            .height(IntrinsicSize.Min)
            .semantics(mergeDescendants = true) { stateDescription = stato },
    ) {
        Box(
            Modifier.width(40.dp).fillMaxHeight().drawBehind {
                val cx = size.width / 2
                val cy = 14.dp.toPx()
                val w = 5.dp.toPx()
                if (i > 0) drawLine(if (i <= attuale) Colori.Teal else Colori.Spento, Offset(cx, 0f), Offset(cx, cy), w)
                if (i < ultima) drawLine(if (i < attuale) Colori.Teal else Colori.Spento, Offset(cx, cy), Offset(cx, size.height), w)
                when {
                    i < attuale -> drawCircle(Colori.Teal, 8.dp.toPx(), Offset(cx, cy))
                    i == attuale -> {
                        drawCircle(Colori.Teal, 13.dp.toPx(), Offset(cx, cy))
                        drawCircle(Color.White, 5.dp.toPx(), Offset(cx, cy))
                    }
                    else -> {
                        drawCircle(Colori.Spento, 8.dp.toPx(), Offset(cx, cy))
                        drawCircle(Color.White, 4.dp.toPx(), Offset(cx, cy))
                    }
                }
            },
        )
        Column(Modifier.weight(1f).padding(start = 10.dp, bottom = 18.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    t.titolo,
                    Modifier.weight(1f, fill = false),
                    style = if (i == attuale) MaterialTheme.typography.titleLarge else MaterialTheme.typography.titleMedium,
                    color = if (i > attuale) Colori.TestoTenue else Colori.Inchiostro,
                )
                if (i == attuale) {
                    Spacer(Modifier.width(8.dp))
                    Surface(shape = RoundedCornerShape(50), color = Colori.Teal) {
                        Text(
                            stringResource(R.string.ora_qui),
                            Modifier.padding(horizontal = 10.dp, vertical = 2.dp),
                            style = MaterialTheme.typography.labelMedium,
                            color = Color.White,
                        )
                    }
                }
            }
            Text(t.testo, style = MaterialTheme.typography.bodyMedium, color = Colori.TestoTenue)
        }
    }
}

/** «Cosa posso fare intanto?»: the doctor, and three questions to bring to the visit. */
@Composable
private fun FoglioIntanto(intanto: Intanto, onChiudi: () -> Unit) {
    val stato = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val scope = rememberCoroutineScope()
    ModalBottomSheet(onDismissRequest = onChiudi, sheetState = stato, containerColor = Color.White) {
        Column(
            Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp)
                .padding(bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Mascotte(Umore.ATTESA, Modifier.size(56.dp))
                Spacer(Modifier.width(12.dp))
                Text(intanto.titolo, style = MaterialTheme.typography.headlineSmall, color = Colori.TealScuro)
            }
            Text(intanto.testo, style = MaterialTheme.typography.bodyLarge)
            Text(stringResource(R.string.domande_medico), style = MaterialTheme.typography.titleMedium)
            intanto.domande.forEachIndexed { i, domanda ->
                Surface(shape = RoundedCornerShape(16.dp), color = Colori.TealTenue, modifier = Modifier.fillMaxWidth()) {
                    Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            Modifier.size(32.dp).background(Colori.Teal, CircleShape),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text("${i + 1}", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                        }
                        Spacer(Modifier.width(12.dp))
                        Text(domanda, style = MaterialTheme.typography.bodyLarge)
                    }
                }
            }
            Button(
                onClick = { scope.launch { stato.hide() }.invokeOnCompletion { onChiudi() } },
                modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp),
                shape = RoundedCornerShape(18.dp),
            ) {
                Text(stringResource(R.string.chiudi), style = MaterialTheme.typography.labelLarge)
            }
        }
    }
}

/**
 * «Dove si studia una cura per…»: Nel mondo → In Europa → In Italia → Vicino a te, with Tappa on the step reached,
 * computed from the very places the trial map shows. Studies only in France: «In Europa», never «Italia».
 */
@Composable
private fun SchedaDoveSiStudia(
    d: DatiDoveSiStudia,
    malattia: String,
    stato: StatoDove?,
    vediMappa: String?,
    onRiprova: () -> Unit,
    onMappa: () -> Unit,
) {
    Surface(
        shape = RoundedCornerShape(24.dp),
        color = Color.White,
        border = BorderStroke(1.dp, Colori.TealScuro),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 18.dp, bottom = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(d.titolo.replace("{malattia}", malattia), style = MaterialTheme.typography.titleLarge, color = Colori.TealScuro)
            when (stato) {
                null, StatoDove.Carica -> Row(verticalAlignment = Alignment.CenterVertically) {
                    CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 3.dp, color = Colori.Teal)
                    Spacer(Modifier.width(10.dp))
                    Text(d.cerca.replace("{malattia}", malattia), style = MaterialTheme.typography.bodyLarge)
                }
                StatoDove.Errore -> {
                    Text(d.errore, style = MaterialTheme.typography.bodyLarge)
                    OutlinedButton(
                        onClick = onRiprova,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                        shape = RoundedCornerShape(18.dp),
                        border = BorderStroke(1.5.dp, Colori.TealScuro),
                    ) { Text(stringResource(R.string.riprova), style = MaterialTheme.typography.labelLarge, color = Colori.TealScuro) }
                }
                is StatoDove.Pronto -> {
                    val e = stato.esito
                    Text(e.titolo, style = MaterialTheme.typography.headlineSmall, color = Colori.Inchiostro)
                    val indice = e.livello - 1
                    val descrizione = if (indice >= 0) "${d.passi[indice]}, ${indice + 1} di ${d.passi.size}" else e.titolo
                    Binario(d.passi, indice, if (e.livello >= 3) Umore.FESTA else Umore.VIAGGIO, descrizione)
                    Text(e.frase, style = MaterialTheme.typography.bodyLarge)
                    if (e.livello > 0) Text(e.conteggio, style = MaterialTheme.typography.bodyMedium, color = Colori.TestoTenue)
                    if (vediMappa != null && e.livello > 0) {
                        OutlinedButton(
                            onClick = onMappa,
                            modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                            shape = RoundedCornerShape(18.dp),
                            border = BorderStroke(1.5.dp, Colori.TealScuro),
                        ) { Text(vediMappa, style = MaterialTheme.typography.labelLarge, color = Colori.TealScuro) }
                    }
                }
            }
            Text(d.medico, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = Colori.TealScuro)
        }
    }
}
