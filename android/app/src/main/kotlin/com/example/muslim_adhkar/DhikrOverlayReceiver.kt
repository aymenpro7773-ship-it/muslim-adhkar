package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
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

        val title = intent.getStringExtra("title") ?: "ذكر الله"
        val body = intent.getStringExtra("body") ?: ""

        val primary = intent.getIntExtra(
            "primaryColor", 0xFF0F766E.toInt()
        )
        val surface = intent.getIntExtra(
            "surfaceColor", Color.WHITE
        )
        val border = intent.getIntExtra(
            "borderColor", 0xFF2DD4BF.toInt()
        )
        val text = intent.getIntExtra(
            "textColor", 0xFF102A27.toInt()
        )

        showOverlay(
            context,
            title,
            body,
            primary,
            surface,
            border,
            text
        )
    }

    private fun showOverlay(
        context: Context,
        title: String,
        body: String,
        primary: Int,
        surface: Int,
        border: Int,
        text: Int
    ) {
        hideOverlay()

        val wm = context.getSystemService(
            Context.WINDOW_SERVICE
        ) as WindowManager

        windowManager = wm

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = (45 * context.resources.displayMetrics.density).toInt()
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(36, 28, 36, 20)
            background = GradientDrawable().apply {
                setColor(surface)
                cornerRadius = 32f
                setStroke(3, border)
            }
        }

        val titleView = TextView(context).apply {
            this.text = title
            textSize = 17f
            setTextColor(primary)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 16)
        }

        val bodyView = TextView(context).apply {
            this.text = body
            textSize = 15f
            setTextColor(text)
            gravity = Gravity.CENTER
            setPadding(4, 8, 4, 20)
        }

        val buttons = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }

        val close = Button(context).apply {
            this.text = "إغلاق"
            setOnClickListener {
                hideOverlay()
            }
        }

        val open = Button(context).apply {
            this.text = "فتح التطبيق"
            setOnClickListener {
                hideOverlay()

                val launch = context.packageManager
                    .getLaunchIntentForPackage(context.packageName)

                launch?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (launch != null) context.startActivity(launch)
            }
        }

        buttons.addView(close, LinearLayout.LayoutParams(0, 120, 1f))
        buttons.addView(open, LinearLayout.LayoutParams(0, 120, 1f))

        card.addView(titleView)
        card.addView(bodyView)
        card.addView(buttons)

        try {
            overlayView = card
            wm.addView(card, params)
        } catch (_: Exception) {
            overlayView = null
        }
    }
}
