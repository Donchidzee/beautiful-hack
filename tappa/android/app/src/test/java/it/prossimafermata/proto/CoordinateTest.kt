package it.prossimafermata.proto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The registry put a Milan centre in Umbria (30 November 2026): regional capitals use the city's own point. */
class CoordinateTest {
    @Test fun wrongPointForMilanIsCorrected() {
        val punto = Registro.coordinate("Milano", 42.78235, 12.59836)!!
        val km = Registro.distanza(40.8518, 14.2681, punto.first, punto.second)
        assertTrue("Napoli–Milano is about 650 km, got $km", km in 600..700)
    }

    @Test fun rightPointIsKept() {
        assertEquals(Pair(40.86, 14.25), Registro.coordinate("Napoli", 40.86, 14.25))
    }

    @Test fun otherCitiesKeepTheRegistryPoint() {
        assertEquals(Pair(37.49, 15.07), Registro.coordinate("Catania", 37.49, 15.07))
    }
}
