package it.prossimafermata.proto.ui

import android.os.Build
import android.provider.Settings
import android.view.HapticFeedbackConstants
import android.view.View
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.stateDescription
import it.prossimafermata.proto.Accessibilita
import it.prossimafermata.proto.AccessibilitaOnboarding
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.Call
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import it.prossimafermata.proto.DatiOnboarding
import it.prossimafermata.proto.EsitoMalattia
import it.prossimafermata.proto.MalattiaCapita
import it.prossimafermata.proto.Onboarding
import it.prossimafermata.proto.Profilo
import it.prossimafermata.proto.ProtoViewModel
import it.prossimafermata.proto.R
import it.prossimafermata.proto.Regioni
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/** A line of the onboarding chat. */
private sealed interface Battuta {
    /** [domanda]: a question, a heading for TalkBack. */
    data class DiTappa(val testo: String, val umore: Umore, val chiama112: Boolean = false, val domanda: Boolean = false) : Battuta
    data class DellaPersona(val testo: String) : Battuta
    data class Riepilogo(val profilo: Profilo) : Battuta
}

/** Which answers the big-button area offers now (none while Tappa is typing). */
private enum class Attesa { NIENTE, INIZIAMO, PER_CHI, MALATTIA, CONFERMA, REGIONE, DISTANZA, INIZIA }

/** The haptic feedback: a light tick on every answer, a confirm on «Inizia», a reject when the emergency guard fires. */
private enum class Vibrazione { RISPOSTA, INIZIA, EMERGENZA }

private const val SCRIVE_MS = 700L
private const val DEMO_MS = 1200L

