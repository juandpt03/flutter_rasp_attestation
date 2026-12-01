package com.juandpt.flutter_rasp_attestation

import kotlin.test.Test
import kotlin.test.assertEquals

class IntegrityErrorsTest {

    @Test
    fun `missing or outdated Play components are unavailable`() {
        listOf(-1, -2, -6, -9, -14, -15).forEach {
            assertEquals(AttestationStatus.UNAVAILABLE, IntegrityErrors.status(it), "code $it")
        }
    }

    @Test
    fun `throttling is rate limited`() {
        assertEquals(AttestationStatus.RATE_LIMITED, IntegrityErrors.status(-8))
    }

    @Test
    fun `everything else fails`() {
        listOf(-3, -5, -7, -12, -16, -17, -18, -19, -100, -999).forEach {
            assertEquals(AttestationStatus.FAILED, IntegrityErrors.status(it), "code $it")
        }
    }

    @Test
    fun `names known codes and falls back to the number`() {
        assertEquals("PLAY_SERVICES_NOT_FOUND", IntegrityErrors.name(-6))
        assertEquals("INTEGRITY_TOKEN_PROVIDER_INVALID", IntegrityErrors.name(-19))
        assertEquals("-999", IntegrityErrors.name(-999))
    }
}
