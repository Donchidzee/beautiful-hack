package it.prossimafermata.proto.ui

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.drawable.BitmapDrawable
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import it.prossimafermata.proto.Suggerimento
import kotlinx.coroutines.delay
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import it.prossimafermata.proto.DatiMappa
import it.prossimafermata.proto.Livello
import it.prossimafermata.proto.LuogoMappa
import it.prossimafermata.proto.ProtoViewModel
import it.prossimafermata.proto.R
import it.prossimafermata.proto.StatoMappa
import it.prossimafermata.proto.StudioMappa
import it.prossimafermata.proto.StudiMappa
import org.osmdroid.config.Configuration
import org.osmdroid.tileprovider.tilesource.TileSourceFactory
import org.osmdroid.util.GeoPoint
import org.osmdroid.views.CustomZoomButtonsController
import org.osmdroid.views.MapView
import org.osmdroid.views.overlay.CopyrightOverlay
import org.osmdroid.views.overlay.Marker
import java.io.File

private val Giallo = Color(0xFFF5C400)
private val Blu = Color(0xFF1A2B6B)

/**
 * «Studi sulla mappa», after the EMA trial map: an illness, the switch «solo studi che cercano pazienti», the counts,
 * the map (OpenStreetMap) with a yellow dot where a trial recruits and a dark blue one where it does not now, and the
 * same places as a list (for TalkBack and for big fonts). A place opens its trials: code, status, phase, condition, ages,
 * start, the official page and «Manda al tuo medico». Never a title, a sponsor, a product or a hospital's name.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun StudiSchermata(vm: ProtoViewModel, m: DatiMappa, modifier: Modifier = Modifier) {
    var scelto by remember { mutableStateOf<LuogoMappa?>(null) }
    // The profile's illness, the first time.
    LaunchedEffect(Unit) {
        if (vm.testoMappa.isEmpty()) vm.profilo?.malattia?.let { vm.testoMappa = it }
    }
    val stato = vm.mappa
    val luoghi = (stato as? StatoMappa.Pronta)?.esito?.luoghi.orEmpty()
        .sortedWith(compareByDescending<LuogoMappa> { it.paese == "Italia" }.thenByDescending { it.aperto }.thenByDescending { it.studi.size })

    LazyColumn(
        modifier.fillMaxSize(),
        contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(m.titolo, style = MaterialTheme.typography.headlineMedium, modifier = Modifier.semantics { heading() })
                Text(m.intro, style = MaterialTheme.typography.bodyLarge)
            }
        }
        item { Ricerca(vm, m) }
        when (stato) {
            StatoMappa.Vuota -> Unit
            StatoMappa.Carica -> item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    CircularProgressIndicator(Modifier.size(28.dp), color = Colori.Teal)
                    Spacer(Modifier.width(12.dp))
                    Text(m.caricamento, style = MaterialTheme.typography.bodyLarge)
                }
            }
            StatoMappa.Errore -> item { Avviso(m.errore) }
            StatoMappa.NonCapito -> item { Avviso(m.nonCapito) }
            is StatoMappa.Nessuno -> item { Avviso(m.nessuno.replace("{condizione}", stato.malattia)) }
            is StatoMappa.Pronta -> {
                item { Contatori(m, stato) }
                item { Mappa(luoghi) { scelto = it } }
                items(luoghi) { l -> RigaLuogo(l, m) { scelto = l } }
            }
        }
        item {
            Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(m.medico, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                Text(m.privacy, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
                m.fonti.forEach { FonteTesto(it) }
            }
        }
    }

    scelto?.let { l ->
        ModalBottomSheet(onDismissRequest = { scelto = null }, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
            SchedaLuogo(l, m, vm.contenuti.avvertenza)
        }
    }
}

@Composable
private fun Ricerca(vm: ProtoViewModel, m: DatiMappa) {
    // Suggestions while typing, like the EMA trial map: Tappa's dictionary and Orphanet, each with its English name.
    var aFuoco by remember { mutableStateOf(false) }
    var scritto by remember { mutableStateOf(false) }   // true after the person types; false after a choice
    var proposte by remember { mutableStateOf<List<Suggerimento>>(emptyList()) }
    val tastiera = LocalSoftwareKeyboardController.current
    val fuoco = LocalFocusManager.current
    LaunchedEffect(vm.testoMappa, scritto) {
        if (!scritto) { proposte = emptyList(); return@LaunchedEffect }
        delay(120)
        proposte = vm.suggerisci(vm.testoMappa)
    }
    val scegli = { s: Suggerimento ->
        vm.testoMappa = s.nome
        scritto = false
        proposte = emptyList()
        tastiera?.hide()
        fuoco.clearFocus()
        vm.cercaStudi(s.nome, s.inglese)
    }
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        OutlinedTextField(
            value = vm.testoMappa,
            onValueChange = { vm.testoMappa = it; scritto = true },
            modifier = Modifier.fillMaxWidth().onFocusChanged { aFuoco = it.isFocused },
            label = { Text(m.campo) },
            placeholder = { Text(m.esempio) },
            singleLine = true,
            textStyle = MaterialTheme.typography.bodyLarge,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Search),
            keyboardActions = KeyboardActions(onSearch = { scritto = false; tastiera?.hide(); vm.cercaStudi() }),
        )
        if (aFuoco && scritto && proposte.isNotEmpty()) Proposte(proposte, m, scegli)
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 56.dp)
                .toggleable(value = vm.soloAperti, role = Role.Switch, onValueChange = { vm.soloAperti = it; vm.cercaStudi() }),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(m.soloAperti, Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
            Switch(checked = vm.soloAperti, onCheckedChange = null)
        }
        Button(
            onClick = { scritto = false; tastiera?.hide(); vm.cercaStudi() },
            enabled = vm.testoMappa.isNotBlank() && vm.mappa != StatoMappa.Carica,
            modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Colori.TealScuro),
        ) {
            Icon(Icons.Filled.Search, contentDescription = null)
            Spacer(Modifier.width(8.dp))
            Text(m.cerca, style = MaterialTheme.typography.labelLarge)
        }
    }
}

/** Up to six names under the field: the Italian name, «detto anche: …» when a synonym matched; the sources below. */
@Composable
private fun Proposte(proposte: List<Suggerimento>, m: DatiMappa, scegli: (Suggerimento) -> Unit) {
    Surface(
        shape = RoundedCornerShape(14.dp),
        color = Color.White,
        border = BorderStroke(1.dp, Colori.Bordo),
        shadowElevation = 4.dp,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column {
            Text(
                "${m.suggerimentiAiuto}: ${proposte.size}",
                Modifier
                    .padding(horizontal = 14.dp, vertical = 6.dp)
                    .semantics { heading(); liveRegion = LiveRegionMode.Polite },
                style = MaterialTheme.typography.labelMedium,
                color = Colori.TestoTenue,
            )
            proposte.forEach { s ->
                Column(
                    Modifier
                        .fillMaxWidth()
                        .heightIn(min = 52.dp)
                        .clickable(role = Role.Button) { scegli(s) }
                        .padding(horizontal = 14.dp, vertical = 8.dp),
                    verticalArrangement = Arrangement.Center,
                ) {
                    Text(s.nome, style = MaterialTheme.typography.bodyLarge)
                    s.sinonimo?.let {
                        Text(m.ancheDetto.replace("{sinonimo}", it), style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
                    }
                }
            }
            Text(
                m.suggerimentiFonte,
                Modifier.padding(horizontal = 14.dp, vertical = 6.dp),
                style = MaterialTheme.typography.labelSmall,
                color = Colori.TestoTenue,
            )
        }
    }
}

@Composable
private fun Avviso(testo: String) {
    Surface(shape = RoundedCornerShape(14.dp), color = Colori.Avviso, modifier = Modifier.fillMaxWidth()) {
        Text(testo, Modifier.padding(14.dp), style = MaterialTheme.typography.bodyLarge)
    }
}

@Composable
private fun Contatori(m: DatiMappa, p: StatoMappa.Pronta) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Numero(m.studi, p.esito.studi, Modifier.weight(1f))
            Numero(m.centri, p.esito.centri, Modifier.weight(1f))
        }
        Text(m.cercato.replace("{inglese}", p.inglese), style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp), verticalAlignment = Alignment.CenterVertically) {
            Legenda(Giallo, m.legendaAperto)
            Legenda(Blu, m.legendaAltro)
        }
    }
}

