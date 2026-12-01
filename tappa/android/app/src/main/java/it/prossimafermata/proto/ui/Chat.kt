package it.prossimafermata.proto.ui

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.ui.draw.alpha
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Place
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.dp
import it.prossimafermata.proto.Azione
import it.prossimafermata.proto.DatiFarmacie
import it.prossimafermata.proto.FarmaciaTrovata
import it.prossimafermata.proto.Farmacie
import it.prossimafermata.proto.Posizione
import it.prossimafermata.proto.RichiestaFarmacia
import it.prossimafermata.proto.Instradatore
import it.prossimafermata.proto.Messaggio
import it.prossimafermata.proto.ProtoViewModel
import it.prossimafermata.proto.R
import it.prossimafermata.proto.Risposta

/**
 * «Chiedi a Tappa»: the greeting and big question buttons first, short answers from the official sources with the
 * source in small text, the guards' actions (112, AIFA, a question for the doctor). «C'è una cura per…?» searches
 * the public registry (only the illness's English name is sent); with Gemini Nano the knowledge answers are rephrased.
 */
@Composable
fun Chat(vm: ProtoViewModel, modifier: Modifier = Modifier) {
    val c = vm.contenuti
    var testo by rememberSaveable { mutableStateOf("") }
    val lista = rememberLazyListState()
    val chieste = vm.messaggi.mapNotNull { (it as? Messaggio.DallaPersona)?.testo }.toSet()
    // With an illness from the onboarding, the first big question searches for it.
    val malattia = vm.profilo?.malattia
    val cerca = malattia?.let { stringResource(R.string.cerca_studi, it) }
    val proposte = (listOfNotNull(cerca) + c.suggerimenti).filter { it !in chieste }
    val invia = { domanda: String ->
        vm.chiedi(domanda)
        testo = ""
    }
    // «Usa la mia posizione»: the system's question first (only once), then the same request with the position.
    val ctx = LocalContext.current
    var inAttesa by remember { mutableStateOf<RichiestaFarmacia?>(null) }
    val permesso = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { esiti ->
        vm.usaPosizione(inAttesa, esiti.values.any { it })
    }
    val usaPosizione = { r: RichiestaFarmacia? ->
        if (Posizione.autorizzata(ctx)) vm.usaPosizione(r, true)
        else {
            inAttesa = r
            permesso.launch(Posizione.permessi)
        }
    }

    // Items: title, greeting, the messages, the questions still to ask. After an answer, show it with its question.
    LaunchedEffect(vm.messaggi.size, vm.pensando) {
        if (vm.messaggi.isNotEmpty()) lista.animateScrollToItem(if (vm.pensando) vm.messaggi.size + 1 else vm.messaggi.size)
    }

    Column(modifier.fillMaxSize()) {
        LazyColumn(
            state = lista,
            modifier = Modifier.weight(1f).fillMaxWidth(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            item { IntestazioneChat(vm.modelloDisponibile) }
            item { BollaTappa(Risposta("saluto", c.mascotte.saluto), null, Umore.FESTA) }
            items(vm.messaggi) { m ->
                when (m) {
                    is Messaggio.DallaPersona -> BollaPersona(m.testo)
                    is Messaggio.DaTappa -> BollaTappa(
                        m.risposta,
                        m.domanda,
                        if (m.risposta.id == Instradatore.NON_SO) Umore.PENSIERO else Umore.ATTESA,
                        c.farmacie,
                        usaPosizione,
                        vediMappa = c.mappa?.vediMappa?.let { etichetta -> m.risposta.malattia?.let { etichetta to { vm.apriMappa(it) } } },
                    )
                }
            }
            if (vm.pensando) item { Pensa() }
            if (proposte.isNotEmpty() && !vm.pensando) item { Proposte(proposte, invia) }
        }
        CampoDomanda(testo, { testo = it }) { invia(testo) }
    }
}

/** «…» while Tappa searches the registry or the on-device model writes. */
@Composable
private fun Pensa() {
    val alfa by rememberInfiniteTransition(label = "pensa").animateFloat(
        initialValue = 0.3f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(350), RepeatMode.Reverse),
        label = "pensa",
    )
    Row(verticalAlignment = Alignment.CenterVertically) {
        Mascotte(Umore.PENSIERO, Modifier.size(44.dp))
        Spacer(Modifier.width(8.dp))
        Surface(shape = RoundedCornerShape(topStart = 4.dp, topEnd = 22.dp, bottomEnd = 22.dp, bottomStart = 22.dp), color = Color.White, border = BorderStroke(1.dp, Colori.Bordo)) {
            Text("…", Modifier.padding(horizontal = 20.dp, vertical = 8.dp).alpha(alfa), style = MaterialTheme.typography.headlineSmall, color = Colori.TestoTenue)
        }
    }
}

