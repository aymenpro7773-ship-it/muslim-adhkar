package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class DhikrOverlayReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {

        val title = intent.getStringExtra("title") ?: "ذكر الله"
        val body = intent.getStringExtra("body") ?: ""

        val serviceIntent = Intent(
            context,
            DhikrOverlayService::class.java
        ).apply {

            action = DhikrOverlayService.ACTION_SHOW

            putExtra("title", title)
            putExtra("body", body)

            putExtra(
                "remainingCount",
                intent.getIntExtra("remainingCount", 0)
            )

            putExtra(
                "primaryColor",
                intent.getIntExtra(
                    "primaryColor",
                    0xFF0F766E.toInt()
                )
            )

            putExtra(
                "surfaceColor",
                intent.getIntExtra(
                    "surfaceColor",
                    0xFFFFFFFF.toInt()
                )
            )

            putExtra(
                "borderColor",
                intent.getIntExtra(
                    "borderColor",
                    0xFF2DD4BF.toInt()
                )
            )

            putExtra(
                "textColor",
                intent.getIntExtra(
                    "textColor",
                    0xFF102A27.toInt()
                )
            )
        }

        try {
            context.startService(serviceIntent)
        } catch (_: Exception) {
            // لا يتسبب تعذر عرض النافذة في إيقاف التطبيق.
        }
    }
}