@Composable
private fun Numero(etichetta: String, n: Int, modifier: Modifier) {
    Surface(shape = RoundedCornerShape(14.dp), color = Color.White, border = BorderStroke(1.dp, Colori.Bordo), modifier = modifier) {
        Column(
            Modifier.padding(12.dp).clearAndSetSemantics { contentDescription = "$etichetta: $n" },
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(etichetta, style = MaterialTheme.typography.bodyMedium)
            Text("$n", style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold, color = Blu)
        }
    }
}

@Composable
private fun Legenda(colore: Color, testo: String) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Punto(colore)
        Spacer(Modifier.width(6.dp))
        Text(testo, style = MaterialTheme.typography.bodyMedium)
    }
}

@Composable
private fun Punto(colore: Color) {
    Box(Modifier.size(14.dp).background(colore, CircleShape).semantics { })
}

/** The OpenStreetMap map, centred on Italy and Europe; a dot per place, tapping it opens the place. */
@Composable
private fun Mappa(luoghi: List<LuogoMappa>, apri: (LuogoMappa) -> Unit) {
    val ctx = LocalContext.current
    val mappa = remember {
        Configuration.getInstance().apply {
            userAgentValue = ctx.packageName
            osmdroidBasePath = File(ctx.cacheDir, "osmdroid")
            osmdroidTileCache = File(osmdroidBasePath, "tiles")
        }
        MapView(ctx).apply {
            setTileSource(TileSourceFactory.MAPNIK)
            setMultiTouchControls(true)
            zoomController.setVisibility(CustomZoomButtonsController.Visibility.ALWAYS)
            controller.setZoom(5.6)   // Italy first, as on iPhone; pinch out for Europe and the world
            controller.setCenter(GeoPoint(42.0, 12.6))
            isTilesScaledToDpi = true
            // The map takes the finger inside the scrolling screen.
            setOnTouchListener { v, _ ->
                v.parent?.requestDisallowInterceptTouchEvent(true)
                false
            }
            onResume()
        }
    }
    DisposableEffect(Unit) { onDispose { mappa.onDetach() } }
    Surface(shape = RoundedCornerShape(16.dp), border = BorderStroke(1.dp, Colori.Bordo)) {
        AndroidView(
            factory = { mappa },
            modifier = Modifier.fillMaxWidth().height(360.dp),
            update = { map ->
                if (map.tag !== luoghi) {
                    map.tag = luoghi
                    map.overlays.clear()
                    val giallo = cerchio(map.context, Giallo)
                    val blu = cerchio(map.context, Blu)
                    // Recruiting places last, so their yellow dots are on top.
                    for (l in luoghi.sortedBy { it.aperto }) {
                        map.overlays += Marker(map).apply {
                            position = GeoPoint(l.lat, l.lon)
                            setAnchor(Marker.ANCHOR_CENTER, Marker.ANCHOR_CENTER)
                            icon = if (l.aperto) giallo else blu
                            title = l.nome
                            setOnMarkerClickListener { _, _ -> apri(l); true }
                        }
                    }
                    map.overlays += CopyrightOverlay(map.context)
                    map.invalidate()
                }
            },
        )
    }
}

