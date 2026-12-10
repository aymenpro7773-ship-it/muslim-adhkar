package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.content.ContextCompat

class AdhanAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val appContext = context.applicationContext

        val prayerName =
            intent.getStringExtra("prayer_name") ?: "الصلاة"

        val prayerTime =
            intent.getStringExtra("prayer_time") ?: ""

        val prayerIndex =
            intent.getIntExtra("prayer_index", -1)

        val volume = intent.getDoubleExtra("volume", 0.85).coerceIn(0.0, 1.0)

        try {
            val serviceIntent = Intent(
                appContext,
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

                putExtra("volume", volume)
            }

            ContextCompat.startForegroundService(
                appContext,
                serviceIntent
            )
        } catch (e: Exception) {
            Log.e(
                "AdhanAlarmReceiver",
                "Failed to start Adhan playback service",
                e
            )
        }

        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(appContext)) {
                val overlayIntent = Intent(
                    appContext,
                    DhikrOverlayService::class.java
                ).apply {
                    action = DhikrOverlayService.ACTION_SHOW
                    putExtra(
                        "title",
                        if (prayerTime.isNotEmpty()) "أذان $prayerName ($prayerTime)" else "أذان $prayerName"
                    )
                    putExtra(
                        "body",
                        "حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ\nاستعد للصلاة واغتنم أجر الوقت والذكر."
                    )
                    putExtra("iconShapeName", "مسجد")
                    putExtra("placement", "أعلى الشاشة")
                }

                ContextCompat.startForegroundService(
                    appContext,
                    overlayIntent
                )
            }
        } catch (e: Exception) {
            Log.e(
                "AdhanAlarmReceiver",
                "Failed to show Adhan overlay",
                e
            )
        }

        try {
            if (prayerIndex in 0..4) {
                AdhanScheduler.scheduleNextDay(
                    appContext,
                    prayerIndex
                )
            }
        } catch (e: Exception) {
            Log.e(
                "AdhanAlarmReceiver",
                "Failed to schedule next day Adhan",
                e
            )
        }
    }
}
