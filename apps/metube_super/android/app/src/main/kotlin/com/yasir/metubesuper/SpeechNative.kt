package com.yasir.metubesuper

import java.io.File

/**
 * The speech engine's library (android/whisper), loaded once. Two builds
 * of it ship: one using the dot-product and half-precision instructions
 * of ARMv8.2 phones, about twice as fast on the model's sums, and a plain
 * ARMv8 one for older processors, where the first would stop at its first
 * unknown instruction.
 */
object SpeechNative {
    interface Listener {
        fun onProgress(percent: Int)
    }

    @JvmStatic
    external fun hear(
        model: String,
        vad: String,
        pcm: String,
        language: String,
        threads: Int,
        listener: Listener,
    ): ByteArray

    @JvmStatic
    external fun stop()

    @JvmStatic
    external fun reset()

    private var loaded: Boolean? = null

    /** Whether this phone runs the engine: its library is built for
     *  64-bit ARM alone, so elsewhere it is not found. */
    @Synchronized
    fun load(): Boolean {
        loaded?.let { return it }
        val ok = try {
            System.loadLibrary(if (hasV82()) "mt_whisper_v82" else "mt_whisper")
            true
        } catch (e: UnsatisfiedLinkError) {
            false
        }
        loaded = ok
        return ok
    }

    /** Every core lists the instructions: a phone mixing cores runs a
     *  thread on any of them. */
    private fun hasV82(): Boolean = try {
        val lines = File("/proc/cpuinfo").readLines().filter { it.startsWith("Features") }
        lines.isNotEmpty() && lines.all { line ->
            val features = line.substringAfter(':').trim().split(Regex("\\s+")).toSet()
            "asimddp" in features && "fphp" in features && "asimdhp" in features
        }
    } catch (e: Exception) {
        false
    }

    /** Four threads: measured on a Galaxy S22, more gained nothing and
     *  heated the phone. */
    fun threads(): Int = minOf(4, Runtime.getRuntime().availableProcessors()).coerceAtLeast(1)
}
