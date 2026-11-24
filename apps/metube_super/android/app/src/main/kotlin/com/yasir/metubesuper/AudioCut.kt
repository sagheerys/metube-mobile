package com.yasir.metubesuper

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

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
            if (format.getString(MediaFormat.KEY_MIME) == MediaFormat.MIMETYPE_AUDIO_AAC) {
                copy(extractor, format, out)
                if (cancelled) return mapOf("error" to "cancelled")
                if (maxBytes <= 0 || out.length() <= maxBytes) {
                    return mapOf("path" to output, "bytes" to out.length(), "compressed" to false)
                }
                out.delete()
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
    private fun copy(extractor: MediaExtractor, format: MediaFormat, out: File) {
        val muxer = MediaMuxer(out.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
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
        val encoded = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, rate, 1).apply {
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
            Pipe(extractor, decoder, encoder, muxer, rate, duration, progress).run { cancelled }
        } finally {
            runCatching { decoder.stop() }
            runCatching { encoder.stop() }
            decoder.release()
            encoder.release()
            runCatching { muxer.release() }
        }
    }

    /** One pass of samples through decoder, mixer and encoder into the muxer. */
    private class Pipe(
        val extractor: MediaExtractor,
        val decoder: MediaCodec,
        val encoder: MediaCodec,
        val muxer: MediaMuxer,
        val rate: Int,
        val duration: Long,
        val progress: (Double) -> Unit,
    ) {
        private val info = MediaCodec.BufferInfo()
        private var channels = decoder.inputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        private var pcm = ShortArray(0)
        private var pcmLength = 0
        private var written = 0L
        private var track = -1
        private var readDone = false
        private var decodeDone = false
        private var endSent = false
        private var lastShare = -1.0

        fun run(stop: () -> Boolean) {
            var encodeDone = false
            while (!encodeDone && !stop()) {
                if (!readDone) feedDecoder()
                if (!decodeDone) drainDecoder()
                feedEncoder()
                encodeDone = drainEncoder()
            }
            if (track >= 0) muxer.stop()
        }

        private fun feedDecoder() {
            val i = decoder.dequeueInputBuffer(TIMEOUT)
            if (i < 0) return
            val size = extractor.readSampleData(decoder.getInputBuffer(i)!!, 0)
            if (size < 0) {
                decoder.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                readDone = true
            } else {
                decoder.queueInputBuffer(i, 0, size, extractor.sampleTime, 0)
                if (duration > 0) {
                    val share = extractor.sampleTime.toDouble() / duration
                    if (share - lastShare >= 0.02) {
                        lastShare = share
                        progress(share.coerceIn(0.0, 1.0))
                    }
                }
                extractor.advance()
            }
        }

        private fun drainDecoder() {
            val i = decoder.dequeueOutputBuffer(info, TIMEOUT)
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                channels = decoder.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                return
            }
            if (i < 0) return
            val shorts = decoder.getOutputBuffer(i)!!.order(ByteOrder.nativeOrder()).asShortBuffer()
            val frames = info.size / 2 / channels
            if (pcm.size < pcmLength + frames) pcm = pcm.copyOf(pcmLength + frames + 4096)
            for (f in 0 until frames) {
                var sum = 0
                for (c in 0 until channels) sum += shorts.get(f * channels + c)
                pcm[pcmLength + f] = (sum / channels).toShort()
            }
            pcmLength += frames
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) decodeDone = true
            decoder.releaseOutputBuffer(i, false)
        }

        private fun feedEncoder() {
            if (endSent || pcmLength == 0 && !decodeDone) return
            val i = encoder.dequeueInputBuffer(TIMEOUT)
            if (i < 0) return
            val buffer = encoder.getInputBuffer(i)!!.order(ByteOrder.nativeOrder())
            val frames = minOf(pcmLength, buffer.capacity() / 2)
            buffer.asShortBuffer().put(pcm, 0, frames)
            System.arraycopy(pcm, frames, pcm, 0, pcmLength - frames)
            pcmLength -= frames
            val time = written * 1_000_000L / rate
            written += frames
            val last = decodeDone && pcmLength == 0
            val flags = if (last) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0
            if (last) endSent = true
            encoder.queueInputBuffer(i, 0, frames * 2, time, flags)
        }

        /** True once the encoder's last sample is in the muxer. */
        private fun drainEncoder(): Boolean {
            val i = encoder.dequeueOutputBuffer(info, TIMEOUT)
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = muxer.addTrack(encoder.outputFormat)
                muxer.start()
                return false
            }
            if (i < 0) return false
            val done = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0 && info.size > 0 && track >= 0) {
                muxer.writeSampleData(track, encoder.getOutputBuffer(i)!!, info)
            }
            encoder.releaseOutputBuffer(i, false)
            return done
        }

        companion object {
            const val TIMEOUT = 10_000L
        }
    }
}
