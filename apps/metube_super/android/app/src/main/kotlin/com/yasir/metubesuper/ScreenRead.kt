package com.yasir.metubesuper

import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs
import kotlin.math.max

/**
 * What is written on a clip's screen, read on the phone, on the
 * `mt/screen_read` channel: frames taken at even steps from the local copy
 * or straight from the server's stream, each read by the text reader that
 * ships inside the app. No picture leaves the phone.
 *
 * The reader reads Latin script only (Google's on-device reader has no
 * Arabic): links, commands, prompts and skill names, which is what a reel
 * that says "comment to get it" shows. Frames that look the same as the
 * last one read are skipped, since a slide held for seconds reads the same.
 *
 * Each frame comes back as its time and its lines of words with boxes, the
 * shape the computer's reader gives, so one Dart routine merges both.
 */
object ScreenRead {
    private val main = Handler(Looper.getMainLooper())

    /** Frames are read at most this many pixels on their long edge: enough
     *  for a caption's small print, small enough to read in a moment. */
    private const val READ_EDGE = 1280

    /** Two frames whose small grey copies differ by less than this, on
     *  average out of 255, are the same picture. */
    private const val SAME_FRAME = 6.0

    @Volatile
    private var cancelled = false

    fun register(messenger: BinaryMessenger) {
        val channel = MethodChannel(messenger, "mt/screen_read")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> {
                    val path = call.argument<String>("path")
                    val url = call.argument<String>("url")
                    val headers = call.argument<Map<String, String>>("headers")
                        ?: emptyMap()
                    val stepMs = (call.argument<Number>("stepMs") ?: 1500).toLong()
                    val most = call.argument<Int>("most") ?: 600
                    cancelled = false
                    Thread {
                        val answer = try {
                            read(path, url, headers, stepMs, most) { done, total ->
                                main.post {
                                    channel.invokeMethod(
                                        "progress",
                                        mapOf("done" to done, "total" to total),
                                    )
                                }
                            }
                        } catch (e: Throwable) {
                            mapOf("error" to "source", "detail" to describe(e))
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

    private fun read(
        path: String?,
        url: String?,
        headers: Map<String, String>,
        stepMs: Long,
        most: Int,
        progress: (Int, Int) -> Unit,
    ): Map<String, Any?> {
        val retriever = MediaMetadataRetriever()
        val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        try {
            when {
                path != null -> retriever.setDataSource(path)
                url != null -> retriever.setDataSource(url, headers)
                else -> return mapOf("error" to "source")
            }
            val length = retriever
                .extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: 0L
            if (length <= 0L) return mapOf("error" to "frames")
            val times = generateSequence(0L) { it + stepMs }
                .takeWhile { it < length }
                .take(most)
                .toList()
            val frames = ArrayList<Map<String, Any?>>()
            var last: IntArray? = null
            var taken = 0
            for ((i, ms) in times.withIndex()) {
                if (cancelled) return mapOf("error" to "cancelled")
                val frame = frameAt(retriever, ms)
                if (frame != null) {
                    taken++
                    val look = smallGrey(frame)
                    if (last == null || differs(look, last)) {
                        last = look
                        val text = Tasks.await(
                            reader.process(InputImage.fromBitmap(frame, 0)),
                        )
                        frames.add(
                            mapOf(
                                "ms" to ms,
                                "lines" to text.textBlocks.flatMap { block ->
                                    block.lines.map { line ->
                                        mapOf("words" to line.elements.mapNotNull { e ->
                                            val box = e.boundingBox ?: return@mapNotNull null
                                            mapOf(
                                                "t" to e.text,
                                                "x" to box.left,
                                                "y" to box.top,
                                                "w" to box.width(),
                                                "h" to box.height(),
                                            )
                                        })
                                    }
                                },
                            ),
                        )
                    }
                    frame.recycle()
                }
                progress(i + 1, times.size)
            }
            if (taken == 0) return mapOf("error" to "frames")
            return mapOf("frames" to frames, "lengthMs" to length)
        } finally {
            reader.close()
            try {
                retriever.release()
            } catch (_: Throwable) {
            }
        }
    }

    /** The frame nearest a key frame at [ms], at most [READ_EDGE] long. */
    private fun frameAt(r: MediaMetadataRetriever, ms: Long): Bitmap? {
        val us = ms * 1000
        val option = MediaMetadataRetriever.OPTION_CLOSEST_SYNC
        return try {
            if (Build.VERSION.SDK_INT >= 27) {
                r.getScaledFrameAtTime(us, option, READ_EDGE, READ_EDGE)
            } else {
                r.getFrameAtTime(us, option)?.let { scaled(it) }
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun scaled(b: Bitmap): Bitmap {
        val edge = max(b.width, b.height)
        if (edge <= READ_EDGE) return b
        val k = READ_EDGE.toDouble() / edge
        val out = Bitmap.createScaledBitmap(
            b,
            (b.width * k).toInt().coerceAtLeast(1),
            (b.height * k).toInt().coerceAtLeast(1),
            true,
        )
        b.recycle()
        return out
    }

    /** A 32 by 32 grey copy, to tell a new picture from the same one. */
    private fun smallGrey(b: Bitmap): IntArray {
        val small = Bitmap.createScaledBitmap(b, 32, 32, true)
        val px = IntArray(32 * 32)
        small.getPixels(px, 0, 32, 0, 0, 32, 32)
        if (small != b) small.recycle()
        return IntArray(px.size) {
            val c = px[it]
            ((c shr 16 and 0xff) * 3 + (c shr 8 and 0xff) * 6 + (c and 0xff)) / 10
        }
    }

    private fun differs(a: IntArray, b: IntArray): Boolean {
        var sum = 0L
        for (i in a.indices) sum += abs(a[i] - b[i])
        return sum.toDouble() / a.size >= SAME_FRAME
    }

    private fun describe(e: Throwable) =
        e.javaClass.simpleName + (e.message?.let { ": $it" } ?: "")
}
