package com.yasir.metubesuper

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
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
 * or straight from the server's stream, each read by Google's on-device
 * text reader. No picture leaves the phone. The reader comes from Google
 * Play services, downloaded once on first use (see [ensureReader]).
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
    private const val SHARP_CELL = 40
    private const val SHARP_CELLS = 4

    private const val TAG = "ScreenRead"

    /** Set by "cancel"; read by [ScreenFrames] too. */
    @Volatile
    internal var cancelled = false

    /** How long the first use waits for Play services to download the
     *  reader before saying it could not. */
    private const val DOWNLOAD_WAIT_MS = 180_000L

    fun register(context: Context, messenger: BinaryMessenger) {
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
                            read(context, path, url, headers, stepMs, most) { done, total ->
                                main.post {
                                    channel.invokeMethod(
                                        "progress",
                                        mapOf("done" to done, "total" to total),
                                    )
                                }
                            }
                        } catch (e: Throwable) {
                            // Not the clip: something in the reading itself.
                            Log.w(TAG, "screen read failed", e)
                            mapOf("error" to "reader", "detail" to describe(e))
                        }
                        main.post { result.success(answer) }
                    }.start()
                }
                // The frames themselves, as small pictures, for a provider
                // that reads them (see ScreenFrames).
                "frames" -> {
                    val path = call.argument<String>("path")
                    val url = call.argument<String>("url")
                    val headers = call.argument<Map<String, String>>("headers")
                        ?: emptyMap()
                    val stepMs = (call.argument<Number>("stepMs") ?: 1500).toLong()
                    val most = call.argument<Int>("most") ?: 60
                    cancelled = false
                    Thread {
                        val answer = try {
                            ScreenFrames.take(path, url, headers, stepMs, most) { done, total ->
                                main.post {
                                    channel.invokeMethod(
                                        "progress",
                                        mapOf("done" to done, "total" to total),
                                    )
                                }
                            }
                        } catch (e: Throwable) {
                            Log.w(TAG, "frames not taken", e)
                            mapOf("error" to "frames", "detail" to describe(e))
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
        context: Context,
        path: String?,
        url: String?,
        headers: Map<String, String>,
        stepMs: Long,
        most: Int,
        progress: (Int, Int) -> Unit,
    ): Map<String, Any?> {
        val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        // Nothing to read with: no Play services, or the download failed.
        // Total 0 tells Dart the reader is being fetched, not the clip.
        progress(0, 0)
        if (!ensureReader(context, reader)) {
            reader.close()
            return mapOf("error" to if (cancelled) "cancelled" else "missing")
        }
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
                return mapOf("error" to "source", "detail" to describe(e))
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

    /**
     * Whether the reader is on the phone, asking Play services for it when
     * it is not and waiting for the download. False on a phone without
     * Play services, or when the download does not finish in time.
     */
    private fun ensureReader(
        context: Context,
        reader: com.google.mlkit.vision.text.TextRecognizer,
    ): Boolean = try {
        val client = ModuleInstall.getClient(context)
        if (Tasks.await(client.areModulesAvailable(reader)).areModulesAvailable()) {
            true
        } else {
            Tasks.await(
                client.installModules(
                    ModuleInstallRequest.newBuilder().addApi(reader).build(),
                ),
            )
            val until = System.currentTimeMillis() + DOWNLOAD_WAIT_MS
            var ready = false
            while (!ready && !cancelled && System.currentTimeMillis() < until) {
                Thread.sleep(1000)
                ready = Tasks.await(client.areModulesAvailable(reader))
                    .areModulesAvailable()
            }
            ready
        }
    } catch (_: Throwable) {
        false
    }

    /**
     * The frame at [ms] itself, at most [READ_EDGE] long. Not the nearest key
     * frame: a reel's key frames are seconds apart, so most times gave the
     * same picture and the captions between were never read (measured on a
     * real reel, 2026-12-01: two frames read out of twenty-six).
     */
    internal fun frameAt(r: MediaMetadataRetriever, ms: Long): Bitmap? {
        val us = ms * 1000
        val option = MediaMetadataRetriever.OPTION_CLOSEST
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
    internal fun smallGrey(b: Bitmap): IntArray {
        val small = Bitmap.createScaledBitmap(b, 32, 32, true)
        val px = IntArray(32 * 32)
        small.getPixels(px, 0, 32, 0, 0, 32, 32)
        if (small != b) small.recycle()
        return IntArray(px.size) {
            val c = px[it]
            ((c shr 16 and 0xff) * 3 + (c shr 8 and 0xff) * 6 + (c and 0xff)) / 10
        }
    }

    // A caption changing a word over a still picture moves the average
    // too little, so a few cells changing sharply also count.
    internal fun differs(a: IntArray, b: IntArray): Boolean {
        var sum = 0L
        var sharp = 0
        for (i in a.indices) {
            val d = abs(a[i] - b[i])
            sum += d
            if (d >= SHARP_CELL) sharp++
        }
        return sum.toDouble() / a.size >= SAME_FRAME || sharp >= SHARP_CELLS
    }

    internal fun describe(e: Throwable) =
        e.javaClass.simpleName + (e.message?.let { ": $it" } ?: "")
}
