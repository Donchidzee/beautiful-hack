package it.prossimafermata.proto

import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import it.prossimafermata.proto.ui.App
import it.prossimafermata.proto.ui.TemaProssimaFermata

class MainActivity : ComponentActivity() {
    private val vm: ProtoViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        // Light screens with dark system icons, even when the phone is in dark mode.
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.light(Color.TRANSPARENT, Color.TRANSPARENT),
        )
        super.onCreate(savedInstanceState)
        LiveUpdate.preparaCanale(this)
        if (savedInstanceState == null) eseguiExtra(intent)
        setContent {
            // The app follows the system font scale (up to 2.0 and beyond). «Testo grande» (off for now) may only
            // raise the minimum to 1.3, never fix or lower the size the person chose in the system settings.
            val densita = LocalDensity.current
            val scala = if (vm.testoGrande) maxOf(densita.fontScale, 1.3f) else densita.fontScale
            CompositionLocalProvider(LocalDensity provides Density(densita.density, scala)) {
                TemaProssimaFermata { App(vm) }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        eseguiExtra(intent)
    }

    /**
     * Launch extras for demos and checks from the terminal (README.md), for example
     * `adb shell am start -n it.prossimafermata.proto/.MainActivity --ez avvia true`.
     */
    private fun eseguiExtra(intent: Intent) {
        val e = intent.extras ?: return
        if (e.getBoolean("a11yDump")) registraAccessibilita(e.getInt("a11yDopo", 3))
        val demo = e.getString("onboardingDemo")
        val onboarding = vm.contenuti.onboarding
        if (demo != null && onboarding != null) vm.rifaiOnboarding(Onboarding.demo(demo, onboarding))
        else if (e.getBoolean("rifaiOnboarding")) vm.rifaiOnboarding()
        if (e.getBoolean("ricomincia")) vm.ricomincia()
        if (e.containsKey("passo")) vm.vaiAlPasso(e.getInt("passo"))
        if (e.getBoolean("avvia")) vm.avvisami(true)
        if (e.getBoolean("ferma")) vm.avvisami(false)
        if (e.getBoolean("avanza")) vm.passoSuccessivo()
        val dopo = e.getInt("avanzaDopo", 0)
        if (dopo > 0) Handler(Looper.getMainLooper()).postDelayed({ vm.passoSuccessivo() }, dopo * 1000L)
        when (e.getString("schermata")) {
            "chat" -> vm.schermata = Schermata.CHAT
            "cura" -> vm.schermata = Schermata.CURA
        }
        if (e.getBoolean("intanto")) {
            vm.schermata = Schermata.CURA
            vm.intantoAperto = true
        }
        // `--ez guidaWidget true`: the home with «Tappa sulla tua Home» open (demo and checks).
        if (e.getBoolean("guidaWidget")) {
            vm.schermata = Schermata.CURA
            vm.guidaWidgetAperta = true
        }
        if (e.getBoolean("dettagli")) {
            vm.schermata = Schermata.CURA
            vm.dettagliAperti = true
        }
        e.getString("domanda")?.let {
            vm.schermata = Schermata.CHAT
            vm.chiedi(it)
        }
        // `--es profiloMalattia "tumore dell'ampolla di Vater"`: a demo profile (Lazio, within 300 km) on the home.
        e.getString("profiloMalattia")?.let {
            vm.concludiOnboarding(Profilo(malattia = it, regione = "Lazio", distanza = 1))
            vm.schermata = Schermata.CURA
        }
        // `--es cercaMappa "sclerosi multipla"`: the trial map on that illness (a demo profile if there is none yet).
        e.getString("cercaMappa")?.let {
            if (vm.profilo == null) vm.concludiOnboarding(Profilo(malattia = it))
            vm.apriMappa(it)
        }
    }

    /**
     * Debug builds only: after [secondi], logs every accessibility node of the screen (text, description, state,
     * heading, click label) under the tag «A11y», the evidence uiautomator cannot show (it has no heading or state).
     * Compose updates these nodes only while an accessibility client is connected: run `adb shell uiautomator events`
     * at the same time.
     */
    private fun registraAccessibilita(secondi: Int) {
        if (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE == 0) return
        Handler(Looper.getMainLooper()).postDelayed({
            val provider = window.decorView.findViewById<android.view.ViewGroup>(android.R.id.content)
                .let { trovaProvider(it) } ?: return@postDelayed
            // Asking for the host first refreshes Compose's node cache, as uiautomator does.
            provider.createAccessibilityNodeInfo(android.view.accessibility.AccessibilityNodeProvider.HOST_VIEW_ID)
            for (id in 0..5_000) {
                val n = provider.createAccessibilityNodeInfo(id) ?: continue
                val testo = n.text?.toString().orEmpty()
                val descrizione = n.contentDescription?.toString().orEmpty()
                val stato = n.stateDescription?.toString().orEmpty()
                val azioni = n.actionList.filter { it.label != null }.joinToString { "${it.id}:${it.label}" }
                if (testo.isEmpty() && descrizione.isEmpty() && stato.isEmpty() && !n.isHeading && azioni.isEmpty()) continue
                android.util.Log.i("A11y", "id=$id heading=${n.isHeading} text=«$testo» desc=«$descrizione» state=«$stato» " +
                    "clickable=${n.isClickable} hint=«${n.hintText ?: ""}» labels=[$azioni]")
            }
        }, secondi * 1000L)
    }

    private fun trovaProvider(v: android.view.View): android.view.accessibility.AccessibilityNodeProvider? {
        v.accessibilityNodeProvider?.let { return it }
        if (v is android.view.ViewGroup) for (i in 0 until v.childCount) trovaProvider(v.getChildAt(i))?.let { return it }
        return null
    }
}