/** The conversation: Tappa's lines one at a time after «…», the person's answers, the profile being built. */
private class Copione(
    private val o: DatiOnboarding,
    private val scope: CoroutineScope,
    private val valuta: (String) -> EsitoMalattia,
    private val capisci: suspend (String) -> MalattiaCapita?,
    private val onFine: (Profilo) -> Unit,
    private val vibra: (Vibrazione) -> Unit,
    /** Tells TalkBack each new line of Tappa's (a polite announcement). */
    private val annuncia: (String) -> Unit,
) {
    val battute = mutableStateListOf<Battuta>()
    var scrive by mutableStateOf(false)
    var umore by mutableStateOf(Umore.FESTA)
    var attesa by mutableStateOf(Attesa.NIENTE)
    /** -1 intro, 0–3 the four questions, 4 the end: the progress dots. */
    var passo by mutableIntStateOf(-1)
    var profilo by mutableStateOf(Profilo())
    private var proposta: MalattiaCapita? = null

    private suspend fun dice(testo: String, umore: Umore, chiama112: Boolean = false, domanda: Boolean = false) {
        this.umore = umore
        scrive = true
        delay(SCRIVE_MS)
        scrive = false
        battute += Battuta.DiTappa(testo, umore, chiama112, domanda)
        if (chiama112) vibra(Vibrazione.EMERGENZA)
        annuncia(testo)
    }

    private fun turno(risposta: String?, blocco: suspend () -> Unit) {
        attesa = Attesa.NIENTE
        if (risposta != null) {
            battute += Battuta.DellaPersona(risposta)
            vibra(Vibrazione.RISPOSTA)
        }
        scope.launch { blocco() }
    }

    /** The distance answers offered now: all of them, or only some when the region was skipped. */
    var opzioniDistanza by mutableStateOf(o.domanda("distanza").risposte.indices.toList())
        private set

    private suspend fun chiedi(i: Int) {
        passo = i
        val testo = if (o.domande[i].id == "distanza") {
            val d = Onboarding.domandaDistanza(o, profilo.regione)
            opzioniDistanza = d.opzioni
            d.testo
        } else {
            o.domande[i].testo
        }
        dice(testo, Umore.ATTESA, domanda = true)
        attesa = when (o.domande[i].id) {
            "perChi" -> Attesa.PER_CHI
            "malattia" -> Attesa.MALATTIA
            "regione" -> Attesa.REGIONE
            else -> Attesa.DISTANZA
        }
    }

    private fun commento(chiave: String) = o.commenti[chiave]

    fun avvia() = turno(null) {
        o.intro.forEach { dice(it, Umore.FESTA) }
        attesa = Attesa.INIZIAMO
    }

    fun iniziamo() = turno(o.iniziamo) { chiedi(0) }

    fun perChi(i: Int) = turno(o.domanda("perChi").risposte[i]) {
        profilo = profilo.copy(perChi = i)
        commento("perChi")?.let { dice(it, Umore.ATTESA) }
        chiedi(1)
    }

    /**
     * The guards first (an emergency gets the 112, symptoms or medicines go back to the doctor); then the on-device
     * model or the dictionary finds the illness's name, Tappa repeats only the name and the person confirms it.
     */
    fun malattia(testo: String) {
        if (testo.isBlank()) return
        turno(testo.trim()) {
            when (val esito = valuta(testo)) {
                is EsitoMalattia.Guardia -> {
                    dice(esito.risposta, Umore.ATTESA, chiama112 = esito.chiama112)
                    attesa = Attesa.MALATTIA
                }
                EsitoMalattia.NonCapita -> {
                    dice(o.nonCapita, Umore.ATTESA)
                    attesa = Attesa.MALATTIA
                }
                is EsitoMalattia.DaCapire -> {
                    umore = Umore.PENSIERO
                    scrive = true
                    val capita = capisci(esito.testo)
                    scrive = false
                    val p = Onboarding.proposta(esito.testo, capita)
                    proposta = p
                    dice(o.conferma.replace("{malattia}", p.malattia), Umore.PENSIERO)
                    attesa = Attesa.CONFERMA
                }
            }
        }
    }

    fun malattiaSaltata() = turno(o.domanda("malattia").risposte.first()) {
        profilo = profilo.copy(malattia = null)
        commento("malattiaSaltata")?.let { dice(it, Umore.ATTESA) }
        chiedi(2)
    }

    fun conferma(giusto: Boolean) = turno(if (giusto) o.confermaSi else o.confermaNo) {
        if (giusto) {
            val p = proposta
            profilo = profilo.copy(malattia = p?.malattia, malattiaInglese = p?.inglese?.takeIf { it.isNotBlank() })
            chiedi(2)
        } else {
            dice(o.nonCapita, Umore.ATTESA)
            attesa = Attesa.MALATTIA
        }
    }

    fun regione(nome: String?) = turno(nome ?: o.domanda("regione").risposte.first()) {
        profilo = profilo.copy(regione = nome)
        commento(if (nome != null) "regione" else "regioneSaltata")?.let { dice(it, Umore.ATTESA) }
        chiedi(3)
    }

    fun distanza(i: Int) = turno(o.domanda("distanza").risposte[i]) {
        profilo = profilo.copy(distanza = i)
        commento("distanza")?.let { dice(it, Umore.ATTESA) }
        // The last question: straight to the end and the summary.
        passo = o.domande.size
        dice(o.fine, Umore.FESTA)
        dice(o.riepilogo, Umore.FESTA)
        battute += Battuta.Riepilogo(profilo)
        dice(o.privacy, Umore.FESTA)
        attesa = Attesa.INIZIA
    }

    fun inizia() {
        vibra(Vibrazione.INIZIA)
        onFine(profilo)
    }

    fun salta() = onFine(profilo)
}

/**
 * The first-launch onboarding, full screen before the tabs: a chat with Tappa, four questions answered with big
 * buttons, a summary, and the answers saved on the phone only (rules 1 and 10). An illness typed here goes through
 * the guards first: an emergency gets the 112, symptoms or medicines go back to the doctor (rules 7 and 8); only then
 * the on-device model (or the dictionary) finds the name and its English term for the registry.
 */
