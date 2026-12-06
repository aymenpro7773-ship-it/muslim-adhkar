package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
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
    }
}
