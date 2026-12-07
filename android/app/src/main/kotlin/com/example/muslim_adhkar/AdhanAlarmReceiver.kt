package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat

class AdhanAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {

        val prayerName =
            intent.getStringExtra(
                AdhanPlaybackService.EXTRA_PRAYER_NAME
            ) ?: "الصلاة"

        val prayerTime =
            intent.getStringExtra(
                AdhanPlaybackService.EXTRA_PRAYER_TIME
            ) ?: ""

        val prayerIndex =
            intent.getIntExtra("prayer_index", -1)

        // تشغيل الأذان
        val serviceIntent = Intent(
            context,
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
                context,
                serviceIntent
            )
        } catch (_: Exception) {
        }

        // جدولة الصلاة لليوم التالي
        if (prayerIndex in 0..4) {
            AdhanScheduler.scheduleNextDay(
                context,
                prayerIndex
            )
        }
    }
}
