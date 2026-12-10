package com.example.muslim_adhkar

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.util.Calendar

object DhikrOverlayScheduler {

    private const val PREFS = "dhikr_overlay_schedule"

    fun schedule(
        context: Context,
        id: Int,
        hour: Int,
        minute: Int,
        title: String,
        body: String,
        primaryColor: Int,
        surfaceColor: Int,
        borderColor: Int,
        textColor: Int,
        isCompact: Boolean = false,
        style: String = if (isCompact) "compact" else "standard",
        placement: String = if (isCompact) "أعلى الشاشة" else "وسط الشاشة",
        shapeIndex: Int = 0,
        iconShapeName: String = "هلال",
        showOrnaments: Boolean = true,
        allowLater: Boolean = false,
        scale: Double = 1.0,
        durationSeconds: Int = 12,
        overlayType: String = "compact",
        sectionKey: String = "",
        audioAsset: String = "",
        dayOfWeek: Int = 0,
        isWird: Boolean = false
    ) {
        val appContext = context.applicationContext
        val data = JSONObject().apply {
            put("id", id)
            put("hour", hour.coerceIn(0, 23))
            put("minute", minute.coerceIn(0, 59))
            put("title", title)
            put("body", body)
            put("primaryColor", primaryColor)
            put("surfaceColor", surfaceColor)
            put("borderColor", borderColor)
            put("textColor", textColor)
            put("isCompact", isCompact)
            put("style", style)
            put("placement", placement)
            put("shapeIndex", shapeIndex.coerceIn(0, 4))
            put("iconShapeName", iconShapeName)
            put("showOrnaments", showOrnaments)
            put("allowLater", allowLater)
            put("scale", scale.coerceIn(0.65, 1.4))
            put("durationSeconds", durationSeconds.coerceIn(3, 300))
            put("overlayType", overlayType)
            put("sectionKey", sectionKey)
            put("audioAsset", audioAsset)
            put("dayOfWeek", dayOfWeek)
            put("isWird", isWird)
        }

        appContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(id.toString(), data.toString())
            .apply()

        scheduleNext(appContext, data)
    }

    private fun scheduleNext(
        context: Context,
        data: JSONObject
    ) {
        val appContext = context.applicationContext
        val id = data.optInt("id", 8150)
        val hour = data.optInt("hour", 8).coerceIn(0, 23)
        val minute = data.optInt("minute", 0).coerceIn(0, 59)
        val now = System.currentTimeMillis()

        val calendar = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)

            val weeklyDay = data.optInt("dayOfWeek", 0)
            if (weeklyDay in Calendar.SUNDAY..Calendar.SATURDAY) {
                set(Calendar.DAY_OF_WEEK, weeklyDay)
                var guard = 0
                while (timeInMillis <= now && guard < 10) {
                    add(Calendar.WEEK_OF_YEAR, 1)
                    guard++
                }
            } else if (timeInMillis <= now) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        val isCompact = data.optBoolean("isCompact", false)
        val style = data.optString("style", if (isCompact) "compact" else "standard")
        val placement = data.optString(
            "placement",
            if (isCompact) "أعلى الشاشة" else "وسط الشاشة"
        )

        val intent = Intent(
            appContext,
            DhikrOverlayReceiver::class.java
        ).apply {
            action = "com.example.muslim_adhkar.OVERLAY_ALARM_$id"
            putExtra("id", id)
            putExtra("title", data.optString("title", "ذكر الله"))
            putExtra("body", data.optString("body", ""))
            putExtra("remainingCount", 0)
            putExtra("primaryColor", data.optInt("primaryColor", 0xFF0F766E.toInt()))
            putExtra("surfaceColor", data.optInt("surfaceColor", 0xFFFFFFFF.toInt()))
            putExtra("borderColor", data.optInt("borderColor", 0xFF2DD4BF.toInt()))
            putExtra("textColor", data.optInt("textColor", 0xFF102A27.toInt()))
            putExtra("isCompact", isCompact)
            putExtra("compact", isCompact)
            putExtra("smallNotification", isCompact)
            putExtra("style", style)
            putExtra("mode", style)
            putExtra("placement", placement)
            putExtra("shapeIndex", data.optInt("shapeIndex", 0))
            putExtra("iconShapeName", data.optString("iconShapeName", "هلال"))
            putExtra("showOrnaments", data.optBoolean("showOrnaments", true))
            putExtra("allowLater", data.optBoolean("allowLater", false))
            putExtra("scale", data.optDouble("scale", 1.0))
            putExtra("durationSeconds", data.optInt("durationSeconds", 12))
            putExtra("overlayType", data.optString("overlayType", "compact"))
            putExtra("sectionKey", data.optString("sectionKey", ""))
            putExtra("audioAsset", data.optString("audioAsset", ""))
            putExtra("dayOfWeek", data.optInt("dayOfWeek", 0))
            putExtra("isWird", data.optBoolean("isWird", false))
        }

        val pendingIntent = PendingIntent.getBroadcast(
            appContext,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        val alarmManager = appContext.getSystemService(
            Context.ALARM_SERVICE
        ) as AlarmManager

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                !alarmManager.canScheduleExactAlarms()
            ) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    calendar.timeInMillis,
                    pendingIntent
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    calendar.timeInMillis,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    calendar.timeInMillis,
                    pendingIntent
                )
            }
        } catch (_: Exception) {
            try {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    calendar.timeInMillis,
                    pendingIntent
                )
            } catch (_: Exception) {
            }
        }
    }

    fun reschedule(context: Context, id: Int) {
        val appContext = context.applicationContext
        val prefs = appContext.getSharedPreferences(
            PREFS,
            Context.MODE_PRIVATE
        )

        val saved = prefs.getString(id.toString(), null) ?: return

        try {
            scheduleNext(appContext, JSONObject(saved))
        } catch (_: Exception) {
        }
    }

    fun cancel(context: Context, id: Int) {
        val appContext = context.applicationContext
        val intent = Intent(
            appContext,
            DhikrOverlayReceiver::class.java
        ).apply {
            action = "com.example.muslim_adhkar.OVERLAY_ALARM_$id"
        }

        val pendingIntent = PendingIntent.getBroadcast(
            appContext,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        val alarmManager = appContext.getSystemService(
            Context.ALARM_SERVICE
        ) as AlarmManager

        try {
            alarmManager.cancel(pendingIntent)
        } catch (_: Exception) {
        }

        appContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .remove(id.toString())
            .apply()
    }

    fun restoreAll(context: Context) {
        val appContext = context.applicationContext
        val prefs = appContext.getSharedPreferences(
            PREFS,
            Context.MODE_PRIVATE
        )

        for (value in prefs.all.values) {
            try {
                val data = JSONObject(value.toString())
                scheduleNext(appContext, data)
            } catch (_: Exception) {
            }
        }
    }
}