@Composable
fun OnboardingSchermata(vm: ProtoViewModel, o: DatiOnboarding) {
    val scope = rememberCoroutineScope()
    val view = LocalView.current
    val ctx = LocalContext.current
    val a = o.accessibilita
    // «Rimuovi animazioni» or the developer animator scale at 0: no bounce, no pulsing dots, no animated scroll.
    val animazioniRidotte = remember {
        Accessibilita.animazioniRidotte(Settings.Global.getFloat(ctx.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f))
    }
    val copione = remember {
        Copione(
            o, scope, vm::valutaMalattia, vm::capisciMalattia, vm::concludiOnboarding,
            vibra = { v -> vibrazione(view, v) },
            annuncia = { testo -> annuncia(view, Accessibilita.tappaDice(a, testo)) },
        )
    }
    LaunchedEffect(Unit) { copione.avvia() }

    // The demo plays the answers by itself, one step every 1.2 s.
    val demo = vm.onboardingDemo
    LaunchedEffect(copione.attesa) {
        if (demo == null) return@LaunchedEffect
        when (copione.attesa) {
            Attesa.NIENTE -> Unit
            Attesa.INIZIA -> { delay(4 * DEMO_MS); copione.inizia() }
            else -> {
                delay(DEMO_MS)
                when (copione.attesa) {
                    Attesa.INIZIAMO -> copione.iniziamo()
                    Attesa.PER_CHI -> copione.perChi(demo.perChi ?: 0)
                    Attesa.MALATTIA -> demo.malattia?.let { copione.malattia(it) } ?: copione.malattiaSaltata()
                    Attesa.CONFERMA -> copione.conferma(true)
                    Attesa.REGIONE -> copione.regione(demo.regione)
                    Attesa.DISTANZA -> copione.distanza(Onboarding.distanzaOfferta(demo.distanza, copione.opzioniDistanza))
                    else -> Unit
                }
            }
        }
    }

    val lista = rememberLazyListState()
    LaunchedEffect(copione.battute.size, copione.scrive) {
        val ultimo = copione.battute.size + if (copione.scrive) 1 else 0
        if (animazioniRidotte) lista.scrollToItem(ultimo) else lista.animateScrollToItem(ultimo)
    }

    Surface(color = MaterialTheme.colorScheme.background, modifier = Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().imePadding()) {
            BarraOnboarding(copione.passo, o.domande.size, o.salta, a, copione::salta)
            LazyColumn(
                state = lista,
                modifier = Modifier.weight(1f).fillMaxWidth(),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                item { MascotteGrande(animazioniRidotte) }
                items(copione.battute) { b ->
                    when (b) {
                        is Battuta.DiTappa -> FumettoTappa(b, a)
                        is Battuta.DellaPersona -> FumettoPersona(b.testo, a)
                        is Battuta.Riepilogo -> SchedaRiepilogo(b.profilo, o)
                    }
                }
                if (copione.scrive) item { StaScrivendo(copione.umore, a, animazioniRidotte) }
            }
            AreaRisposte(copione, o)
        }
    }
}

/** Light tick on answers, confirm on «Inizia», reject on an emergency; the system's haptics setting is respected. */
private fun vibrazione(view: View, v: Vibrazione) {
    val costante = when (v) {
        Vibrazione.RISPOSTA, Vibrazione.INIZIA ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.CLOCK_TICK
        Vibrazione.EMERGENZA ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) HapticFeedbackConstants.REJECT else HapticFeedbackConstants.LONG_PRESS
    }
    view.performHapticFeedback(costante)
}

/** A polite TalkBack announcement of Tappa's new line (nothing happens without an accessibility service). */
@Suppress("DEPRECATION")
private fun annuncia(view: View, testo: String) = view.announceForAccessibility(testo)