private fun cerchio(ctx: Context, colore: Color): BitmapDrawable {
    val d = ctx.resources.displayMetrics.density
    val lato = (18 * d).toInt()
    val bmp = Bitmap.createBitmap(lato, lato, Bitmap.Config.ARGB_8888)
    val c = Canvas(bmp)
    val p = Paint(Paint.ANTI_ALIAS_FLAG)
    p.color = colore.toArgb()
    c.drawCircle(lato / 2f, lato / 2f, lato / 2f - 1.5f * d, p)
    p.style = Paint.Style.STROKE
    p.strokeWidth = 1.5f * d
    p.color = android.graphics.Color.WHITE
    c.drawCircle(lato / 2f, lato / 2f, lato / 2f - 1.5f * d, p)
    return BitmapDrawable(ctx.resources, bmp)
}

private fun quanti(m: DatiMappa, n: Int) = if (n == 1) m.unoQui else m.tantiQui.replace("{n}", "$n")

/** The same places as a list: TalkBack reads them, big fonts fit, a big target opens each. */
@Composable
private fun RigaLuogo(l: LuogoMappa, m: DatiMappa, apri: () -> Unit) {
    val dove = if (l.livello == Livello.PAESE) l.paese else "${l.nome}, ${l.paese}"
    Surface(
        onClick = apri,
        shape = RoundedCornerShape(14.dp),
        color = Color.White,
        border = BorderStroke(1.dp, Colori.Bordo),
        modifier = Modifier.fillMaxWidth().heightIn(min = 56.dp),
    ) {
        Row(Modifier.padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Punto(if (l.aperto) Giallo else Blu)
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Text(dove, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                Text(
                    quanti(m, l.studi.size) + if (l.aperto) " · ${m.legendaAperto}" else "",
                    style = MaterialTheme.typography.bodyMedium,
                    color = Colori.TestoTenue,
                )
            }
        }
    }
}

