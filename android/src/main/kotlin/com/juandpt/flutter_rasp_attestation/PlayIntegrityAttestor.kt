package com.juandpt.flutter_rasp_attestation

import android.content.Context
import com.google.android.gms.tasks.Task
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityException
import com.google.android.play.core.integrity.StandardIntegrityManager
import com.google.android.play.core.integrity.StandardIntegrityManager.PrepareIntegrityTokenRequest
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenProvider
import com.google.android.play.core.integrity.StandardIntegrityManager.StandardIntegrityTokenRequest
import com.google.android.play.core.integrity.model.StandardIntegrityErrorCode
import java.util.concurrent.Executor

internal class PlayIntegrityAttestor(context: Context, private val executor: Executor) {

    private val appContext = context.applicationContext
    private val manager: StandardIntegrityManager by lazy {
        IntegrityManagerFactory.createStandard(appContext)
    }
    private val lock = Any()
    private var providerTask: Task<StandardIntegrityTokenProvider>? = null
    private var providerProject: Long? = null

    fun prepare(cloudProjectNumber: Long?, done: () -> Unit) {
        if (cloudProjectNumber == null) {
            done()
            return
        }
        try {
            provider(cloudProjectNumber, refresh = false)
                .addOnCompleteListener(executor) { done() }
        } catch (_: Exception) {
            done()
        }
    }

    fun attest(
        challenge: ByteArray,
        requestData: ByteArray?,
        cloudProjectNumber: Long?,
        done: (AttestResultMessage) -> Unit,
    ) {
        if (cloudProjectNumber == null) {
            done(
                result(
                    AttestationStatus.UNSUPPORTED,
                    errorCode = IntegrityErrors.MISSING_CLOUD_PROJECT_NUMBER,
                ),
            )
            return
        }
        executor.execute {
            val requestHash = RequestHash.encode(challenge, requestData)
            request(cloudProjectNumber, requestHash, retried = false, done)
        }
    }

    private fun request(
        cloudProjectNumber: Long,
        requestHash: String,
        retried: Boolean,
        done: (AttestResultMessage) -> Unit,
    ) {
        val token = try {
            provider(cloudProjectNumber, refresh = retried).onSuccessTask(executor) { provider ->
                provider.request(
                    StandardIntegrityTokenRequest.builder().setRequestHash(requestHash).build(),
                )
            }
        } catch (error: Exception) {
            done(failure(error))
            return
        }
        token.addOnCompleteListener(executor) { task ->
            if (task.isSuccessful) {
                done(result(AttestationStatus.OK, token = task.result.token()))
                return@addOnCompleteListener
            }
            val error = task.exception
            val providerExpired = error is StandardIntegrityException &&
                error.errorCode == StandardIntegrityErrorCode.INTEGRITY_TOKEN_PROVIDER_INVALID
            if (providerExpired && !retried) {
                request(cloudProjectNumber, requestHash, retried = true, done)
            } else {
                done(failure(error))
            }
        }
    }

    private fun provider(
        cloudProjectNumber: Long,
        refresh: Boolean,
    ): Task<StandardIntegrityTokenProvider> = synchronized(lock) {
        val current = providerTask
        if (!refresh && current != null && isReusable(current, cloudProjectNumber)) return current
        val task = manager.prepareIntegrityToken(
            PrepareIntegrityTokenRequest.builder()
                .setCloudProjectNumber(cloudProjectNumber)
                .build(),
        )
        providerTask = task
        providerProject = cloudProjectNumber
        task
    }

    private fun isReusable(
        task: Task<StandardIntegrityTokenProvider>,
        cloudProjectNumber: Long,
    ): Boolean = providerProject == cloudProjectNumber && !(task.isComplete && !task.isSuccessful)

    private fun failure(error: Exception?): AttestResultMessage {
        if (error is StandardIntegrityException) {
            return result(
                IntegrityErrors.status(error.errorCode),
                errorCode = IntegrityErrors.name(error.errorCode),
            )
        }
        return result(
            AttestationStatus.FAILED,
            errorCode = error?.javaClass?.simpleName ?: "UNKNOWN",
        )
    }

    private fun result(
        status: String,
        token: String? = null,
        errorCode: String? = null,
    ) = AttestResultMessage(
        status = status,
        platform = PLATFORM,
        token = token,
        isFirstAttestation = false,
        errorCode = errorCode,
    )

    private companion object {
        const val PLATFORM = "playIntegrity"
    }
}
