package com.leywin.groovy

import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Real device audio effects attached to the ExoPlayer audio session.
 * iOS has no equivalent system-wide effect chain for AVPlayer; the Dart layer
 * reports those features as unavailable on that platform.
 */
class EqualizerBridge : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "groovy/audio_effects"
    }

    private var sessionId: Int = 0
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "attach" -> result.success(attach((call.argument<Number>("sessionId") ?: 0).toInt()))
                "setEnabled" -> {
                    equalizer?.enabled = call.argument<Boolean>("enabled") ?: false
                    result.success(true)
                }
                "setBandLevel" -> {
                    val index = (call.argument<Number>("band") ?: 0).toInt()
                    val level = (call.argument<Number>("level") ?: 0).toInt()
                    equalizer?.setBandLevel(index.toShort(), level.toShort())
                    result.success(true)
                }
                "usePreset" -> {
                    val preset = (call.argument<Number>("preset") ?: 0).toInt()
                    val eq = equalizer
                    if (eq == null) {
                        result.success(null)
                    } else {
                        eq.usePreset(preset.toShort())
                        result.success(describe())
                    }
                }
                "setBassBoost" -> {
                    val strength = (call.argument<Number>("strength") ?: 0).toInt()
                    bassBoost?.setStrength(strength.toShort())
                    bassBoost?.enabled = strength > 0
                    result.success(true)
                }
                "setVirtualizer" -> {
                    val strength = (call.argument<Number>("strength") ?: 0).toInt()
                    virtualizer?.setStrength(strength.toShort())
                    virtualizer?.enabled = strength > 0
                    result.success(true)
                }
                "release" -> {
                    release()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("audio_effect_failed", e.message, null)
        }
    }

    private fun attach(session: Int): Map<String, Any?>? {
        if (session == 0) return null
        if (session == sessionId && equalizer != null) return describe()
        release()
        sessionId = session
        equalizer = try {
            Equalizer(0, session).also { it.enabled = false }
        } catch (_: Exception) {
            null
        }
        bassBoost = try {
            val effect = BassBoost(0, session)
            if (!effect.strengthSupported) {
                effect.release()
                null
            } else {
                effect.enabled = false
                effect
            }
        } catch (_: Exception) {
            null
        }
        virtualizer = try {
            val effect = Virtualizer(0, session)
            if (!effect.strengthSupported) {
                effect.release()
                null
            } else {
                effect.enabled = false
                effect
            }
        } catch (_: Exception) {
            null
        }
        if (equalizer == null) return null
        return describe()
    }

    private fun describe(): Map<String, Any?>? {
        val eq = equalizer ?: return null
        val range = eq.bandLevelRange
        val bands = (0 until eq.numberOfBands.toInt()).map { i ->
            mapOf(
                "index" to i,
                "centerFrequency" to eq.getCenterFreq(i.toShort()).toInt(),
                "minLevel" to range[0].toInt(),
                "maxLevel" to range[1].toInt(),
            )
        }
        val presets = (0 until eq.numberOfPresets.toInt()).map { i ->
            mapOf("index" to i, "name" to eq.getPresetName(i.toShort()))
        }
        val levels = (0 until eq.numberOfBands.toInt()).map { i ->
            eq.getBandLevel(i.toShort()).toInt()
        }
        return mapOf(
            "available" to true,
            "bands" to bands,
            "minLevel" to range[0].toInt(),
            "maxLevel" to range[1].toInt(),
            "presets" to presets,
            "bandLevels" to levels,
            "bassBoostAvailable" to (bassBoost != null),
            "virtualizerAvailable" to (virtualizer != null),
        )
    }

    fun release() {
        try { equalizer?.release() } catch (_: Exception) {}
        try { bassBoost?.release() } catch (_: Exception) {}
        try { virtualizer?.release() } catch (_: Exception) {}
        equalizer = null
        bassBoost = null
        virtualizer = null
        sessionId = 0
    }
}