@Composable
private fun SchedaLuogo(l: LuogoMappa, m: DatiMappa, avvertenza: String) {
    val ctx = LocalContext.current
    val dove = if (l.livello == Livello.PAESE) l.paese else "${l.nome}, ${l.paese}"
    Column(
        Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp).navigationBarsPadding(),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text(dove, style = MaterialTheme.typography.headlineSmall, modifier = Modifier.semantics { heading() })
        Text(quanti(m, l.studi.size), style = MaterialTheme.typography.bodyLarge)
        if (l.livello == Livello.PAESE) Text(m.paeseNota.replace("{paese}", l.paese), style = MaterialTheme.typography.bodyMedium, color = Colori.TestoTenue)
        l.studi.forEach { CartaStudio(it, dove, m) }
        Text(m.medico, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
        Text(m.privacy, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
        m.fonti.forEach { FonteTesto(it) }
        Surface(shape = RoundedCornerShape(14.dp), color = Colori.Avviso, modifier = Modifier.fillMaxWidth()) {
            Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(avvertenza, style = MaterialTheme.typography.bodyMedium)
                Button(
                    onClick = { chiama112(ctx) },
                    colors = ButtonDefaults.buttonColors(containerColor = Colori.Rosso),
                    modifier = Modifier.heightIn(min = 48.dp),
                ) {
                    Icon(Icons.Filled.Call, contentDescription = null)
                    Spacer(Modifier.width(6.dp))
                    Text(stringResource(R.string.chiama_112))
                }
            }
        }
        Spacer(Modifier.height(16.dp))
    }
}

@Composable
private fun CartaStudio(s: StudioMappa, dove: String, m: DatiMappa) {
    val ctx = LocalContext.current
    Surface(
        shape = RoundedCornerShape(16.dp),
        color = Color.White,
        border = BorderStroke(if (s.aperto) 2.dp else 1.dp, if (s.aperto) Giallo else Colori.Bordo),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text("${m.codice}: ${s.codice}", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            Text(s.fonte, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
            if (s.stato.isNotEmpty()) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Punto(if (s.aperto) Giallo else Blu)
                    Spacer(Modifier.width(8.dp))
                    Text(s.stato, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                }
            }
            Campo(m.fase, s.fase)
            Campo(m.condizione, s.condizione)
            Campo(m.eta, s.eta)
            Campo(m.inizio, s.inizio)
            // No link to the study's page: the code goes to the doctor, who looks it up.
            Button(
                onClick = { condividi(ctx, StudiMappa.messaggioMedico(m, s, dove), m.condividi) },
                colors = ButtonDefaults.buttonColors(containerColor = Colori.TealScuro),
                modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
            ) {
                Icon(Icons.Filled.Share, contentDescription = null)
                Spacer(Modifier.width(8.dp))
                Text(m.condividi, style = MaterialTheme.typography.labelLarge)
            }
        }
    }
}

@Composable
private fun Campo(etichetta: String, valore: String) {
    if (valore.isBlank()) return
    Column(Modifier.semantics(mergeDescendants = true) { }) {
        Text(etichetta, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
        Text(valore, style = MaterialTheme.typography.bodyLarge)
    }
}

/** The system's share sheet: the person chooses how to send it to their doctor. */
private fun condividi(ctx: Context, testo: String, titolo: String) {
    val invio = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, testo)
    try {
        ctx.startActivity(Intent.createChooser(invio, titolo))
    } catch (_: ActivityNotFoundException) {
        // Nothing can share text on this device.
    }
}