/** One progress dot per question (one node for TalkBack: «Domanda n di 4», or «Benvenuto»), and «Salta». */
@Composable
private fun BarraOnboarding(passo: Int, domande: Int, salta: String, a: AccessibilitaOnboarding, onSalta: () -> Unit) {
    val stato = Accessibilita.progresso(a, passo, domande)
    Row(
        Modifier.fillMaxWidth().padding(start = 20.dp, end = 8.dp, top = 8.dp, bottom = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            Modifier.weight(1f).heightIn(min = 48.dp).clearAndSetSemantics { stateDescription = stato },
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            repeat(domande) { i ->
                val attuale = i == passo
                Box(
                    Modifier
                        .size(if (attuale) 14.dp else 10.dp)
                        .background(if (i <= passo) Colori.Teal else Colori.Spento, CircleShape),
                )
            }
        }
        Box(
            Modifier
                .heightIn(min = 48.dp)
                .widthIn(min = 48.dp)
                .clip(RoundedCornerShape(24.dp))
                .clickable(onClickLabel = a.saltaAiuto, role = Role.Button, onClick = onSalta)
                .padding(horizontal = 16.dp),
            contentAlignment = Alignment.Center,
        ) {
            Text(salta, style = MaterialTheme.typography.labelLarge, color = Colori.TestoTenue)
        }
    }
}

/** Tappa, big, bouncing gently at the start (still when animations are off). Decorative for TalkBack. */
@Composable
private fun MascotteGrande(ferma: Boolean) {
    val salto by rememberInfiniteTransition(label = "salto").animateFloat(
        initialValue = 0f,
        targetValue = if (ferma) 0f else -12f,
        animationSpec = infiniteRepeatable(tween(700, easing = FastOutSlowInEasing), RepeatMode.Reverse),
        label = "salto",
    )
    Box(Modifier.fillMaxWidth().padding(vertical = 12.dp), contentAlignment = Alignment.Center) {
        Mascotte(Umore.FESTA, Modifier.size(132.dp).offset { IntOffset(0, if (ferma) 0 else salto.dp.roundToPx()) })
    }
}

@Composable
private fun FumettoTappa(b: Battuta.DiTappa, a: AccessibilitaOnboarding) {
    val ctx = LocalContext.current
    val descrizione = Accessibilita.tappaDice(a, b.testo)
    // One node: «Tappa dice: …», a heading when it is a question; the avatar is decorative. The 112 button stays apart.
    Row(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) {
            contentDescription = descrizione
            if (b.domanda) heading()
        },
        verticalAlignment = Alignment.Top,
    ) {
        Mascotte(b.umore, Modifier.size(44.dp))
        Spacer(Modifier.width(8.dp))
        Surface(
            shape = RoundedCornerShape(topStart = 4.dp, topEnd = 22.dp, bottomEnd = 22.dp, bottomStart = 22.dp),
            color = if (b.chiama112) Colori.RossoTenue else Color.White,
            border = BorderStroke(1.dp, Colori.Bordo),
            modifier = Modifier.weight(1f, fill = false),
        ) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(b.testo, Modifier.clearAndSetSemantics { }, style = MaterialTheme.typography.bodyLarge)
                if (b.chiama112) {
                    Button(
                        onClick = { chiama112(ctx) },
                        colors = ButtonDefaults.buttonColors(containerColor = Colori.Rosso),
                        modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp).semantics { contentDescription = a.chiama112 },
                    ) {
                        Icon(Icons.Filled.Call, contentDescription = null)
                        Spacer(Modifier.width(8.dp))
                        Text(stringResource(R.string.chiama_112), style = MaterialTheme.typography.labelLarge)
                    }
                }
            }
        }
    }
}