@Composable
private fun IntestazioneChat(conAi: Boolean) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(stringResource(R.string.titolo_chat), style = MaterialTheme.typography.headlineMedium)
        Surface(shape = RoundedCornerShape(50), color = Colori.TealTenue) {
            Row(Modifier.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Filled.CheckCircle, contentDescription = null, tint = Colori.Teal, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(6.dp))
                Text(stringResource(if (conAi) R.string.badge_fonti_ai else R.string.badge_fonti), style = MaterialTheme.typography.labelMedium, color = Colori.TealScuro)
            }
        }
    }
}

@Composable
private fun BollaTappa(
    r: Risposta,
    domanda: String?,
    umore: Umore,
    farmacie: DatiFarmacie? = null,
    usaPosizione: (RichiestaFarmacia?) -> Unit = {},
    vediMappa: Pair<String, () -> Unit>? = null,
) {
    val ctx = LocalContext.current
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Top) {
        Mascotte(umore, Modifier.size(44.dp))
        Spacer(Modifier.width(8.dp))
        Surface(
            shape = RoundedCornerShape(topStart = 4.dp, topEnd = 22.dp, bottomEnd = 22.dp, bottomStart = 22.dp),
            color = if (r.azione == Azione.CHIAMA_112) Colori.RossoTenue else Color.White,
            border = BorderStroke(1.dp, Colori.Bordo),
            modifier = Modifier.weight(1f),
        ) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(r.testo, style = MaterialTheme.typography.bodyLarge)
                when (r.azione) {
                    Azione.CHIAMA_112 -> Button(
                        onClick = { chiama112(ctx) },
                        colors = ButtonDefaults.buttonColors(containerColor = Colori.Rosso),
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                    ) {
                        Icon(Icons.Filled.Call, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text(stringResource(R.string.chiama_112), style = MaterialTheme.typography.labelLarge)
                    }
                    Azione.SEGNALA_AIFA -> r.fonte?.let { fonte ->
                        OutlinedButton(
                            onClick = { apriLink(ctx, fonte.url) },
                            border = BorderStroke(1.5.dp, Colori.TealScuro),
                            modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                        ) {
                            Text(stringResource(R.string.segnala_aifa), style = MaterialTheme.typography.labelLarge, color = Colori.TealScuro)
                        }
                    }
                    Azione.DOMANDA_MEDICO -> if (domanda != null) NotaMedico(domanda)
                    Azione.USA_POSIZIONE -> Unit
                    null -> Unit
                }
                r.siti.forEach { SitoLink(it) }
                vediMappa?.let { (etichetta, apri) ->
                    OutlinedButton(
                        onClick = apri,
                        border = BorderStroke(1.5.dp, Colori.TealScuro),
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                    ) {
                        Icon(Icons.Filled.Place, contentDescription = null, tint = Colori.TealScuro)
                        Spacer(Modifier.width(8.dp))
                        Text(etichetta, style = MaterialTheme.typography.labelLarge, color = Colori.TealScuro)
                    }
                }
                if (farmacie != null) r.farmacie.forEach { SchedaFarmacia(it, farmacie) }
                if (r.azione == Azione.USA_POSIZIONE && farmacie != null) {
                    Button(
                        onClick = { usaPosizione(r.richiestaFarmacia) },
                        colors = ButtonDefaults.buttonColors(containerColor = Colori.TealScuro),
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp),
                    ) {
                        Icon(Icons.Filled.Place, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text(farmacie.usaPosizione, style = MaterialTheme.typography.labelLarge)
                    }
                }
                r.fonte?.let { FonteLink(it) }
                r.altreFonti.forEach { FonteLink(it) }
                if (r.daModello) {
                    Text(stringResource(R.string.riformulato), style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
                }
                r.nota?.let { Text(it, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue) }
            }
        }
    }
}

