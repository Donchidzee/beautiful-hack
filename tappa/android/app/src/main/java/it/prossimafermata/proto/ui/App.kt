package it.prossimafermata.proto.ui

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.Place
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.text.withStyle
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import it.prossimafermata.proto.Fonte
import it.prossimafermata.proto.ProtoViewModel
import it.prossimafermata.proto.R
import it.prossimafermata.proto.Schermata
import it.prossimafermata.proto.SitoStudio

/** The onboarding on first launch; then three tabs, and under both the same footer: Tappa is not a doctor, and the 112. */
@Composable
fun App(vm: ProtoViewModel) {
    val onboarding = vm.contenuti.onboarding
    if (vm.mostraOnboarding && onboarding != null) {
        key(vm.onboardingVolta) { OnboardingSchermata(vm, onboarding) }
        return
    }
    Scaffold(
        containerColor = MaterialTheme.colorScheme.background,
        bottomBar = {
            Column {
                Avvertenza(vm.contenuti.avvertenza)
                NavigationBar(containerColor = Color.White, tonalElevation = 0.dp) {
                    for (s in Schermata.entries) {
                        if (s == Schermata.STUDI && vm.contenuti.mappa == null) continue
                        val icona = when (s) {
                            Schermata.CURA -> R.drawable.ic_tab_cura
                            Schermata.CHAT -> R.drawable.ic_tab_chat
                            Schermata.STUDI -> R.drawable.ic_tab_studi
                        }
                        val nome = when (s) {
                            Schermata.CURA -> stringResource(R.string.tab_cura)
                            Schermata.CHAT -> stringResource(R.string.tab_chat)
                            Schermata.STUDI -> vm.contenuti.mappa?.tab.orEmpty()
                        }
                        NavigationBarItem(
                            selected = vm.schermata == s,
                            onClick = { vm.schermata = s },
                            icon = { Icon(painterResource(icona), contentDescription = null) },
                            label = { Text(nome, fontSize = 16.sp) },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = Colori.TealScuro,
                                selectedTextColor = Colori.TealScuro,
                                indicatorColor = Colori.TealTenue,
                                unselectedIconColor = Colori.TestoTenue,
                                unselectedTextColor = Colori.TestoTenue,
                            ),
                        )
                    }
                }
            }
        },
    ) { spazi ->
        val contenuto = Modifier.padding(spazi).consumeWindowInsets(spazi)
        when (vm.schermata) {
            Schermata.CURA -> LaTuaCura(vm, contenuto)
            Schermata.CHAT -> Chat(vm, contenuto.imePadding())
            Schermata.STUDI -> vm.contenuti.mappa?.let { StudiSchermata(vm, it, contenuto.imePadding()) }
        }
    }
}

/** The `avvertenza` with «Chiama il 112», always visible. */
@Composable
private fun Avvertenza(testo: String) {
    val ctx = LocalContext.current
    Surface(color = Colori.Avviso) {
        Column {
            HorizontalDivider(color = Colori.Bordo)
            Row(
                Modifier.fillMaxWidth().padding(start = 16.dp, end = 12.dp, top = 10.dp, bottom = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(testo, Modifier.weight(1f), style = MaterialTheme.typography.bodySmall, color = Colori.Inchiostro)
                Spacer(Modifier.width(10.dp))
                Button(
                    onClick = { chiama112(ctx) },
                    colors = ButtonDefaults.buttonColors(containerColor = Colori.Rosso),
                    contentPadding = PaddingValues(horizontal = 14.dp),
                    modifier = Modifier.heightIn(min = 48.dp),
                ) {
                    Icon(Icons.Filled.Call, contentDescription = null, modifier = Modifier.size(20.dp))
                    Spacer(Modifier.width(6.dp))
                    Text(stringResource(R.string.chiama_112), fontSize = 16.sp)
                }
            }
        }
    }
}

/**
 * «Fonte: …» in small text; the whole line (at least 48 dp tall) opens the official page in the browser, so the target
 * is not only the few letters of the link.
 */
@Composable
fun FonteLink(fonte: Fonte, modifier: Modifier = Modifier) {
    val ctx = LocalContext.current
    val etichetta = stringResource(R.string.fonte)
    val testo = buildAnnotatedString {
        append("$etichetta ")
        withStyle(SpanStyle(color = Colori.TealScuro, textDecoration = TextDecoration.Underline)) { append(fonte.nome) }
    }
    Box(
        modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clickable(role = Role.Button) { apriLink(ctx, fonte.url) },
        contentAlignment = Alignment.CenterStart,
    ) {
        Text(testo, style = MaterialTheme.typography.bodySmall, color = Colori.TestoTenue)
    }
}

/** «Fonte: …» as plain text: the name of the official registry, not a link (no links to trials or third parties). */
@Composable
fun FonteTesto(fonte: Fonte, modifier: Modifier = Modifier) {
    Text(
        "${stringResource(R.string.fonte)} ${fonte.nome}",
        modifier.fillMaxWidth().padding(vertical = 4.dp),
        style = MaterialTheme.typography.bodySmall,
        color = Colori.TestoTenue,
    )
}

/** One open study's site: city, country, distance and code. A row to read, not a link: Tappa opens no study's page. */
@Composable
fun SitoLink(sito: SitoStudio) {
    val distanza = sito.km?.let { if (it < 10) stringResource(R.string.sito_zona) else stringResource(R.string.sito_km, it) }
    Surface(
        shape = RoundedCornerShape(14.dp),
        color = Color.White,
        border = BorderStroke(1.dp, Colori.Bordo),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Row(Modifier.padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Place, contentDescription = null, tint = Colori.Teal, modifier = Modifier.size(26.dp))
            Spacer(Modifier.width(10.dp))
            Column {
                Text("${sito.citta}, ${sito.paese}", style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                Text(
                    listOfNotNull(distanza, sito.nct).joinToString(" · "),
                    style = MaterialTheme.typography.bodySmall,
                    color = Colori.TealScuro,
                )
            }
        }
    }
}

/** The dialer with 112 already typed: the person still decides to call. */
fun chiama112(ctx: Context) = avvia(ctx, Intent(Intent.ACTION_DIAL, Uri.parse("tel:112")))

fun apriLink(ctx: Context, url: String) = avvia(ctx, Intent(Intent.ACTION_VIEW, Uri.parse(url)))

private fun avvia(ctx: Context, intent: Intent) {
    try {
        ctx.startActivity(intent)
    } catch (_: ActivityNotFoundException) {
        // No dialer or browser (a tablet, a test device): nothing to open.
    }
}
