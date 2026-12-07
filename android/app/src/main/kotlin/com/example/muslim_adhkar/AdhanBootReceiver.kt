package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AdhanBootReceiver : BroadcastReceiver() {

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {

        when (intent.action) {

            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {

                try {
                    // استعادة مواقيت الصلاة المحفوظة
                    val prayers = AdhanScheduler.loadSavedPrayers(context)

                    if (prayers.size == 5) {
                        AdhanScheduler.scheduleAll(
                            context,
                            prayers
                        )
                    }

                } catch (e: Exception) {
                    android.util.Log.e(
                        "AdhanBootReceiver",
                        "Failed to restore adhan alarms",
                        e
                    )
                }
            }
        }
    }
}
