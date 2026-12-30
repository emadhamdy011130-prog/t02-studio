package com.inkax.t02studio.t02_studio

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.audiofx.BassBoost
import android.media.audiofx.DynamicsProcessing
import android.media.audiofx.Equalizer
import android.media.audiofx.LoudnessEnhancer
import android.media.audiofx.Virtualizer
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.sin

/**
 * Real Android system AudioEffect processor for Inkax T02 + PCM stereo tone generator.
 * Prefers DynamicsProcessing (API 28+) for 8-band EQ, limiter, and true L/R balance,
 * with graceful fallback to classic Equalizer + BassBoost + Virtualizer + LoudnessEnhancer.
 */
class AudioEngine(private val context: Context) {

    companion object {
        val BAND_FREQUENCIES = floatArrayOf(60f, 150f, 350f, 900f, 2000f, 4500f, 9000f, 14000f)
        private const val SAMPLE_RATE = 44100
    }

    private var activeSessionId: Int = 0
    private var enabled: Boolean = true
    private var bandGainsDb: FloatArray = FloatArray(BAND_FREQUENCIES.size) { 0f }
    private var bassBoostStrength: Int = 0 // 0..1000
    private var virtualizerStrength: Int = 0 // 0..1000
    private var loudnessGainMb: Int = 0 // 0..1200 mB
    private var balance: Float = 0f // -1.0 (L) .. 0.0 (Center) .. +1.0 (R)
    private var limiterEnabled: Boolean = true

    private var dynamicsProcessing: DynamicsProcessing? = null
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var loudnessEnhancer: LoudnessEnhancer? = null

    private var activeEngine: String = "Initializing"
    private var lastError: String? = null

    @Volatile
    private var toneRunning: Boolean = false
    private var toneThread: Thread? = null

    init {
        restoreFromStore()
        attachToSession(0)
    }

    private fun restoreFromStore() {
        val raw = T02StateStore.getEqStateJson(context) ?: return
        runCatching {
            val obj = JSONObject(raw)
            enabled = obj.optBoolean("enabled", true)
            bassBoostStrength = obj.optInt("bassBoost", 0).coerceIn(0, 1000)
            virtualizerStrength = obj.optInt("virtualizer", 0).coerceIn(0, 1000)
            loudnessGainMb = obj.optInt("loudnessMb", 0).coerceIn(0, 1200)
            balance = obj.optDouble("balance", 0.0).toFloat().coerceIn(-1f, 1f)
            limiterEnabled = obj.optBoolean("limiter", true)
            val arr = obj.optJSONArray("bands")
            if (arr != null) {
                for (i in 0 until minOf(arr.length(), BAND_FREQUENCIES.size)) {
                    bandGainsDb[i] = arr.optDouble(i, 0.0).toFloat().coerceIn(-12f, 12f)
                }
            }
        }
    }

    private fun persistToStore() {
        val obj = JSONObject().apply {
            put("enabled", enabled)
            put("bassBoost", bassBoostStrength)
            put("virtualizer", virtualizerStrength)
            put("loudnessMb", loudnessGainMb)
            put("balance", balance.toDouble())
            put("limiter", limiterEnabled)
            val arr = JSONArray()
            bandGainsDb.forEach { arr.put(it.toDouble()) }
            put("bands", arr)
        }
        T02StateStore.saveEqStateJson(context, obj.toString())
    }

    fun attachToSession(sessionId: Int) {
        releaseEffects()
        activeSessionId = sessionId
        lastError = null

        var dpOk = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            dpOk = runCatching {
                val cfg = DynamicsProcessing.Config.Builder(
                    DynamicsProcessing.VARIANT_FAVOR_FREQUENCY_RESOLUTION,
                    2, // stereo channels
                    true, // preEQ
                    BAND_FREQUENCIES.size,
                    false, // MBC
                    0,
                    false, // postEQ
                    0,
                    true // limiter
                ).build()
                val dp = DynamicsProcessing(0, sessionId, cfg)
                dynamicsProcessing = dp
                activeEngine = "DynamicsProcessing (8-Band + L/R)"
                true
            }.getOrElse { err ->
                lastError = "DP: ${err.message}"
                false
            }
        }

