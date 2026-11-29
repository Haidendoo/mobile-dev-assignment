package edu.hcmut.forest_sokoban

import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.ArrayDeque

class MainActivity : FlutterActivity() {
    private var audio: ForestAudio? = null
    private var resumed = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeControlStream = AudioManager.STREAM_MUSIC
        val player = ForestAudio(this)
        audio = player
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "forest/audio")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "mix" -> player.mix(
                            if (resumed) call.argument<Int>("chapter") ?: 0 else 0,
                            call.argument<Double>("music")!!.toFloat(),
                            call.argument<Double>("effects")!!.toFloat()
                        )
                        "effect" -> if (resumed) player.effect(call.arguments as String)
                        else -> { result.notImplemented(); return@setMethodCallHandler }
                    }
                    result.success(null)
                } catch (e: Exception) {
                    result.error("AUDIO", e.message, null)
                }
            }
    }

    override fun onResume() {
        resumed = true
        super.onResume()
    }

    override fun onPause() {
        resumed = false
        audio?.mix(0, 0f, 0f)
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

private class ForestAudio(private val context: MainActivity) {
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

    init {
        pool.setOnLoadCompleteListener { _, id, status -> if (status == 0) ready.add(id) }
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
        effects = if (chapter == 0) 0f else effectVolume.coerceIn(0f, 1f)
        if (effects == 0f) stopEffects()
        val next = if (volume > 0f && chapter in 1..tracks.size) chapter else 0
        if (next != track) {
            music?.release()
            music = null
            track = 0
            if (next != 0) {
                music = MediaPlayer.create(context, tracks[next - 1])?.apply {
                    isLooping = true
                    setVolume(volume, volume)
                    start()
                }
                if (music != null) track = next
            }
        } else {
            music?.setVolume(volume, volume)
        }
    }

    fun effect(name: String) {
        if (effects <= 0f) return
        val sample = sounds[name]?.filter { it in ready }?.randomOrNull() ?: return
        if (streams.size == 4) pool.stop(streams.removeFirst())
        val stream = pool.play(sample, effects, effects, 1, 0, 1f)
        if (stream != 0) streams.addLast(stream)
    }

    private fun stopEffects() {
        while (streams.isNotEmpty()) pool.stop(streams.removeFirst())
    }

    fun close() {
        music?.release()
        pool.release()
    }
}
