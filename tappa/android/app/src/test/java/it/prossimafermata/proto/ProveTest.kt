package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.Parameterized
import java.io.File

/** The shared file itself, the one the app packages (path set in app/build.gradle.kts). */
object Condivisi {
    val contenuti: Contenuti by lazy {
        val percorso = System.getProperty("contenuti.json") ?: error("system property contenuti.json not set")
        Contenuti.da(File(percorso).readText())
    }
    val instradatore: Instradatore by lazy { Instradatore(contenuti) }
}

/**
 * Every test question of contenuti.json («prove») through the Kotlin routing: the same cases
 * prototipo/shared/test/contenuti.test.js checks in Node, one JUnit case each.
 */
@RunWith(Parameterized::class)
class ProveTest(private val domanda: String, private val atteso: String) {

    @Test
    fun `reaches the expected answer`() {
        assertEquals(domanda, atteso, Condivisi.instradatore.rispondi(domanda).id)
    }

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0} -> {1}")
        fun prove(): List<Array<Any>> = Condivisi.contenuti.prove.map { arrayOf<Any>(it.domanda, it.atteso) }
    }
}
