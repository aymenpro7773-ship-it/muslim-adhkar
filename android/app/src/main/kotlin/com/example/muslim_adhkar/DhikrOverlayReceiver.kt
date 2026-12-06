package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class DhikrOverlayReceiver : BroadcastReceiver() {

override fun onReceive(context: Context, intent: Intent) {

    val title = intent.getStringExtra("title") ?: "ذكر الله"
    val body = intent.getStringExtra("body") ?: ""
    val remainingCount = intent.getIntExtra("remainingCount", 0)

    val primaryColor = intent.getIntExtra(
        "primaryColor",
        0xFF0F766E.toInt()
    )

    val surfaceColor = intent.getIntExtra(
        "surfaceColor",
        0xFFFFFFFF.toInt()
    )

    val borderColor = intent.getIntExtra(
        "borderColor",
        0xFF2DD4BF.toInt()
    )

    val textColor = intent.getIntExtra(
        "textColor",
        0xFF102A27.toInt()
    )

    val serviceIntent = Intent(
        context,
        DhikrOverlayService::class.java
    ).apply {
        action = DhikrOverlayService.ACTION_SHOW

        putExtra("title", title)
        putExtra("body", body)
        putExtra("remainingCount", remainingCount)
        putExtra("primaryColor", primaryColor)
        putExtra("surfaceColor", surfaceColor)
        putExtra("borderColor", borderColor)
        putExtra("textColor", textColor)
    }

    try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    } catch (_: Exception) {
        // يتعامل النظام مع تعذر تشغيل الخدمة دون إسقاط التطبيق.
    }
}

}
