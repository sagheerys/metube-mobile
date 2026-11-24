package com.yasir.metubesuper

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Hearing a clip on the phone itself, on the `mt/speech` channel: its
 * sound decoded to 16 kHz samples, then the speech model over them, the
 * sound never leaving the phone. The models are files the app fetched;
 * the engine is the library in [SpeechNative].
 *
 * One hearing at a time: the model takes four cores and a few hundred
 * megabytes while it works.
 */
object PhoneSpeech {
    private val main = Handler(Looper.getMainLooper())

    @Volatile
    private var cancelled = false

    @Volatile
    private var busy = false

    fun register(messenger: BinaryMessenger) {
        val channel = MethodChannel(messenger, "mt/speech")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "supported" -> result.success(SpeechNative.load())
                "hear" -> {
                    if (busy) {
                        result.success(mapOf("error" to "busy"))
                        return@setMethodCallHandler
                    }
                    busy = true
                    cancelled = false
                    val input = call.argument<String>("input")!!
                    val pcm = File(call.argument<String>("pcm")!!)
                    val model = call.argument<String>("model")!!
                    val vad = call.argument<String>("vad")!!
                    val language = call.argument<String>("language") ?: "en"
                    fun send(stage: String, share: Double) = main.post {
                        channel.invokeMethod("progress", mapOf("stage" to stage, "share" to share))
                    }
                    Thread {
                        val answer = try {
                            hear(input, pcm, model, vad, language, ::send)
                        } catch (e: Exception) {
                            mapOf("error" to (e.message ?: e.javaClass.simpleName))
                        } finally {
                            pcm.delete()
                            busy = false
                        }
                        main.post { result.success(answer) }
                    }.start()
                }
                "cancel" -> {
                    cancelled = true
                    if (busy && SpeechNative.load()) SpeechNative.stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hear(
        input: String,
        pcm: File,
        model: String,
        vad: String,
        language: String,
        send: (String, Double) -> Unit,
    ): Map<String, Any?> {
        if (!SpeechNative.load()) return mapOf("error" to "engine")
        SpeechNative.reset()
        if (cancelled) return mapOf("error" to "cancelled")
        val sound = PcmReader(input, pcm) { send("read", it) }.run { cancelled }
        if (cancelled) return mapOf("error" to "cancelled")
        if (!sound) return mapOf("error" to "no_audio")
        val listener = object : SpeechNative.Listener {
            override fun onProgress(percent: Int) = send("hear", percent / 100.0)
        }
        val bytes = SpeechNative.hear(model, vad, pcm.path, language, SpeechNative.threads(), listener)
        val text = String(bytes, Charsets.UTF_8)
        if (text.startsWith("error:")) return mapOf("error" to text.removePrefix("error:"))
        return mapOf("json" to text, "seconds" to pcm.length() / 2.0 / PcmReader.RATE)
    }
}
