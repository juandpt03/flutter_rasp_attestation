package com.juandpt.flutter_rasp_attestation

import com.google.android.play.core.integrity.model.StandardIntegrityErrorCode as Code

internal object AttestationStatus {
    const val OK = "ok"
    const val UNSUPPORTED = "unsupported"
    const val UNAVAILABLE = "unavailable"
    const val RATE_LIMITED = "rateLimited"
    const val FAILED = "failed"
}

/** Maps StandardIntegrityErrorCode values to the status contract shared with Dart. */
internal object IntegrityErrors {
    const val MISSING_CLOUD_PROJECT_NUMBER = "MISSING_CLOUD_PROJECT_NUMBER"

    private val names = mapOf(
        Code.API_NOT_AVAILABLE to "API_NOT_AVAILABLE",
        Code.PLAY_STORE_NOT_FOUND to "PLAY_STORE_NOT_FOUND",
        Code.NETWORK_ERROR to "NETWORK_ERROR",
        Code.APP_NOT_INSTALLED to "APP_NOT_INSTALLED",
        Code.PLAY_SERVICES_NOT_FOUND to "PLAY_SERVICES_NOT_FOUND",
        Code.APP_UID_MISMATCH to "APP_UID_MISMATCH",
        Code.TOO_MANY_REQUESTS to "TOO_MANY_REQUESTS",
        Code.CANNOT_BIND_TO_SERVICE to "CANNOT_BIND_TO_SERVICE",
        Code.GOOGLE_SERVER_UNAVAILABLE to "GOOGLE_SERVER_UNAVAILABLE",
        Code.PLAY_STORE_VERSION_OUTDATED to "PLAY_STORE_VERSION_OUTDATED",
        Code.PLAY_SERVICES_VERSION_OUTDATED to "PLAY_SERVICES_VERSION_OUTDATED",
        Code.CLOUD_PROJECT_NUMBER_IS_INVALID to "CLOUD_PROJECT_NUMBER_IS_INVALID",
        Code.REQUEST_HASH_TOO_LONG to "REQUEST_HASH_TOO_LONG",
        Code.CLIENT_TRANSIENT_ERROR to "CLIENT_TRANSIENT_ERROR",
        Code.INTEGRITY_TOKEN_PROVIDER_INVALID to "INTEGRITY_TOKEN_PROVIDER_INVALID",
        Code.INTERNAL_ERROR to "INTERNAL_ERROR",
    )

    private val unavailable = setOf(
        Code.API_NOT_AVAILABLE,
        Code.PLAY_STORE_NOT_FOUND,
        Code.PLAY_SERVICES_NOT_FOUND,
        Code.CANNOT_BIND_TO_SERVICE,
        Code.PLAY_STORE_VERSION_OUTDATED,
        Code.PLAY_SERVICES_VERSION_OUTDATED,
    )

    fun status(code: Int): String = when (code) {
        in unavailable -> AttestationStatus.UNAVAILABLE
        Code.TOO_MANY_REQUESTS -> AttestationStatus.RATE_LIMITED
        else -> AttestationStatus.FAILED
    }

    fun name(code: Int): String = names[code] ?: code.toString()
}
