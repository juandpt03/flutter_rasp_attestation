package com.juandpt.flutter_rasp_attestation

import kotlin.test.Test
import kotlin.test.assertEquals

class RequestHashTest {

    private val challenge = ByteArray(32) { it.toByte() }

    @Test
    fun `hashes the challenge alone when there is no request data`() {
        assertEquals("Yw3NKWbEM2aRElRIu7JbT_QSpJxzLbLIq8G4WBvXEN0", RequestHash.encode(challenge, null))
    }

    @Test
    fun `hashes challenge followed by request data`() {
        assertEquals(
            "4wHDczMFy5ghAKjERGdSTUTokuT-L1kpbjjHi9-UC0c",
            RequestHash.encode(challenge, "hello".toByteArray()),
        )
    }

    @Test
    fun `empty request data equals no request data`() {
        assertEquals(RequestHash.encode(challenge, null), RequestHash.encode(challenge, ByteArray(0)))
    }
}
