package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

class DhikrOverlayReceiver : BroadcastReceiver() {

    companion object {
        private var overlayView: View? = null
        private var windowManager: WindowManager? = null

        fun hideOverlay() {
            try {
                overlayView?.let {
                    windowManager?.removeView(it)
                }
            } catch (_: Exception) {
            } finally {
                overlayView = null
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !Settings.canDrawOverlays(context)
        ) return

        val body = (intent.getStringExtra("body") ?: "").trim()
        if (body.isEmpty()) return

        val sizeScale = intent.getFloatExtra("sizeScale", 1.0f).coerceIn(0.65f, 1.5f)
        val neonCyan = 0xFF00F5D4.toInt()
        val pureWhite = Color.WHITE
        val darkText = 0xFF0A192F.toInt()

        showOverlay(
            context = context,
            body = body,
            sizeScale = sizeScale,
            surface = pureWhite,
            border = neonCyan,
            text = darkText
        )
    }

    private fun showOverlay(
        context: Context,
        body: String,
        sizeScale: Float,
        surface: Int,
        border: Int,
        text: Int
    ) {
        hideOverlay()

        val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val density = context.resources.displayMetrics.density
        val screenWidthPx = context.resources.displayMetrics.widthPixels

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = (40 * density).toInt()
        }

        val lengthFactor = when {
            body.length <= 25 -> 1.15f
            body.length <= 70 -> 1.0f
            body.length <= 140 -> 0.88f
            else -> 0.78f
        }
        val dynamicTextSize = (15.5f * sizeScale * lengthFactor).coerceIn(12.5f, 24f)

        val padH = ((18f + (body.length.coerceAtMost(120) / 120f) * 10f) * sizeScale * density).toInt()
        val padV = ((10f + (body.length.coerceAtMost(120) / 120f) * 6f) * sizeScale * density).toInt()
        val maxCardWidth = (screenWidthPx * 0.88f).toInt()

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(padH, padV, padH, padV)
            background = GradientDrawable().apply {
                setColor(surface)
                cornerRadius = 999f * density
                setStroke((2.5f * density).toInt().coerceAtLeast(2), border)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                outlineSpotShadowColor = 0x8800F5D4.toInt()
                outlineAmbientShadowColor = 0x6600F5D4.toInt()
            }
            elevation = 10f * density
            setOnClickListener {
                hideOverlay()
            }
        }

        val bodyView = TextView(context).apply {
            this.text = body
            textSize = dynamicTextSize
            setTextColor(text)
            gravity = Gravity.CENTER
            maxWidth = maxCardWidth
            setLineSpacing(4f * density, 1.15f)
        }

        card.addView(
            bodyView,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        try {
            overlayView = card
            wm.addView(card, params)
        } catch (_: Exception) {
            overlayView = null
        }
    }
}
