package com.example.muslim_adhkar

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

object AdhanScheduler {

    private const val PREFS = "adhan_schedule"
    private const val KEY_PRAYERS = "prayers"
    private const val REQUEST_BASE = 8500

    data class Prayer(
        val name: String,
        val hour: Int,
        val minute: Int
    )

    fun scheduleAll(
        context: Context,
        prayers: List<Prayer>
    ) {
        savePrayers(context, prayers)

        prayers.forEachIndexed { index, prayer ->
            schedulePrayer(context, prayer, index)
        }
    }

    fun schedulePrayer(
        context: Context,
        prayer: Prayer,
        index: Int
    ) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, prayer.hour)
            set(Calendar.MINUTE, prayer.minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)

            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        val intent = Intent(
            context,
            AdhanAlarmReceiver::class.java
        ).apply {
            putExtra(
                AdhanPlaybackService.EXTRA_PRAYER_NAME,
                prayer.name
            )

            putExtra(
                AdhanPlaybackService.EXTRA_PRAYER_TIME,
                String.format("%02d:%02d", prayer.hour, prayer.minute)
            )

            putExtra("prayer_index", index)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQUEST_BASE + index,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !alarmManager.canScheduleExactAlarms()
        ) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                calendar.timeInMillis,
                pendingIntent
            )
        } else {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                calendar.timeInMillis,
                pendingIntent
            )
        }
    }

    fun scheduleNextDay(
        context: Context,
        index: Int
    ) {
        val prayers = loadPrayers(context)

        if (index !in prayers.indices) return

        schedulePrayer(context, prayers[index], index)
    }

    fun cancelAll(context: Context) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (index in 0 until 5) {
            val intent = Intent(
                context,
                AdhanAlarmReceiver::class.java
            )

            val pendingIntent = PendingIntent.getBroadcast(
                context,
                REQUEST_BASE + index,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )

            alarmManager.cancel(pendingIntent)
        }
    }

    private fun savePrayers(
        context: Context,
        prayers: List<Prayer>
    ) {
        val data = prayers.joinToString(";") {
            "${it.name},${it.hour},${it.minute}"
        }

        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_PRAYERS, data)
            .apply()
    }

    private fun loadPrayers(context: Context): List<Prayer> {
        val data = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_PRAYERS, "") ?: ""

        if (data.isEmpty()) return emptyList()

        return data.split(";").mapNotNull { item ->
            val parts = item.split(",")

            if (parts.size != 3) return@mapNotNull null

            val hour = parts[1].toIntOrNull() ?: return@mapNotNull null
            val minute = parts[2].toIntOrNull() ?: return@mapNotNull null

            if (hour !in 0..23 || minute !in 0..59) {
                return@mapNotNull null
            }

            Prayer(parts[0], hour, minute)
        }
    }
}
