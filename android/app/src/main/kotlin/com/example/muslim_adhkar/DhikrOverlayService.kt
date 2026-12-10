package com.example.muslim_adhkar

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat

class DhikrOverlayService : Service() {

    companion object {
        const val ACTION_SHOW = "com.example.muslim_adhkar.SHOW_OVERLAY"
        const val ACTION_HIDE = "com.example.muslim_adhkar.HIDE_OVERLAY"
        private const val CHANNEL_ID = "azkari_overlay_service_channel"
        private const val NOTIF_ID = 7070
    }

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {
        ensureForegroundIfNeeded()

        when (intent?.action) {
            ACTION_SHOW -> {
                if (hasOverlayPermission()) {
                    showOverlay(intent)
                } else {
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                }
            }

            ACTION_HIDE -> {
                removeOverlay()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }

            else -> {
                if (overlayView == null) {
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                }
            }
        }

        return START_STICKY
    }

    private fun ensureForegroundIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "تنبيهات أذكاري العائمة",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "خدمة عرض التنبيه فوق التطبيقات"
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)

            val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
                .setContentTitle("أذكاري")
                .setContentText("عرض التنبيه")
                .setSmallIcon(R.mipmap.ic_launcher)
                .setOngoing(true)
                .setSilent(true)
                .build()

            startForeground(NOTIF_ID, notification)
        }
    }

    private fun hasOverlayPermission(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
    }

    private fun dp(value: Int): Int {
        return (value * resources.displayMetrics.density).toInt()
    }

    private fun iconGlyphFor(name: String): String {
        return when (name) {
            "نجمة" -> "✦"
            "مسبحة" -> "📿"
            "جرس" -> "🔔"
            "مسجد" -> "🕌"
            "هلال" -> "☾"
            else -> "☾"
        }
    }

    private fun showOverlay(intent: Intent) {
        removeOverlay()

        val title = intent.getStringExtra("title") ?: "ذكر الله"
        val body = intent.getStringExtra("body") ?: ""
        val shapeIndex = intent.getIntExtra("shapeIndex", 0)
        val placement = intent.getStringExtra("placement") ?: "وسط الشاشة"
        val iconShapeName = intent.getStringExtra("iconShapeName") ?: "هلال"
        val showOrnaments = intent.getBooleanExtra("showOrnaments", true)
        val allowLater = intent.getBooleanExtra("allowLater", false)
        val scale = intent.getDoubleExtra("scale", 1.0).coerceIn(0.75, 1.4).toFloat()

        val primaryColor = intent.getIntExtra(
            "primaryColor", 0xFF0F766E.toInt()
        )
        val surfaceColor = intent.getIntExtra(
            "surfaceColor", Color.WHITE
        )
        val borderColor = intent.getIntExtra(
            "borderColor", 0xFF2DD4BF.toInt()
        )
        val textColor = intent.getIntExtra(
            "textColor", 0xFF102A27.toInt()
        )

        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val verticalGravity = when (placement) {
            "أعلى الشاشة" -> Gravity.TOP
            "أسفل الشاشة" -> Gravity.BOTTOM
            else -> Gravity.CENTER_VERTICAL
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = verticalGravity or Gravity.CENTER_HORIZONTAL
            y = if (verticalGravity == Gravity.CENTER_VERTICAL) 0 else dp(45)
        }

        val radiusDp = when (shapeIndex) {
            0 -> 28
            1 -> 12
            2 -> 24
            3 -> 16
            else -> 20
        }

        val strokeDp = when (shapeIndex) {
            0, 1 -> 3
            else -> 2
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(
                dp((18 * scale).toInt()),
                dp((16 * scale).toInt()),
                dp((18 * scale).toInt()),
                dp((12 * scale).toInt())
            )

            background = GradientDrawable().apply {
                setColor(surfaceColor)
                cornerRadius = dp(radiusDp).toFloat()
                setStroke(dp(strokeDp), borderColor)
            }

            elevation = dp(12).toFloat()
        }

        val headerText = buildString {
            append(iconGlyphFor(iconShapeName))
            append("  ")
            append(title)
            if (showOrnaments) {
                append("  ✦")
            }
        }

        val titleView = TextView(this).apply {
            text = headerText
            textSize = 17f * scale
            setTextColor(primaryColor)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(8))
        }

        val bodyView = TextView(this).apply {
            text = body
            textSize = 15.5f * scale
            setTextColor(textColor)
            gravity = Gravity.CENTER
            setLineSpacing(dp(4).toFloat(), 1f)
            setPadding(dp(4), dp(5), dp(4), dp(12))
        }

        val buttons = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }

        val closeButton = Button(this).apply {
            text = "إغلاق"
            textSize = 13f * scale
            setOnClickListener {
                removeOverlay()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }

        buttons.addView(
            closeButton,
            LinearLayout.LayoutParams(0, dp(46), 1f)
        )

        if (allowLater) {
            val laterButton = Button(this).apply {
                text = "لاحقاً"
                textSize = 13f * scale
                setOnClickListener {
                    removeOverlay()
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                }
            }
            buttons.addView(
                laterButton,
                LinearLayout.LayoutParams(0, dp(46), 1f)
            )
        }

        val openButton = Button(this).apply {
            text = "فتح التطبيق"
            textSize = 13f * scale
            setOnClickListener {
                removeOverlay()

                packageManager.getLaunchIntentForPackage(packageName)?.let {
                    it.addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP
                    )
                    startActivity(it)
                }

                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }

        buttons.addView(
            openButton,
            LinearLayout.LayoutParams(0, dp(46), 1f)
        )

        card.addView(titleView)
        card.addView(bodyView)
        card.addView(buttons)

        try {
            overlayView = card
            wm.addView(card, params)
        } catch (_: Exception) {
            overlayView = null
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
        }
    }

    private fun removeOverlay() {
        val view = overlayView ?: return

        try {
            windowManager?.removeView(view)
        } catch (_: Exception) {
        } finally {
            overlayView = null
        }
    }

    override fun onDestroy() {
        removeOverlay()
        super.onDestroy()
    }
}
