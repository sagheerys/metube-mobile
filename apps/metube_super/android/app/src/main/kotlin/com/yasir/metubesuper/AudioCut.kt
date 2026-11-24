package com.yasir.metubesuper

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer

/**
 * A clip's sound alone, on the `mt/audio_cut` channel, for the model that
 * hears it: sending the sound instead of the whole video lets a clip many
 * times longer fit under the provider's request limit, and costs a third
 * of the tokens.
 *
 * AAC, the sound of nearly every MP4, is **copied** into an M4A as it is:
 * seconds, nothing re-encoded. Any other sound, or a copy still past the
 * limit, is **compressed** to mono AAC at a low bit rate: the provider
 * hears every sound at 16 kbps whatever it is sent, so nothing it would
 * hear is lost. Both use only the platform's own codecs and muxer.
 */
object AudioCut {
    private val main = Handler(Looper.getMainLooper())

    @Volatile
    private var cancelled = false

    fun register(messenger: BinaryMessenger) {
        val channel = MethodChannel(messenger, "mt/audio_cut")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "cut" -> {
                    val input = call.argument<String>("input")!!
                    val output = call.argument<String>("output")!!
                    val maxBytes = (call.argument<Number>("maxBytes") ?: 0).toLong()
                    val bitRate = call.argument<Int>("bitRate") ?: 32000
                    cancelled = false
                    Thread {
                        val answer = try {
                            cut(input, output, maxBytes, bitRate) { share ->
                                main.post { channel.invokeMethod("progress", share) }
                            }
                        } catch (e: Exception) {
                            mapOf("error" to (e.message ?: e.javaClass.simpleName))
                        }
                        main.post { result.success(answer) }
                    }.start()
                }
                "cancel" -> {
                    cancelled = true
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun cut(
        input: String,
        output: String,
        maxBytes: Long,
        bitRate: Int,
        progress: (Double) -> Unit,
    ): Map<String, Any?> {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(input)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: return mapOf("error" to "no_audio")
            val format = extractor.getTrackFormat(track)
            extractor.selectTrack(track)
            val out = File(output)
            val copyAs = copyTarget(format.getString(MediaFormat.KEY_MIME))
            if (copyAs != null) {
                val copied = File(output.substringBeforeLast('.') + copyAs.second)
                val ok = runCatching { copy(extractor, format, copied, copyAs.first) }.isSuccess
                if (cancelled) return mapOf("error" to "cancelled")
                if (ok && (maxBytes <= 0 || copied.length() <= maxBytes)) {
                    return mapOf("path" to copied.path, "bytes" to copied.length(), "compressed" to false)
                }
                copied.delete()
                extractor.seekTo(0, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            }
            compress(extractor, format, out, bitRate, progress)
            if (cancelled) {
                out.delete()
                return mapOf("error" to "cancelled")
            }
            return mapOf("path" to output, "bytes" to out.length(), "compressed" to true)
        } finally {
            extractor.release()
        }
    }

    /** The AAC samples as they are, into an M4A. */
    /**
     * Where a sound is copied as it is, with no decoding: AAC into an M4A,
     * and Opus into an OGG where the platform can write one (Android 10).
     * Decoding is the slow part: Opus comes in 20 ms frames, each a round
     * trip through the codec service, so 17 minutes took 214 s compressed
     * on the emulator and seconds copied.
     */
    private fun copyTarget(mime: String?): Pair<Int, String>? = when {
        mime == MediaFormat.MIMETYPE_AUDIO_AAC ->
            MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4 to ".m4a"
        mime == MediaFormat.MIMETYPE_AUDIO_OPUS &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q ->
            MediaMuxer.OutputFormat.MUXER_OUTPUT_OGG to ".ogg"
        else -> null
    }

    private fun copy(extractor: MediaExtractor, format: MediaFormat, out: File, container: Int) {
        val muxer = MediaMuxer(out.path, container)
        try {
            val target = muxer.addTrack(format)
            muxer.start()
            val size = if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)
            } else {
                1 shl 20
            }
            val buffer = ByteBuffer.allocate(size)
            val info = MediaCodec.BufferInfo()
            while (!cancelled) {
                info.size = extractor.readSampleData(buffer, 0)
                if (info.size < 0) break
                info.offset = 0
                info.presentationTimeUs = extractor.sampleTime
                info.flags = if (extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) {
                    MediaCodec.BUFFER_FLAG_KEY_FRAME
                } else {
                    0
                }
                muxer.writeSampleData(target, buffer, info)
                extractor.advance()
            }
            muxer.stop()
        } finally {
            muxer.release()
        }
    }

    /** Decoded, mixed down to one channel, and encoded again as AAC. */
    private fun compress(
        extractor: MediaExtractor,
        format: MediaFormat,
        out: File,
        bitRate: Int,
        progress: (Double) -> Unit,
    ) {
        val duration = if (format.containsKey(MediaFormat.KEY_DURATION)) {
            format.getLong(MediaFormat.KEY_DURATION)
        } else {
            0L
        }
        val rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        val decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        decoder.configure(format, null, null, 0)
        val encoded = MediaFormat.createAudioFormat(
            MediaFormat.MIMETYPE_AUDIO_AAC,
            AudioPipe.outRateFor(rate),
            1,
        ).apply {
            setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
            setInteger(MediaFormat.KEY_BIT_RATE, bitRate)
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, 1 shl 16)
        }
        val encoder = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        encoder.configure(encoded, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        val muxer = MediaMuxer(out.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        decoder.start()
        encoder.start()
        try {
            AudioPipe(extractor, decoder, encoder, muxer, rate, duration, progress).run { cancelled }
        } finally {
            runCatching { decoder.stop() }
            runCatching { encoder.stop() }
            decoder.release()
            encoder.release()
            runCatching { muxer.release() }
        }
    }
}
