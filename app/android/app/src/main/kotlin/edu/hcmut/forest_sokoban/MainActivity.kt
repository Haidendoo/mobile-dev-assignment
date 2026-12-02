package edu.hcmut.forest_sokoban

import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Bundle
import android.os.SystemClock
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.ArrayDeque

class MainActivity : FlutterActivity() {
    private var audio: AudioWorker? = null
    @Volatile private var resumed = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeControlStream = AudioManager.STREAM_MUSIC
        val worker = AudioWorker(this) { resumed }
        audio = worker
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "forest/audio")
            .setMethodCallHandler { call, result -> worker.handle(call, result) }
    }

    private fun immersive() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        WindowCompat.getInsetsController(window, window.decorView).apply {
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            hide(WindowInsetsCompat.Type.systemBars())
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        immersive()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) immersive()
    }

    override fun onResume() {
        resumed = true
        super.onResume()
        immersive()
    }

    override fun onPause() {
        resumed = false
        audio?.suspend()
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "forest/audio")
            .setMethodCallHandler(null)
        audio?.close()
        audio = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

private class AudioWorker(
    private val context: MainActivity,
    private val foreground: () -> Boolean
) {
    private val thread = HandlerThread("ForestAudio").apply { start() }
    private val queue = Handler(thread.looper)
    private val main = Handler(Looper.getMainLooper())
    private var player: ForestAudio? = null
    private var closed = false

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (closed) {
            result.error("AUDIO_CLOSED", "Audio is unavailable.", null)
            return
        }
        queue.post {
            try {
                when (call.method) {
                    "mix" -> {
                        val chapter = if (foreground()) call.argument<Int>("chapter") ?: 0 else 0
                        // Deferring sample decoding lets the first Flutter frame render.
                        if (player == null && chapter != 0) player = ForestAudio(context, foreground)
                        player?.mix(chapter, call.argument<Double>("music")!!.toFloat(),
                            call.argument<Double>("effects")!!.toFloat())
                    }
                    "uiTap" -> if (foreground()) {
                        if (player == null) player = ForestAudio(context, foreground)
                        player?.effect("tap", (call.arguments as Double).toFloat())
                    }
                    "effect" -> if (foreground()) player?.effect(call.arguments as String)
                    else -> {
                        main.post { result.notImplemented() }
                        return@post
                    }
                }
                main.post { result.success(null) }
            } catch (e: Exception) {
                main.post { result.error("AUDIO", e.message, null) }
            }
        }
    }

    fun suspend() {
        queue.post { player?.mix(0, 0f, 0f) }
    }

    fun close() {
        closed = true
        queue.post {
            player?.close()
            player = null
            thread.quitSafely()
        }
    }
}

private class ForestAudio(private val context: MainActivity, private val foreground: () -> Boolean) {
    private val pool = SoundPool.Builder().setMaxStreams(4).setAudioAttributes(
        AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
    ).build()
    private val ready = mutableSetOf<Int>()
    private val streams = ArrayDeque<Int>()
    private val sounds: Map<String, List<Int>>
    private val tracks = listOf(R.raw.music_the_awakening, R.raw.music_forgotten_ruins, R.raw.music_heart_of_the_forest)
    private var music: MediaPlayer? = null
    private var track = 0
    private var effects = 0f
    private var pendingTap: Pair<Long, Float>? = null

    init {
        pool.setOnLoadCompleteListener { _, id, status ->
            if (status == 0) {
                ready.add(id)
                flushTap(id)
            }
        }
        sounds = mapOf(
            "walk" to listOf(R.raw.leaf_step_1, R.raw.leaf_step_2, R.raw.leaf_step_3),
            "push1" to listOf(R.raw.push_seed_crate_1, R.raw.push_seed_crate_2),
            "push2" to listOf(R.raw.push_rune_stone_1, R.raw.push_rune_stone_2),
            "push3" to listOf(R.raw.push_hollow_stump_1, R.raw.push_hollow_stump_2),
            "target" to listOf(R.raw.target_set), "win" to listOf(R.raw.level_clear),
            "tap" to listOf(R.raw.menu_tap), "undo" to listOf(R.raw.undo),
            "blocked" to listOf(R.raw.blocked)
        ).mapValues { (_, resources) -> resources.map { pool.load(context, it, 1) } }
    }

    fun mix(chapter: Int, volume: Float, effectVolume: Float) {
        if (effectVolume <= 0f) pendingTap = null
        effects = if (chapter == 0) 0f else effectVolume.coerceIn(0f, 1f)
        if (effects == 0f) stopEffects()
        val next = if (volume > 0f && chapter in 1..tracks.size) chapter else 0
        if (next != track) {
            music?.release()
            music = null
            track = 0
            if (next != 0) {
                val nextPlayer = MediaPlayer()
                music = nextPlayer
                track = next
                try {
                    nextPlayer.setAudioAttributes(AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
                    context.resources.openRawResourceFd(tracks[next - 1]).use { file ->
                        nextPlayer.setDataSource(file.fileDescriptor, file.startOffset, file.length)
                    }
                    nextPlayer.isLooping = true
                    nextPlayer.setVolume(volume, volume)
                    nextPlayer.setOnPreparedListener { prepared ->
                        if (music === prepared && foreground()) prepared.start()
                    }
                    nextPlayer.setOnErrorListener { failed, _, _ ->
                        if (music === failed) {
                            music = null
                            track = 0
                        }
                        failed.release()
                        true
                    }
                    nextPlayer.prepareAsync()
                } catch (e: Exception) {
                    nextPlayer.release()
                    music = null
                    track = 0
                    throw e
                }
            }
        } else {
            music?.setVolume(volume, volume)
        }
    }

    private fun flushTap(id: Int) {
        val pending = pendingTap ?: return
        if (sounds["tap"]?.contains(id) != true) return
        pendingTap = null
        if (foreground() && SystemClock.uptimeMillis() - pending.first <= 250) {
            effect("tap", pending.second)
        }
    }

    fun effect(name: String, volume: Float = effects) {
        if (volume <= 0f) return
        val sample = sounds[name]?.filter { it in ready }?.randomOrNull()
        if (sample == null) {
            if (name == "tap") pendingTap = SystemClock.uptimeMillis() to volume
            return
        }
        if (streams.size == 4) pool.stop(streams.removeFirst())
        val stream = pool.play(sample, volume, volume, 1, 0, 1f)
        if (stream != 0) streams.addLast(stream)
    }

    private fun stopEffects() {
        while (streams.isNotEmpty()) pool.stop(streams.removeFirst())
    }

    fun close() {
        val previous = music
        music = null
        track = 0
        previous?.release()
        pool.release()
    }
}
