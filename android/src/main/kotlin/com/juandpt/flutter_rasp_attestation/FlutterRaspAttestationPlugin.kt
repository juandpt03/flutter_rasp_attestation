package com.juandpt.flutter_rasp_attestation

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class FlutterRaspAttestationPlugin : FlutterPlugin, FlutterRaspAttestationHostApi {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var executor: ExecutorService? = null
    private var attestor: PlayIntegrityAttestor? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val worker = Executors.newSingleThreadExecutor { runnable ->
            Thread(runnable, "flutter-rasp-attestation").apply { isDaemon = true }
        }
        executor = worker
        attestor = PlayIntegrityAttestor(binding.applicationContext, worker)
        FlutterRaspAttestationHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        FlutterRaspAttestationHostApi.setUp(binding.binaryMessenger, null)
        attestor = null
        executor?.shutdown()
        executor = null
    }

    override fun attest(
        request: AttestRequestMessage,
        callback: (Result<AttestResultMessage>) -> Unit,
    ) {
        val current = attestor
        if (current == null) {
            callback(Result.failure(FlutterError("not-attached", "Plugin is not attached to an engine")))
            return
        }
        current.attest(
            request.challenge,
            request.requestData,
            request.androidCloudProjectNumber,
        ) { result -> mainHandler.post { callback(Result.success(result)) } }
    }

    override fun prepare(androidCloudProjectNumber: Long?, callback: (Result<Unit>) -> Unit) {
        val current = attestor
        if (current == null) {
            callback(Result.success(Unit))
            return
        }
        current.prepare(androidCloudProjectNumber) {
            mainHandler.post { callback(Result.success(Unit)) }
        }
    }

    override fun resetKey(callback: (Result<Unit>) -> Unit) {
        callback(Result.success(Unit))
    }
}