/** «…» while Tappa is typing. */
@Composable
private fun StaScrivendo(umore: Umore, a: AccessibilitaOnboarding, ferma: Boolean) {
    val alfa by rememberInfiniteTransition(label = "scrive").animateFloat(
        initialValue = if (ferma) 1f else 0.3f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(350), RepeatMode.Reverse),
        label = "scrive",
    )
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.clearAndSetSemantics { contentDescription = a.scrive }) {
        Mascotte(umore, Modifier.size(44.dp))
        Spacer(Modifier.width(8.dp))
        Surface(
            shape = RoundedCornerShape(topStart = 4.dp, topEnd = 22.dp, bottomEnd = 22.dp, bottomStart = 22.dp),
            color = Color.White,
            border = BorderStroke(1.dp, Colori.Bordo),
        ) {
            Text(
                "…",
                Modifier.padding(horizontal = 20.dp, vertical = 8.dp).alpha(alfa),
                style = MaterialTheme.typography.headlineSmall,
                color = Colori.TestoTenue,
            )
        }
    }
}

@Composable
private fun FumettoPersona(testo: String, a: AccessibilitaOnboarding) {
    val descrizione = Accessibilita.haiRisposto(a, testo)
    Row(
        Modifier.fillMaxWidth().padding(start = 56.dp).clearAndSetSemantics { contentDescription = descrizione },
        horizontalArrangement = Arrangement.End,
    ) {
        Surface(shape = RoundedCornerShape(topStart = 22.dp, topEnd = 4.dp, bottomEnd = 22.dp, bottomStart = 22.dp), color = Colori.Teal) {
            Text(testo, Modifier.padding(horizontal = 16.dp, vertical = 12.dp), style = MaterialTheme.typography.bodyLarge, color = Color.White)
        }
    }
}

/** The answers in the person's words, as the JSON's options: who, illness, region, distance. */
@Composable
private fun SchedaRiepilogo(p: Profilo, o: DatiOnboarding) {
    val righe = listOf(
        p.perChi?.let { o.domanda("perChi").risposte[it] },
        p.malattia ?: o.domanda("malattia").risposte.first(),
        p.regione ?: o.domanda("regione").risposte.first(),
        p.distanza?.let { o.domanda("distanza").risposte[it] },
    ).filterNotNull()
    val descrizione = Accessibilita.riepilogo(o.accessibilita, righe)
    Surface(
        shape = RoundedCornerShape(20.dp),
        color = Colori.TealTenue,
        border = BorderStroke(1.dp, Colori.TealScuro),
        modifier = Modifier.fillMaxWidth().padding(start = 52.dp).clearAndSetSemantics { contentDescription = descrizione },
    ) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            righe.forEach { r ->
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(10.dp).background(Colori.Teal, CircleShape))
                    Spacer(Modifier.width(12.dp))
                    Text(r, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = Colori.TealScuro)
                }
            }
        }
    }
}

/** The big-button area at the bottom: what the person can answer now. */
@Composable
private fun AreaRisposte(c: Copione, o: DatiOnboarding) {
    if (c.attesa == Attesa.NIENTE) return
    val altezzaMassima = (LocalConfiguration.current.screenHeightDp * 0.5f).dp
    // Big fonts (system scale 1.3 or more): one region per row, the two confirm buttons one above the other.
    val scalaCaratteri = LocalDensity.current.fontScale
    val a = o.accessibilita
    Surface(color = Color.White) {
        Column {
            HorizontalDivider(color = Colori.Bordo)
            Column(
                Modifier
                    .fillMaxWidth()
                    .heightIn(max = altezzaMassima)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                when (c.attesa) {
                    Attesa.INIZIAMO -> Principale(o.iniziamo, onClick = c::iniziamo)
                    Attesa.PER_CHI -> o.domanda("perChi").risposte.forEachIndexed { i, r -> Scelta(r) { c.perChi(i) } }
                    Attesa.MALATTIA -> CampoMalattia(o, c)
                    Attesa.CONFERMA -> if (scalaCaratteri >= Accessibilita.SCALA_GRANDE) {
                        Principale(o.confermaSi) { c.conferma(true) }
                        Scelta(o.confermaNo) { c.conferma(false) }
                    } else {
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
                            Principale(o.confermaSi, Modifier.weight(1f)) { c.conferma(true) }
                            Scelta(o.confermaNo, Modifier.weight(1f)) { c.conferma(false) }
                        }
                    }
                    Attesa.REGIONE -> Column(
                        Modifier.semantics { contentDescription = a.regioniAiuto },
                        verticalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        val colonne = Accessibilita.colonneRegioni(scalaCaratteri)
                        Regioni.ELENCO.chunked(colonne).forEach { riga ->
                            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                riga.forEach { r -> Scelta(r, Modifier.weight(1f), compatta = colonne > 1) { c.regione(r) } }
                            }
                        }
                        Scelta(o.domanda("regione").risposte.first()) { c.regione(null) }
                    }
                    Attesa.DISTANZA -> c.opzioniDistanza.forEach { i -> Scelta(o.domanda("distanza").risposte[i]) { c.distanza(i) } }
                    Attesa.INIZIA -> Principale(o.inizia, onClick = c::inizia)
                    Attesa.NIENTE -> Unit
                }
            }
        }
    }
}

