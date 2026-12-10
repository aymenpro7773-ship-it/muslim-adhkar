package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class AdhanBootReceiver : BroadcastReceiver() {

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {
        val appContext = context.applicationContext

        when (intent.action) {

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {

                try {
                    val prayers =
                        AdhanScheduler.loadSavedPrayers(appContext)

                    if (prayers.size == 5) {
                        AdhanScheduler.scheduleAll(
                            appContext,
                            prayers
                        )
                    }
                } catch (e: Exception) {
                    Log.e(
                        "AdhanBootReceiver",
                        "Failed to restore prayer alarms",
                        e
                    )
                }

                try {
                    DhikrOverlayScheduler.restoreAll(appContext)
                } catch (e: Exception) {
                    Log.e(
                        "AdhanBootReceiver",
                        "Failed to restore dhikr overlay schedules",
                        e
                    )
                }
            }
        }
    }
}
