package com.yasir.metubesuper

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import java.nio.ByteOrder

/**
 * One pass of samples through decoder, mixer and encoder into the muxer.
 * The sound is mixed to one channel and brought down from [sourceRate] to
 * [outRate] by averaging the samples between two outputs: the provider
 * hears at 16 kHz, and the encoder does a third of the work of 48 kHz.
 */
internal class AudioPipe(
    val extractor: MediaExtractor,
    val decoder: MediaCodec,
    val encoder: MediaCodec,
    val muxer: MediaMuxer,
    val sourceRate: Int,
    val duration: Long,
    val progress: (Double) -> Unit,
) {
    private val outRate = outRateFor(sourceRate)
    private val step = sourceRate.toDouble() / outRate
    private var sum = 0
    private var count = 0
    private var position = 0.0
    private var read = ShortArray(0)
    private val info = MediaCodec.BufferInfo()
    private var channels = decoder.inputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
    private var pcm = ShortArray(0)
    private var pcmStart = 0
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
            var moved = !readDone && feedDecoder()
            moved = (!decodeDone && drainDecoder()) || moved
            moved = feedEncoder() || moved
            val drained = drainEncoder()
            encodeDone = drained == DONE
            // Every stage takes all it can each round; a short rest only
            // when none could move, instead of waiting on each in turn.
            if (!moved && drained == IDLE) Thread.sleep(2)
        }
        if (track >= 0) muxer.stop()
    }

    private fun feedDecoder(): Boolean {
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

    private fun drainDecoder(): Boolean {
        var moved = false
        while (!decodeDone) {
            val i = decoder.dequeueOutputBuffer(info, 0)
            if (i == MediaCodec.INFO_TRY_AGAIN_LATER) break
            moved = true
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                channels = decoder.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                continue
            }
            if (i < 0) continue
            val samples = info.size / 2
            if (read.size < samples) read = ShortArray(samples)
            decoder.getOutputBuffer(i)!!.order(ByteOrder.nativeOrder()).asShortBuffer()
                .get(read, 0, samples)
            mix(samples / channels)
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) decodeDone = true
            decoder.releaseOutputBuffer(i, false)
        }
        return moved
    }

    /** [frames] decoded frames mixed to one channel, averaged down to
     *  [outRate], and added to what waits for the encoder. */
    private fun mix(frames: Int) {
        makeRoom((frames / step).toInt() + 2)
        var end = pcmStart + pcmLength
        for (f in 0 until frames) {
            var frame = 0
            for (c in 0 until channels) frame += read[f * channels + c]
            sum += frame / channels
            count++
            position += 1.0
            if (position >= step) {
                pcm[end++] = (sum / count).toShort()
                sum = 0
                count = 0
                position -= step
            }
        }
        pcmLength = end - pcmStart
    }

    /** Room for [frames] more after what waits, moving it to the front once
     *  rather than shifting the whole buffer on every read. */
    private fun makeRoom(frames: Int) {
        if (pcmStart + pcmLength + frames <= pcm.size) return
        if (pcmStart > 0) {
            System.arraycopy(pcm, pcmStart, pcm, 0, pcmLength)
            pcmStart = 0
        }
        if (pcmLength + frames > pcm.size) pcm = pcm.copyOf(pcmLength + frames + 65536)
    }

    private fun feedEncoder(): Boolean {
        var moved = false
        while (!endSent && (pcmLength > 0 || decodeDone)) {
            val i = encoder.dequeueInputBuffer(0)
            if (i < 0) break
            moved = true
            val buffer = encoder.getInputBuffer(i)!!.order(ByteOrder.nativeOrder())
            val frames = minOf(pcmLength, buffer.capacity() / 2)
            buffer.asShortBuffer().put(pcm, pcmStart, frames)
            pcmStart += frames
            pcmLength -= frames
            if (pcmLength == 0) pcmStart = 0
            val time = written * 1_000_000L / outRate
            written += frames
            val last = decodeDone && pcmLength == 0
            if (last) endSent = true
            val flags = if (last) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0
            encoder.queueInputBuffer(i, 0, frames * 2, time, flags)
        }
        return moved
    }

    /** [DONE] once the encoder's last sample is in the muxer, [MOVED] when
     *  anything came out, else [IDLE]. */
    private fun drainEncoder(): Int {
        var state = IDLE
        while (true) {
            val i = encoder.dequeueOutputBuffer(info, 0)
            if (i == MediaCodec.INFO_TRY_AGAIN_LATER) return state
            state = MOVED
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = muxer.addTrack(encoder.outputFormat)
                muxer.start()
                continue
            }
            if (i < 0) continue
            val done = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0 && info.size > 0 && track >= 0) {
                muxer.writeSampleData(track, encoder.getOutputBuffer(i)!!, info)
            }
            encoder.releaseOutputBuffer(i, false)
            if (done) return DONE
        }
    }

    companion object {
        /** The rate the provider hears at, or the source's own when lower. */
        fun outRateFor(sourceRate: Int) = minOf(sourceRate, 16000)

        const val IDLE = 0
        const val MOVED = 1
        const val DONE = 2
    }
}