@Composable
private fun CampoMalattia(o: DatiOnboarding, c: Copione) {
    val domanda = o.domanda("malattia")
    val a = o.accessibilita
    var testo by rememberSaveable { mutableStateOf("") }
    val invia = {
        c.malattia(testo)
        testo = ""
    }
    Row(verticalAlignment = Alignment.CenterVertically) {
        OutlinedTextField(
            value = testo,
            onValueChange = { testo = it },
            modifier = Modifier.weight(1f),
            // The label names the field; the supporting text is the hint, read by TalkBack as part of the field.
            label = { Text(a.campoMalattia) },
            supportingText = { Text(a.campoAiuto, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue) },
            placeholder = { Text(domanda.aiuto.orEmpty(), style = MaterialTheme.typography.bodyMedium) },
            textStyle = MaterialTheme.typography.bodyLarge,
            shape = RoundedCornerShape(20.dp),
            maxLines = 3,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.None, imeAction = ImeAction.Send),
            keyboardActions = KeyboardActions(onSend = { invia() }),
        )
        Spacer(Modifier.width(8.dp))
        FilledIconButton(onClick = invia, enabled = testo.isNotBlank(), modifier = Modifier.size(56.dp)) {
            Icon(Icons.AutoMirrored.Filled.Send, contentDescription = a.invia)
        }
    }
    Scelta(domanda.risposte.first(), onClick = c::malattiaSaltata)
}

@Composable
private fun Principale(testo: String, modifier: Modifier = Modifier.fillMaxWidth(), onClick: () -> Unit) {
    Button(
        onClick = onClick,
        modifier = modifier.heightIn(min = 58.dp),
        shape = RoundedCornerShape(18.dp),
    ) {
        Text(testo, style = MaterialTheme.typography.labelLarge)
    }
}

@Composable
private fun Scelta(testo: String, modifier: Modifier = Modifier.fillMaxWidth(), compatta: Boolean = false, onClick: () -> Unit) {
    OutlinedButton(
        onClick = onClick,
        modifier = modifier.heightIn(min = if (compatta) 52.dp else 58.dp),
        shape = RoundedCornerShape(16.dp),
        border = BorderStroke(1.5.dp, Colori.TealScuro),
        colors = ButtonDefaults.outlinedButtonColors(containerColor = Color.White, contentColor = Colori.TealScuro),
        contentPadding = PaddingValues(horizontal = if (compatta) 8.dp else 18.dp, vertical = 10.dp),
    ) {
        Text(
            testo,
            style = if (compatta) MaterialTheme.typography.bodyMedium else MaterialTheme.typography.bodyLarge,
            fontWeight = FontWeight.SemiBold,
        )
    }
}