/** The eligibility question becomes a question for the doctor (rule 7). */
@Composable
private fun NotaMedico(domanda: String) {
    Surface(shape = RoundedCornerShape(14.dp), color = Colori.TealTenue, modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(stringResource(R.string.domanda_medico), style = MaterialTheme.typography.titleMedium, color = Colori.TealScuro)
            Text("«$domanda»", style = MaterialTheme.typography.bodyLarge)
        }
    }
}

@Composable
private fun BollaPersona(testo: String) {
    Row(Modifier.fillMaxWidth().padding(start = 56.dp), horizontalArrangement = Arrangement.End) {
        Surface(shape = RoundedCornerShape(topStart = 22.dp, topEnd = 4.dp, bottomEnd = 22.dp, bottomStart = 22.dp), color = Colori.Teal) {
            Text(
                testo,
                Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
                style = MaterialTheme.typography.bodyLarge,
                color = Color.White,
            )
        }
    }
}

/** The suggested questions as big full-width buttons. */
@Composable
private fun Proposte(proposte: List<String>, invia: (String) -> Unit) {
    Column(Modifier.padding(top = 4.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        proposte.forEach { domanda ->
            OutlinedButton(
                onClick = { invia(domanda) },
                modifier = Modifier.fillMaxWidth().heightIn(min = 58.dp),
                shape = RoundedCornerShape(18.dp),
                border = BorderStroke(1.5.dp, Colori.TealScuro),
                colors = ButtonDefaults.outlinedButtonColors(containerColor = Color.White, contentColor = Colori.TealScuro),
                contentPadding = PaddingValues(horizontal = 18.dp, vertical = 12.dp),
            ) {
                Text(domanda, Modifier.fillMaxWidth(), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

@Composable
private fun CampoDomanda(testo: String, onCambia: (String) -> Unit, onInvia: () -> Unit) {
    Surface(color = Color.White) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            OutlinedTextField(
                value = testo,
                onValueChange = onCambia,
                modifier = Modifier.weight(1f),
                placeholder = { Text(stringResource(R.string.scrivi), style = MaterialTheme.typography.bodyLarge) },
                textStyle = MaterialTheme.typography.bodyLarge,
                shape = RoundedCornerShape(24.dp),
                maxLines = 4,
                keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Send),
                keyboardActions = KeyboardActions(onSend = { onInvia() }),
            )
            Spacer(Modifier.width(8.dp))
            FilledIconButton(onClick = onInvia, enabled = testo.isNotBlank(), modifier = Modifier.size(56.dp)) {
                Icon(Icons.AutoMirrored.Filled.Send, contentDescription = stringResource(R.string.invia))
            }
        }
    }
}

/** One pharmacy: «Farmacia», the address, how far and how long on foot; it opens the map. Never a name or a rank. */
@Composable
private fun SchedaFarmacia(f: FarmaciaTrovata, t: DatiFarmacie) {
    val ctx = LocalContext.current
    val quanto = f.km?.let { km -> listOf(Farmacie.distanza(km), Farmacie.tempo(km, t).trim(',', ' ')).filter { it.isNotEmpty() }.joinToString(" · ") }
    Surface(
        onClick = { apriLink(ctx, f.mappa) },
        shape = RoundedCornerShape(14.dp),
        color = Color.White,
        border = BorderStroke(1.dp, Colori.Bordo),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Row(Modifier.padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Place, contentDescription = null, tint = Colori.Teal, modifier = Modifier.size(26.dp))
            Spacer(Modifier.width(10.dp))
            Column {
                Text("Farmacia", style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                Text("${f.indirizzo}, ${f.comune}", style = MaterialTheme.typography.bodyMedium)
                quanto?.let { Text(it, style = MaterialTheme.typography.bodySmall) }
                Text(t.mappa, style = MaterialTheme.typography.bodySmall, color = Colori.TealScuro, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}
