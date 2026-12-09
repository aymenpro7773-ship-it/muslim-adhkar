package com.example.muslim_adhkar

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val overlayChannel = "muslim_adhkar/overlay_channel"
    private val adhanChannel = "muslim_adhkar/adhan_channel"

    private var pendingOverlay: Map<*, *>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            overlayChannel
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestOverlayPermission" -> {
                    if (hasOverlayPermission()) {
                        result.success(true)
                    } else {
                        requestDrawOverlayPermission()
                        result.success(false)
                    }
                }

                "showCompactNotification",
                "showSmallNotification",
                "showPrimaryNotification",
                "showFloatingDhikr",
                "showAdhanOverlay",
                "showFloatingAdhan",
                "showOverlayAlert" -> {
                    val args = call.arguments as? Map<*, *>
                    if (args == null) {
                        result.error(
                            "INVALID_ARGUMENTS",
                            "بيانات الذكر غير صحيحة",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    val enrichedArgs = if (
                        call.method == "showCompactNotification" ||
                        call.method == "showSmallNotification"
                    ) {
                        args.toMutableMap().apply {
                            putIfAbsent("isCompact", true)
                            putIfAbsent("style", "compact")
                        }
                    } else {
                        args
                    }

                    if (!hasOverlayPermission()) {
                        pendingOverlay = enrichedArgs
                        requestDrawOverlayPermission()
                        result.success(false)
                    } else {
                        dispatchOverlay(enrichedArgs)
                        result.success(true)
                    }
                }

                "hideFloatingDhikr",
                "hideOverlay",
                "stopOverlayService",
                "hideAdhanOverlay",
                "hideFloatingAdhan" -> {
                    hideFloatingService()
                    DhikrOverlayReceiver.hideOverlay()
                    pendingOverlay = null
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            adhanChannel
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "playAdhan", "playAdhanAudio" -> {
                    val prayerName =
                        call.argument<String>("prayerName") ?: "الصلاة"
                    val prayerTime =
                        call.argument<String>("prayerTime") ?: ""
                    val volume = (call.argument<Number>("volume")?.toDouble() ?: 0.85)
                        .coerceIn(0.0, 1.0)

                    val intent = Intent(
                        this,
                        AdhanPlaybackService::class.java
                    ).apply {
                        action = AdhanPlaybackService.ACTION_PLAY
                        putExtra(AdhanPlaybackService.EXTRA_PRAYER_NAME, prayerName)
                        putExtra(AdhanPlaybackService.EXTRA_PRAYER_TIME, prayerTime)
                        putExtra("volume", volume)
                    }

                    try {
                        ContextCompat.startForegroundService(this, intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ADHAN_START_ERROR", e.message, null)
                    }
                }

                "stopAdhan", "stopAdhanAudio", "onAdhanDismissed" -> {
                    val intent = Intent(
                        this,
                        AdhanPlaybackService::class.java
                    ).apply {
                        action = AdhanPlaybackService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(true)
                }

                "onAdhanTriggered" -> {
                    result.success(true)
                }

                "schedulePrayerTimes" -> {
                    val rawList = call.argument<List<*>>("prayers")
                    if (rawList == null || rawList.size != 5) {
                        result.error(
                            "INVALID_PRAYERS",
                            "يجب إرسال مواقيت الصلوات الخمس",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    try {
                        val prayers = rawList.map { rawItem ->
                            val item = rawItem as? Map<*, *>
                                ?: throw IllegalArgumentException("بيانات صلاة غير صحيحة")
                            val name = item["name"] as? String
                                ?: throw IllegalArgumentException("اسم الصلاة غير موجود")
                            val hour = (item["hour"] as? Number)?.toInt()
                                ?: throw IllegalArgumentException("ساعة الصلاة غير صحيحة")
                            val minute = (item["minute"] as? Number)?.toInt()
                                ?: throw IllegalArgumentException("دقيقة الصلاة غير صحيحة")
                            require(hour in 0..23 && minute in 0..59)
                            AdhanScheduler.Prayer(
                                name = name,
                                hour = hour,
                                minute = minute
                            )
                        }

                        AdhanScheduler.cancelAll(this)
                        AdhanScheduler.scheduleAll(this, prayers)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SCHEDULE_ERROR", e.message, null)
                    }
                }

                "cancelPrayerTimes" -> {
                    AdhanScheduler.cancelAll(this)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun hasOverlayPermission(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
    }

    private fun requestDrawOverlayPermission() {
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !Settings.canDrawOverlays(this)
        ) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivity(intent)
        }
    }

    private fun resolveColorsFromName(colorName: String): IntArray {
        return when (colorName) {
            "زمردي" -> intArrayOf(
                0xFF10B981.toInt(),
                0xFFFFFFFF.toInt(),
                0xFF10B981.toInt(),
                0xFF062E22.toInt()
            )
            "فيروزي" -> intArrayOf(
                0xFF14B8A6.toInt(),
                0xFFFFFFFF.toInt(),
                0xFF2DD4BF.toInt(),
                0xFF0F2926.toInt()
            )
            "كحلي" -> intArrayOf(
                0xFF2563EB.toInt(),
                0xFFFFFFFF.toInt(),
                0xFF3B82F6.toInt(),
                0xFF0F172A.toInt()
            )
            else -> intArrayOf(
                0xFFF59E0B.toInt(),
                0xFFFFFFFF.toInt(),
                0xFFF5B014.toInt(),
                0xFF1E1B12.toInt()
            )
        }
    }

    private fun isCompactRequest(args: Map<*, *>): Boolean {
        if (args["isCompact"] == true ||
            args["compact"] == true ||
            args["smallNotification"] == true
        ) {
            return true
        }
        val style = args["style"]?.toString()?.lowercase()
            ?: args["mode"]?.toString()?.lowercase()
            ?: args["notificationStyle"]?.toString()?.lowercase()
            ?: ""
        return style == "compact" || style == "small" || style == "صغير"
    }

    private fun dispatchOverlay(args: Map<*, *>) {
        if (isCompactRequest(args)) {
            showCompactReceiver(args)
        } else {
            showFloatingService(args)
        }
    }

    private fun showCompactReceiver(args: Map<*, *>) {
        val colorName = args["colorName"]?.toString() ?: "فيروزي"
        val palette = resolveColorsFromName(colorName)
        val rawScale = (args["sizeScale"] as? Number)?.toFloat()
            ?: (args["scale"] as? Number)?.toFloat()
            ?: 1.0f

        val intent = Intent(this, DhikrOverlayReceiver::class.java).apply {
            putExtra("title", args["title"]?.toString() ?: "ذكر الله")
            putExtra("body", args["body"]?.toString() ?: "")
            putExtra("shapeIndex", (args["shapeIndex"] as? Number)?.toInt() ?: 0)
            putExtra("placement", args["placement"]?.toString() ?: "أعلى الشاشة")
            putExtra("colorName", colorName)
            putExtra("sizeScale", rawScale)
            putExtra("scale", rawScale.toDouble())
            putExtra(
                "decoration",
                (args["decoration"] as? Boolean)
                    ?: (args["showOrnaments"] as? Boolean)
                    ?: true
            )
            putExtra(
                "durationSeconds",
                (args["durationSeconds"] as? Number)?.toInt() ?: 12
            )
            putExtra(
                "surfaceColor",
                (args["surfaceColor"] as? Number)?.toInt() ?: palette[1]
            )
            putExtra(
                "borderColor",
                (args["borderColor"] as? Number)?.toInt() ?: palette[2]
            )
            putExtra(
                "textColor",
                (args["textColor"] as? Number)?.toInt() ?: palette[3]
            )
        }

        sendBroadcast(intent)
    }

    private fun showFloatingService(args: Map<*, *>) {
        val colorName = args["colorName"]?.toString() ?: "ذهبي"
        val palette = resolveColorsFromName(colorName)

        val rawScale = (args["sizeScale"] as? Number)?.toDouble()
            ?: (args["scale"] as? Number)?.toDouble()
            ?: 1.0

        val intent = Intent(this, DhikrOverlayService::class.java).apply {
            action = DhikrOverlayService.ACTION_SHOW
            putExtra("title", args["title"]?.toString() ?: "ذكر الله")
            putExtra("body", args["body"]?.toString() ?: "")
            putExtra("shapeIndex", (args["shapeIndex"] as? Number)?.toInt() ?: 0)
            putExtra("placement", args["placement"]?.toString() ?: "وسط الشاشة")
            putExtra("colorName", colorName)
            putExtra("iconShapeName", args["iconShapeName"]?.toString() ?: "هلال")
            putExtra("fontFamily", args["fontFamily"]?.toString() ?: "Amiri")
            putExtra("scale", rawScale)
            putExtra(
                "showOrnaments",
                (args["decoration"] as? Boolean)
                    ?: (args["showOrnaments"] as? Boolean)
                    ?: true
            )
            putExtra("allowLater", (args["isWird"] as? Boolean) ?: (args["allowLater"] as? Boolean) ?: false)
            putExtra(
                "primaryColor",
                (args["primaryColor"] as? Number)?.toInt() ?: palette[0]
            )
            putExtra(
                "surfaceColor",
                (args["surfaceColor"] as? Number)?.toInt() ?: palette[1]
            )
            putExtra(
                "borderColor",
                (args["borderColor"] as? Number)?.toInt() ?: palette[2]
            )
            putExtra(
                "textColor",
                (args["textColor"] as? Number)?.toInt() ?: palette[3]
            )
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun hideFloatingService() {
        val intent = Intent(this, DhikrOverlayService::class.java).apply {
            action = DhikrOverlayService.ACTION_HIDE
        }
        startService(intent)
    }

    override fun onResume() {
        super.onResume()
        if (hasOverlayPermission()) {
            pendingOverlay?.let {
                dispatchOverlay(it)
                pendingOverlay = null
            }
        }
    }
}
