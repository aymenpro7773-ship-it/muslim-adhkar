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
    textColor: Int
) {

    val data = JSONObject().apply {
        put("id", id)
        put("hour", hour)
        put("minute", minute)
        put("title", title)
        put("body", body)
        put("primaryColor", primaryColor)
        put("surfaceColor", surfaceColor)
        put("borderColor", borderColor)
        put("textColor", textColor)
    }

    context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        .edit()
        .putString(id.toString(), data.toString())
        .apply()

    scheduleNext(context, data)
}

private fun scheduleNext(
    context: Context,
    data: JSONObject
) {

    val id = data.getInt("id")
    val hour = data.getInt("hour")
    val minute = data.getInt("minute")

    val calendar = Calendar.getInstance().apply {
        set(Calendar.HOUR_OF_DAY, hour)
        set(Calendar.MINUTE, minute)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)

        if (timeInMillis <= System.currentTimeMillis()) {
            add(Calendar.DAY_OF_YEAR, 1)
        }
    }

    val intent = Intent(
        context,
        DhikrOverlayReceiver::class.java
    ).apply {
        putExtra("id", id)
        putExtra("title", data.getString("title"))
        putExtra("body", data.getString("body"))
        putExtra("remainingCount", 0)
        putExtra("primaryColor", data.getInt("primaryColor"))
        putExtra("surfaceColor", data.getInt("surfaceColor"))
        putExtra("borderColor", data.getInt("borderColor"))
        putExtra("textColor", data.getInt("textColor"))
    }

    val pendingIntent = PendingIntent.getBroadcast(
        context,
        id,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or
            PendingIntent.FLAG_IMMUTABLE
    )

    val alarmManager = context.getSystemService(
        Context.ALARM_SERVICE
    ) as AlarmManager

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
}

fun reschedule(context: Context, id: Int) {

    val prefs = context.getSharedPreferences(
        PREFS,
        Context.MODE_PRIVATE
    )

    val saved = prefs.getString(id.toString(), null) ?: return

    try {
        scheduleNext(context, JSONObject(saved))
    } catch (_: Exception) {
    }
}

fun cancel(context: Context, id: Int) {

    val intent = Intent(
        context,
        DhikrOverlayReceiver::class.java
    )

    val pendingIntent = PendingIntent.getBroadcast(
        context,
        id,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or
            PendingIntent.FLAG_IMMUTABLE
    )

    val alarmManager = context.getSystemService(
        Context.ALARM_SERVICE
    ) as AlarmManager

    alarmManager.cancel(pendingIntent)

    context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        .edit()
        .remove(id.toString())
        .apply()
}

fun restoreAll(context: Context) {

    val prefs = context.getSharedPreferences(
        PREFS,
        Context.MODE_PRIVATE
    )

    for (value in prefs.all.values) {
        try {
            val data = JSONObject(value.toString())
            scheduleNext(context, data)
        } catch (_: Exception) {
        }
    }
}

}
