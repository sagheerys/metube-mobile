package com.yasir.metubesuper

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteOrder

/**
 * A clip's sound decoded with the platform's own codecs into what the
 * speech model takes: 16 kHz, one channel, 16-bit little-endian samples,
 * written to [output] with no header.
 *
 * The rate is read from the decoder's output, not the track: HE-AAC's
 * decoder puts out twice the rate its track declares, and taking the
 * track's would stretch every time by two.
 */
internal class PcmReader(
    private val input: String,
    private val output: File,
    private val progress: (Double) -> Unit,
) {
    /** False when the file has no sound track. */
    fun run(stop: () -> Boolean): Boolean {
        val extractor = MediaExtractor()
        var decoder: MediaCodec? = null
        try {
            extractor.setDataSource(input)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: return false
            val format = extractor.getTrackFormat(track)
            extractor.selectTrack(track)
            val duration = if (format.containsKey(MediaFormat.KEY_DURATION))
                format.getLong(MediaFormat.KEY_DURATION) else 0L
            val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            decoder = codec
            codec.configure(format, null, null, 0)
            codec.start()
            BufferedOutputStream(FileOutputStream(output), 1 shl 16).use { out ->
                Pass(extractor, codec, format, duration, out).run(stop)
            }
            return true
        } finally {
            try {
                decoder?.stop()
            } catch (e: IllegalStateException) {
                // Stopped by an error already; released below.
            }
            decoder?.release()
            extractor.release()
        }
    }

    private inner class Pass(
        val extractor: MediaExtractor,
        val decoder: MediaCodec,
        format: MediaFormat,
        val duration: Long,
        val out: BufferedOutputStream,
    ) {
        private val info = MediaCodec.BufferInfo()
        private var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        private var step = format.getInteger(MediaFormat.KEY_SAMPLE_RATE) / RATE.toDouble()
        private var read = ShortArray(0)
        private val bytes = ByteArray(1 shl 16)
        private var filled = 0
        private var sum = 0L
        private var count = 0
        private var position = 0.0
        private var last = 0
        private var readDone = false
        private var lastShare = -1.0

        fun run(stop: () -> Boolean) {
            var decodeDone = false
            while (!decodeDone && !stop()) {
                val fed = !readDone && feed()
                val drained = drain()
                decodeDone = drained == AudioPipe.DONE
                if (!fed && drained == AudioPipe.IDLE) Thread.sleep(2)
            }
            flush()
        }

        private fun feed(): Boolean {
            var moved = false
            while (!readDone) {
                val i = decoder.dequeueInputBuffer(0)
                if (i < 0) break
                moved = true
                val size = extractor.readSampleData(decoder.getInputBuffer(i)!!, 0)
                if (size < 0) {
                    decoder.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    readDone = true
                } else {
                    decoder.queueInputBuffer(i, 0, size, extractor.sampleTime, 0)
                    report(extractor.sampleTime)
                    extractor.advance()
                }
            }
            return moved
        }

        private fun report(time: Long) {
            if (duration <= 0) return
            val share = time.toDouble() / duration
            if (share - lastShare >= 0.02) {
                lastShare = share
                progress(share.coerceIn(0.0, 1.0))
            }
        }

        private fun drain(): Int {
            var state = AudioPipe.IDLE
            while (true) {
                val i = decoder.dequeueOutputBuffer(info, 0)
                if (i == MediaCodec.INFO_TRY_AGAIN_LATER) return state
                state = AudioPipe.MOVED
                if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val f = decoder.outputFormat
                    channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    step = f.getInteger(MediaFormat.KEY_SAMPLE_RATE) / RATE.toDouble()
                    continue
                }
                if (i < 0) continue
                val samples = info.size / 2
                if (read.size < samples) read = ShortArray(samples)
                decoder.getOutputBuffer(i)!!.order(ByteOrder.nativeOrder()).asShortBuffer()
                    .get(read, 0, samples)
                mix(samples / channels)
                val done = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
                decoder.releaseOutputBuffer(i, false)
                if (done) return AudioPipe.DONE
            }
        }

        /** [frames] frames mixed to one channel and brought to [RATE]:
         *  averaged down from a higher rate, repeated up from a lower one. */
        private fun mix(frames: Int) {
            for (f in 0 until frames) {
                var frame = 0
                for (c in 0 until channels) frame += read[f * channels + c]
                last = frame / channels
                sum += last
                count++
                position += 1.0
                while (position >= step) {
                    write(if (count > 0) (sum / count).toInt() else last)
                    sum = 0
                    count = 0
                    position -= step
                }
            }
        }

        /** Into a block written whole: a call per sample cost more than
         *  the decoding itself. */
        private fun write(sample: Int) {
            if (filled == bytes.size) flush()
            bytes[filled++] = (sample and 0xFF).toByte()
            bytes[filled++] = (sample shr 8 and 0xFF).toByte()
        }

        private fun flush() {
            out.write(bytes, 0, filled)
            filled = 0
        }
    }

    companion object {
        /** The only rate the speech model hears at. */
        const val RATE = 16000
    }
}
