package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.content.ContextCompat

class AdhanAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {

        val prayerName =
            intent.getStringExtra("prayer_name") ?: "الصلاة"

        val prayerTime =
            intent.getStringExtra("prayer_time") ?: ""

        val prayerIndex =
            intent.getIntExtra("prayer_index", -1)

        try {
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

            ContextCompat.startForegroundService(
                context,
                serviceIntent
            )

            if (prayerIndex in 0..4) {
                AdhanScheduler.scheduleNextDay(
                    context,
                    prayerIndex
                )
            }

        } catch (e: Exception) {
            Log.e(
                "AdhanAlarmReceiver",
                "Failed to start Adhan",
                e
            )
        }
    }
}
