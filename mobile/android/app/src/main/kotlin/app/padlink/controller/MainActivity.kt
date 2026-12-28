package app.padlink.controller

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.net.wifi.WifiManager
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import kotlin.math.max

class MainActivity : FlutterActivity() {
    companion object {
        // Hardcoded destination so Dart cannot inject arbitrary intents or URLs.
        private const val SUPPORT_KOFI_URL = "https://ko-fi.com/lgprint"
    }

    private var multicastLock: WifiManager.MulticastLock? = null
    private var vibrator: android.os.Vibrator? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val preferences = getSharedPreferences("pulgapp", MODE_PRIVATE)
        MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, "pulgapp/preferences")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAll" -> result.success(preferences.all.mapValues { it.value?.toString() ?: "" })
                    "setString" -> {
                        val key = call.argument<String>("key")
                        val value = call.argument<String>("value")
                        if (key == null || value == null) result.error("invalid_arguments", "Expected key and value.", null)
                        else {
                            preferences.edit().putString(key, value).apply()
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, "pulgapp/wakelock")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enable" -> { window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); result.success(null) }
                    "disable" -> { window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON); result.success(null) }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, "pulgapp/multicast")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "acquire" -> { val wifi = applicationContext.getSystemService(WIFI_SERVICE) as WifiManager; multicastLock = wifi.createMulticastLock("pulgapp-discovery").apply { setReferenceCounted(false); acquire() }; result.success(null) }
                    "release" -> { multicastLock?.takeIf { it.isHeld }?.release(); multicastLock = null; result.success(null) }
                    else -> result.notImplemented()
                }
            }
        val activeVibrator = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
            val vibratorManager = getSystemService(android.content.Context.VIBRATOR_MANAGER_SERVICE) as android.os.VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(android.content.Context.VIBRATOR_SERVICE) as android.os.Vibrator
        }
        vibrator = activeVibrator
        MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, "pulgapp/vibrate")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "click", "heavyClick", "tick" -> {
                        var played = false
                        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
                            try {
                                val effectId = when (call.method) {
                                    "heavyClick" -> android.os.VibrationEffect.EFFECT_HEAVY_CLICK
                                    "tick" -> android.os.VibrationEffect.EFFECT_TICK
                                    else -> android.os.VibrationEffect.EFFECT_CLICK
                                }
                                activeVibrator.vibrate(android.os.VibrationEffect.createPredefined(effectId))
                                played = true
                            } catch (_: Exception) {
                                played = false
                            }
                        }
                        if (!played) {
                            val durationMs = when (call.method) {
                                "heavyClick" -> 16L
                                "tick" -> 8L
                                else -> 10L
                            }
                            val amplitude = when (call.method) {
                                "heavyClick" -> 140
                                "tick" -> 80
                                else -> 110
                            }
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                val amp = if (activeVibrator.hasAmplitudeControl()) amplitude else android.os.VibrationEffect.DEFAULT_AMPLITUDE
                                activeVibrator.vibrate(android.os.VibrationEffect.createOneShot(durationMs, amp))
                            } else {
                                @Suppress("DEPRECATION")
                                activeVibrator.vibrate(durationMs)
                            }
                        }
                        result.success(null)
                    }
                    "rumble" -> {
                        val low = (call.argument<Number>("lowFrequency")?.toInt() ?: 0).coerceIn(0, 255)
                        val high = (call.argument<Number>("highFrequency")?.toInt() ?: 0).coerceIn(0, 255)
                        if (low == 0 && high == 0) {
                            activeVibrator.cancel()
                        } else {
                            val amplitude = max(low, high).coerceIn(1, 255)
                            val durationMs = 60L
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                val amp = if (activeVibrator.hasAmplitudeControl()) amplitude else android.os.VibrationEffect.DEFAULT_AMPLITUDE
                                activeVibrator.vibrate(android.os.VibrationEffect.createOneShot(durationMs, amp))
                            } else {
                                @Suppress("DEPRECATION")
                                activeVibrator.vibrate(durationMs)
                            }
                        }
                        result.success(null)
                    }
                    "cancel" -> {
                        activeVibrator.cancel()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, "pulgapp/links")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openSupport" -> {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(SUPPORT_KOFI_URL)).apply {
                                addCategory(Intent.CATEGORY_BROWSABLE)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        multicastLock?.takeIf { it.isHeld }?.release()
        multicastLock = null
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
