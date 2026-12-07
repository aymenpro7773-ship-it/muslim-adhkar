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

        // =========================================
        // Floating Dhikr Channel
        // =========================================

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

                "showFloatingDhikr" -> {
                    val args = call.arguments as? Map<*, *>

                    if (args == null) {
                        result.error(
                            "INVALID_ARGUMENTS",
                            "بيانات الذكر غير صحيحة",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    if (!hasOverlayPermission()) {
                        pendingOverlay = args
                        requestDrawOverlayPermission()
                        result.success(false)
                    } else {
                        showFloatingService(args)
                        result.success(true)
                    }
                }

                "hideFloatingDhikr" -> {
                    hideFloatingService()
                    pendingOverlay = null
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        // =========================================
        // Adhan Channel
        // =========================================

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            adhanChannel
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                // تشغيل الأذان يدوياً
                "playAdhan" -> {

                    val prayerName =
                        call.argument<String>("prayerName") ?: "الصلاة"

                    val prayerTime =
                        call.argument<String>("prayerTime") ?: ""

                    val intent = Intent(
                        this,
                        AdhanPlaybackService::class.java
                    ).apply {

                        action = AdhanPlaybackService.ACTION_PLAY

                        putExtra(
                            AdhanPlaybackService.EXTRA_PRAYER_NAME,
                            prayerName
                        )

                        putExtra(
                            AdhanPlaybackService.EXTRA_PRAYER_TIME,
                            prayerTime
                        )
                    }

                    try {
                        ContextCompat.startForegroundService(
                            this,
                            intent
                        )

                        result.success(true)

                    } catch (e: Exception) {
                        result.error(
                            "ADHAN_START_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // إيقاف الأذان
                "stopAdhan" -> {

                    val intent = Intent(
                        this,
                        AdhanPlaybackService::class.java
                    ).apply {
                        action = AdhanPlaybackService.ACTION_STOP
                    }

                    startService(intent)

                    result.success(true)
                }

                // جدولة الصلوات الخمس
                "schedulePrayerTimes" -> {

                    val prayersData =
                        call.argument<List<Map<String, Any>>>("prayers")

                    if (prayersData == null || prayersData.size != 5) {
                        result.error(
                            "INVALID_PRAYERS",
                            "يجب إرسال مواقيت الصلوات الخمس",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    try {

                        val prayers = prayersData.map { item ->

                            val name = item["name"] as? String
                                ?: throw IllegalArgumentException(
                                    "اسم الصلاة غير موجود"
                                )

                            val hour = (item["hour"] as? Number)?.toInt()
                                ?: throw IllegalArgumentException(
                                    "ساعة الصلاة غير صحيحة"
                                )

                            val minute = (item["minute"] as? Number)?.toInt()
                                ?: throw IllegalArgumentException(
                                    "دقيقة الصلاة غير صحيحة"
                                )

                            require(hour in 0..23 && minute in 0..59)

                            AdhanScheduler.Prayer(
                                name = name,
                                hour = hour,
                                minute = minute
                            )
                        }

                        AdhanScheduler.cancelAll(this)

                        AdhanScheduler.scheduleAll(
                            this,
                            prayers
                        )

                        result.success(true)

                    } catch (e: Exception) {

                        result.error(
                            "SCHEDULE_ERROR",
                            e.message,
                            null
                        )
                    }
                }

                // إلغاء جميع مواعيد الأذان
                "cancelPrayerTimes" -> {

                    AdhanScheduler.cancelAll(this)

                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    // =========================================
    // Overlay Functions
    // =========================================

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

    private fun showFloatingService(args: Map<*, *>) {

        val intent = Intent(
            this,
            DhikrOverlayService::class.java
        ).apply {

            action = DhikrOverlayService.ACTION_SHOW

            putExtra(
                "title",
                args["title"]?.toString() ?: "ذكر الله"
            )

            putExtra(
                "body",
                args["body"]?.toString() ?: ""
            )

            putExtra(
                "primaryColor",
                (args["primaryColor"] as? Number)?.toInt()
                    ?: 0xFF0F766E.toInt()
            )

            putExtra(
                "surfaceColor",
                (args["surfaceColor"] as? Number)?.toInt()
                    ?: android.graphics.Color.WHITE
            )

            putExtra(
                "borderColor",
                (args["borderColor"] as? Number)?.toInt()
                    ?: 0xFF2DD4BF.toInt()
            )

            putExtra(
                "textColor",
                (args["textColor"] as? Number)?.toInt()
                    ?: 0xFF102A27.toInt()
            )
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun hideFloatingService() {

        val intent = Intent(
            this,
            DhikrOverlayService::class.java
        ).apply {

            action = DhikrOverlayService.ACTION_HIDE
        }

        startService(intent)
    }

    override fun onResume() {
        super.onResume()

        if (hasOverlayPermission()) {

            pendingOverlay?.let {

                showFloatingService(it)

                pendingOverlay = null
            }
        }
    }
}
