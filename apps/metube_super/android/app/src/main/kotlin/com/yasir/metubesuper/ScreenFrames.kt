package com.yasir.metubesuper

import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.util.Log
import java.io.ByteArrayOutputStream
import kotlin.math.max

/**
 * A clip's frames as small JPEG pictures, for a provider that reads what
 * is written in them (Gemini reads Arabic, which the phone's own reader
 * cannot). Only frames that differ from the last one kept are taken, so a
 * slide held for seconds is sent once.
 */
object ScreenFrames {
    private const val TAG = "ScreenFrames"

    /** The long edge of a picture sent: enough for a caption's small print,
     *  and what the provider counts as one picture. */
    private const val SEND_EDGE = 768

    private const val QUALITY = 72

    fun take(
        path: String?,
        url: String?,
        headers: Map<String, String>,
        stepMs: Long,
        most: Int,
        progress: (Int, Int) -> Unit,
    ): Map<String, Any?> {
        val retriever = MediaMetadataRetriever()
        try {
            try {
                when {
                    path != null -> retriever.setDataSource(path)
                    url != null -> retriever.setDataSource(url, headers)
                    else -> return mapOf("error" to "source")
                }
            } catch (e: Throwable) {
                Log.w(TAG, "clip not opened", e)
                return mapOf("error" to "source", "detail" to ScreenRead.describe(e))
            }
            val length = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: 0L
            if (length <= 0L) return mapOf("error" to "frames")
            val times = generateSequence(0L) { it + stepMs }
                .takeWhile { it < length }
                .toList()
            val kept = ArrayList<Map<String, Any?>>()
            var last: IntArray? = null
            for ((i, ms) in times.withIndex()) {
                if (ScreenRead.cancelled) return mapOf("error" to "cancelled")
                val frame = ScreenRead.frameAt(retriever, ms)
                if (frame != null) {
                    val look = ScreenRead.smallGrey(frame)
                    if (last == null || ScreenRead.differs(look, last)) {
                        last = look
                        kept.add(mapOf("ms" to ms, "jpeg" to jpegOf(frame)))
                    }
                    frame.recycle()
                }
                progress(i + 1, times.size)
                if (kept.size >= most) break
            }
            if (kept.isEmpty()) return mapOf("error" to "frames")
            return mapOf("frames" to kept)
        } finally {
            try {
                retriever.release()
            } catch (_: Throwable) {
            }
        }
    }

    private fun jpegOf(b: Bitmap): ByteArray {
        val edge = max(b.width, b.height)
        val small = if (edge <= SEND_EDGE) {
            b
        } else {
            val k = SEND_EDGE.toDouble() / edge
            Bitmap.createScaledBitmap(
                b,
                (b.width * k).toInt().coerceAtLeast(1),
                (b.height * k).toInt().coerceAtLeast(1),
                true,
            )
        }
        val out = ByteArrayOutputStream()
        small.compress(Bitmap.CompressFormat.JPEG, QUALITY, out)
        if (small !== b) small.recycle()
        return out.toByteArray()
    }
}