        // Classic Equalizer only if DynamicsProcessing unavailable
        if (!dpOk) {
            val eqOk = runCatching {
                equalizer = Equalizer(0, sessionId)
                activeEngine = "Equalizer (Legacy)"
                true
            }.getOrElse { err ->
                lastError = "EQ: ${err.message}"
                activeEngine = "Unavailable"
                false
            }
            if (!eqOk && sessionId == 0) {
                activeEngine = "Awaiting Audio Session"
            }
        }

        // BassBoost, Virtualizer, LoudnessEnhancer supplement both paths gracefully
        runCatching { bassBoost = BassBoost(0, sessionId) }
        runCatching { virtualizer = Virtualizer(0, sessionId) }
        runCatching { loudnessEnhancer = LoudnessEnhancer(sessionId) }

        applyAll()
    }

    fun updateState(map: Map<String, Any?>): Map<String, Any?> {
        (map["enabled"] as? Boolean)?.let { enabled = it }
        (map["bassBoost"] as? Number)?.let { bassBoostStrength = it.toInt().coerceIn(0, 1000) }
        (map["virtualizer"] as? Number)?.let { virtualizerStrength = it.toInt().coerceIn(0, 1000) }
        (map["loudnessMb"] as? Number)?.let { loudnessGainMb = it.toInt().coerceIn(0, 1200) }
        (map["balance"] as? Number)?.let { balance = it.toFloat().coerceIn(-1f, 1f) }
        (map["limiter"] as? Boolean)?.let { limiterEnabled = it }
        (map["bands"] as? List<*>)?.let { list ->
            for (i in 0 until minOf(list.size, BAND_FREQUENCIES.size)) {
                val v = (list[i] as? Number)?.toFloat() ?: 0f
                bandGainsDb[i] = v.coerceIn(-12f, 12f)
            }
        }
        persistToStore()
        applyAll()
        return getStatus()
    }

    private fun applyAll() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            dynamicsProcessing?.let { dp ->
                runCatching {
                    val leftAtten = if (balance > 0f) -24f * abs(balance) else 0f
                    val rightAtten = if (balance < 0f) -24f * abs(balance) else 0f

                    val preEq = DynamicsProcessing.Eq(true, enabled, BAND_FREQUENCIES.size)
                    for (i in BAND_FREQUENCIES.indices) {
                        val cutoff = if (i < BAND_FREQUENCIES.lastIndex) {
                            (BAND_FREQUENCIES[i] + BAND_FREQUENCIES[i + 1]) / 2f
                        } else {
                            20000f
                        }
                        val gain = if (enabled) bandGainsDb[i] else 0f
                        val band = DynamicsProcessing.EqBand(enabled, cutoff, gain)
                        preEq.setBand(i, band)
                    }
                    dp.setPreEqAllChannelsTo(preEq)
                    dp.setInputGainbyChannel(0, if (enabled) leftAtten else 0f)
                    dp.setInputGainbyChannel(1, if (enabled) rightAtten else 0f)

                    val limiter = DynamicsProcessing.Limiter(
                        true,
                        enabled && limiterEnabled,
                        0, // link group
                        2f, // attack ms
                        60f, // release ms
                        4f, // ratio
                        -1.5f, // threshold dB
                        0f // post gain
                    )
                    dp.setLimiterAllChannelsTo(limiter)
                    dp.enabled = enabled
                }.onFailure { lastError = "DP apply: ${it.message}" }
            }
        }

        equalizer?.let { eq ->
            runCatching {
                val range = eq.bandLevelRange
                val minMb = range[0].toInt()
                val maxMb = range[1].toInt()
                val numBands = eq.numberOfBands.toInt()
                for (b in 0 until numBands) {
                    val mappedIdx = ((b.toFloat() / maxOf(1, numBands - 1)) * (BAND_FREQUENCIES.size - 1))
                        .toInt().coerceIn(0, BAND_FREQUENCIES.lastIndex)
                    val targetMb = (bandGainsDb[mappedIdx] * 100f).toInt().coerceIn(minMb, maxMb)
                    eq.setBandLevel(b.toShort(), if (enabled) targetMb.toShort() else 0)
                }
                eq.enabled = enabled
            }
        }

        bassBoost?.let { bb ->
            runCatching {
                if (bb.strengthSupported) {
                    bb.setStrength(if (enabled) bassBoostStrength.toShort() else 0)
                }
                bb.enabled = enabled && bassBoostStrength > 0
            }
        }

        virtualizer?.let { virt ->
            runCatching {
                if (virt.strengthSupported) {
                    virt.setStrength(if (enabled) virtualizerStrength.toShort() else 0)
                }
                virt.enabled = enabled && virtualizerStrength > 0
            }
        }

        loudnessEnhancer?.let { le ->
            runCatching {
                le.setTargetGain(if (enabled) loudnessGainMb else 0)
                le.enabled = enabled && loudnessGainMb > 0
            }
        }
    }

    fun getStatus(): Map<String, Any?> = mapOf(
        "engine" to activeEngine,
        "sessionId" to activeSessionId,
        "enabled" to enabled,
        "bands" to bandGainsDb.map { it.toDouble() },
        "bassBoost" to bassBoostStrength,
        "virtualizer" to virtualizerStrength,
        "loudnessMb" to loudnessGainMb,
        "balance" to balance.toDouble(),
        "limiter" to limiterEnabled,
        "supportsBalance" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && dynamicsProcessing != null),
        "supportsBassBoost" to (bassBoost != null),
        "supportsVirtualizer" to (virtualizer != null),
        "supportsLoudness" to (loudnessEnhancer != null),
        "lastError" to lastError,
    )

    fun stopTone() {
        toneRunning = false
        toneThread?.interrupt()
        toneThread = null
    }

    /**
     * Synthesizes crisp PCM stereo test tones / Find My Earbuds sonar ping natively.
     * mode: "find_left" | "find_right" | "find_both" | "test_left" | "test_right" | "test_stereo" | "test_bass" | "test_sweep"
     */
    fun playTone(mode: String, safeRamp: Boolean = true, maxVolume: Boolean = false) {
        stopTone()
        val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val previousVol = am.getStreamVolume(AudioManager.STREAM_MUSIC)
        if (maxVolume && mode.startsWith("find_")) {
            val maxV = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            runCatching { am.setStreamVolume(AudioManager.STREAM_MUSIC, (maxV * 0.9f).toInt(), 0) }
        }

        toneRunning = true
        toneThread = thread(start = true, name = "T02ToneGenerator") {
            val channelConfig = AudioFormat.CHANNEL_OUT_STEREO
            val minBuf = AudioTrack.getMinBufferSize(
                SAMPLE_RATE,
                channelConfig,
                AudioFormat.ENCODING_PCM_16BIT
            ).coerceAtLeast(4096)

            val track = runCatching {
                AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(if (mode.startsWith("find_")) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(SAMPLE_RATE)
                            .setChannelMask(channelConfig)
                            .build()
                    )
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .setBufferSizeInBytes(minBuf)
                    .build()
            }.getOrNull()

            if (track == null) {
                toneRunning = false
                return@thread
            }

            try {
                track.play()
                when (mode) {
                    "find_left", "find_right", "find_both" -> {
                        val leftGain = if (mode == "find_right") 0f else 1f
                        val rightGain = if (mode == "find_left") 0f else 1f
                        val chunkSamples = 2205 // 50ms
                        val buf = ShortArray(chunkSamples * 2)
                        var totalSamples = 0L
                        var phase = 0.0
                        val maxTotal = if (safeRamp) SAMPLE_RATE * 20L else SAMPLE_RATE * 20L
                        while (toneRunning && totalSamples < maxTotal) {
                            val sec = totalSamples.toDouble() / SAMPLE_RATE
                            val cycle = sec % 0.7
                            val active = cycle < 0.16 || (cycle in 0.24..0.40)
                            val freq = if (cycle < 0.20) 2480.0 else 3320.0
                            val ramp = if (safeRamp) ((sec / 3.5).coerceIn(0.18, 1.0)) else 1.0
                            val amp = if (active) (29000.0 * ramp) else 0.0
                            for (i in 0 until chunkSamples) {
                                val env = if (active) 1.0 else 0.0
                                val s = sin(phase) * amp * env
                                buf[i * 2] = (s * leftGain).toInt().coerceIn(-32767, 32767).toShort()
                                buf[i * 2 + 1] = (s * rightGain).toInt().coerceIn(-32767, 32767).toShort()
                                phase += (2.0 * PI * freq) / SAMPLE_RATE
                            }
                            track.write(buf, 0, buf.size)
                            totalSamples += chunkSamples
                        }
                    }

                    "test_left", "test_right", "test_stereo" -> {
                        val lg = if (mode == "test_right") 0f else 1f
                        val rg = if (mode == "test_left") 0f else 1f
                        writeConstantTone(track, 523.25, 1.8, lg, rg)
                    }

                    "test_bass" -> {
                        writeConstantTone(track, 65.0, 2.5, 1f, 1f, amplitude = 24000.0)
                    }

                    "test_sweep" -> {
                        val durationSec = 3.5
                        val total = (SAMPLE_RATE * durationSec).toInt()
                        val chunk = 1024
                        val buf = ShortArray(chunk * 2)
                        var written = 0
                        var phase = 0.0
                        val f0 = 80.0
                        val f1 = 8000.0
                        while (toneRunning && written < total) {
                            val n = minOf(chunk, total - written)
                            for (i in 0 until n) {
                                val t = (written + i).toDouble() / total
                                val freq = f0 * (f1 / f0).pow(t)
                                val fade = minOf(t * 20.0, (1.0 - t) * 20.0, 1.0)
                                val s = (sin(phase) * 18000.0 * fade).toInt().coerceIn(-32767, 32767).toShort()
                                buf[i * 2] = s
                                buf[i * 2 + 1] = s
                                phase += (2.0 * PI * freq) / SAMPLE_RATE
                            }
                            track.write(buf, 0, n * 2)
                            written += n
                        }
                    }
                }
            } catch (_: InterruptedException) {
            } finally {
                runCatching {
                    track.stop()
                    track.release()
                }
                if (maxVolume && mode.startsWith("find_")) {
                    runCatching { am.setStreamVolume(AudioManager.STREAM_MUSIC, previousVol, 0) }
                }
                toneRunning = false
            }
        }
    }

    private fun writeConstantTone(
        track: AudioTrack,
        freq: Double,
        durationSec: Double,
        leftGain: Float,
        rightGain: Float,
        amplitude: Double = 18000.0
    ) {
        val total = (SAMPLE_RATE * durationSec).toInt()
        val chunk = 1024
        val buf = ShortArray(chunk * 2)
        var written = 0
        var phase = 0.0
        while (toneRunning && written < total) {
            val n = minOf(chunk, total - written)
            for (i in 0 until n) {
                val t = (written + i).toDouble() / total
                val fade = minOf(t * 15.0, (1.0 - t) * 15.0, 1.0)
                val s = sin(phase) * amplitude * fade
                buf[i * 2] = (s * leftGain).toInt().coerceIn(-32767, 32767).toShort()
                buf[i * 2 + 1] = (s * rightGain).toInt().coerceIn(-32767, 32767).toShort()
                phase += (2.0 * PI * freq) / SAMPLE_RATE
            }
            track.write(buf, 0, n * 2)
            written += n
        }
    }

    fun releaseEffects() {
        runCatching { dynamicsProcessing?.release() }
        runCatching { equalizer?.release() }
        runCatching { bassBoost?.release() }
        runCatching { virtualizer?.release() }
        runCatching { loudnessEnhancer?.release() }
        dynamicsProcessing = null
        equalizer = null
        bassBoost = null
        virtualizer = null
        loudnessEnhancer = null
    }

    fun dispose() {
        stopTone()
        releaseEffects()
    }
}
