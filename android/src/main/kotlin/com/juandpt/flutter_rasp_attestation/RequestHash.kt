package com.juandpt.flutter_rasp_attestation

import java.security.MessageDigest
import kotlin.io.encoding.Base64

/** Binding shared with iOS and the backend: SHA-256(challenge || requestData). */
internal object RequestHash {
    private val base64Url = Base64.UrlSafe.withPadding(Base64.PaddingOption.ABSENT)

    fun digest(challenge: ByteArray, requestData: ByteArray?): ByteArray {
        val sha256 = MessageDigest.getInstance("SHA-256")
        sha256.update(challenge)
        requestData?.let { sha256.update(it) }
        return sha256.digest()
    }

    /** Play Integrity takes `requestHash` as a string: base64url without padding (43 chars). */
    fun encode(challenge: ByteArray, requestData: ByteArray?): String =
        base64Url.encode(digest(challenge, requestData))
}
