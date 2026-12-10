package com.example.muslim_adhkar

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

object AdhanScheduler {

    data class Prayer(
        val name: String,
        val hour: Int,
        val minute: Int
    )

    private const val PREFS = "adhan_schedule"
    private const val KEY_PRAYERS = "prayers"
    private const val REQUEST_CODE_BASE = 8500
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val VOLUMES_PREF_PREFIX = "flutter.azkari_adhan_volumes_v1_"

    fun scheduleAll(context: Context, prayers: List<Prayer>) {
        val appContext = context.applicationContext
        if (prayers.size != 5) return

        savePrayers(appContext, prayers)

        prayers.forEachIndexed { index, prayer ->
            schedulePrayer(appContext, index, prayer)
        }
    }

    fun restoreSavedPrayers(context: Context): Boolean {
        val appContext = context.applicationContext
        val saved = loadSavedPrayers(appContext)
        if (saved.size != 5) return false
        saved.forEachIndexed { index, prayer ->
            schedulePrayer(appContext, index, prayer)
        }
        return true
    }

    private fun schedulePrayer(
        context: Context,
        index: Int,
        prayer: Prayer
    ) {
        if (prayer.hour !in 0..23 || prayer.minute !in 0..59) return

        val appContext = context.applicationContext
        val alarmManager =
            appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()

        val calendar = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, prayer.hour)
            set(Calendar.MINUTE, prayer.minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)

            if (timeInMillis <= now) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        val pendingIntent = createPendingIntent(
            appContext,
            index,
            prayer
        )

        setAlarm(
            alarmManager,
            calendar.timeInMillis,
            pendingIntent
        )
    }

    fun scheduleNextDay(context: Context, prayerIndex: Int) {
        if (prayerIndex !in 0..4) return

        val appContext = context.applicationContext
        val prayers = loadSavedPrayers(appContext)
        if (prayers.size != 5) return

        val prayer = prayers[prayerIndex]
        val now = System.currentTimeMillis()

        val calendar = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, prayer.hour)
            set(Calendar.MINUTE, prayer.minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= now) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        val alarmManager =
            appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val pendingIntent = createPendingIntent(
            appContext,
            prayerIndex,
            prayer
        )

        setAlarm(
            alarmManager,
            calendar.timeInMillis,
            pendingIntent
        )
    }

    private fun resolveSavedVolume(context: Context, prayerName: String): Double {
        return try {
            val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val raw = prefs.all["$VOLUMES_PREF_PREFIX$prayerName"]
            val value = when (raw) {
                is Double -> raw
                is Float -> raw.toDouble()
                is Number -> raw.toDouble()
                is String -> raw.toDoubleOrNull()
                else -> 0.85
            }
            (value ?: 0.85).coerceIn(0.0, 1.0)
        } catch (_: Exception) {
            0.85
        }
    }

    private fun createPendingIntent(
        context: Context,
        index: Int,
        prayer: Prayer
    ): PendingIntent {
        val volume = resolveSavedVolume(context, prayer.name)
        val intent = Intent(
            context,
            AdhanAlarmReceiver::class.java
        ).apply {
            action = "com.example.muslim_adhkar.ADHAN_ALARM_$index"
            putExtra("prayer_name", prayer.name)
            putExtra(
                "prayer_time",
                String.format("%02d:%02d", prayer.hour, prayer.minute)
            )
            putExtra("prayer_index", index)
            putExtra("volume", volume)
        }

        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE_BASE + index,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun setAlarm(
        alarmManager: AlarmManager,
        time: Long,
        pendingIntent: PendingIntent
    ) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        time,
                        pendingIntent
                    )
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        time,
                        pendingIntent
                    )
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    time,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    time,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            try {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    time,
                    pendingIntent
                )
            } catch (_: Exception) {
            }
        } catch (_: Exception) {
        }
    }

    fun cancelAll(context: Context) {
        val appContext = context.applicationContext
        val alarmManager =
            appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (index in 0..4) {
            val intent = Intent(
                appContext,
                AdhanAlarmReceiver::class.java
            ).apply {
                action = "com.example.muslim_adhkar.ADHAN_ALARM_$index"
            }

            val pendingIntent = PendingIntent.getBroadcast(
                appContext,
                REQUEST_CODE_BASE + index,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

            try {
                alarmManager.cancel(pendingIntent)
            } catch (_: Exception) {
            }
        }
    }

    private fun savePrayers(
        context: Context,
        prayers: List<Prayer>
    ) {
        val data = prayers.joinToString(";") {
            "${it.name},${it.hour},${it.minute}"
        }

        context.getSharedPreferences(
            PREFS,
            Context.MODE_PRIVATE
        ).edit()
            .putString(KEY_PRAYERS, data)
            .apply()
    }

    fun loadSavedPrayers(context: Context): List<Prayer> {
        val data = context.getSharedPreferences(
            PREFS,
            Context.MODE_PRIVATE
        ).getString(KEY_PRAYERS, "") ?: ""

        if (data.isEmpty()) return emptyList()

        return data.split(";").mapNotNull { item ->
            val parts = item.split(",")
            if (parts.size != 3) return@mapNotNull null

            val hour = parts[1].toIntOrNull() ?: return@mapNotNull null
            val minute = parts[2].toIntOrNull() ?: return@mapNotNull null

            if (hour !in 0..23 || minute !in 0..59) {
                return@mapNotNull null
            }

            Prayer(
                name = parts[0],
                hour = hour,
                minute = minute
            )
        }
    }
}
