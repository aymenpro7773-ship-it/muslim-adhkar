package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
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
        private val mainHandler = Handler(Looper.getMainLooper())
        private var autoDismissRunnable: Runnable? = null

        fun hideOverlay() {
            autoDismissRunnable?.let { mainHandler.removeCallbacks(it) }
            autoDismissRunnable = null
            try {
                overlayView?.let { view ->
                    windowManager?.removeView(view)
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

        // إيقاف أي بطاقة كبيرة قديمة من DhikrOverlayService قبل عرض الإشعار الصغير
        try {
            val stopServiceIntent = Intent(context, DhikrOverlayService::class.java).apply {
                action = DhikrOverlayService.ACTION_HIDE
            }
            context.startService(stopServiceIntent)
        } catch (_: Exception) {
        }

        val rawBody = (intent.getStringExtra("body") ?: "").trim()
        val rawTitle = (intent.getStringExtra("title") ?: "").trim()
        val body = if (rawBody.isNotEmpty()) rawBody else rawTitle
        if (body.isEmpty()) return

        val extras = intent.extras
        val rawScale = when {
            extras == null -> 1.0f
            extras.containsKey("sizeScale") -> when (val v = extras.get("sizeScale")) {
                is Float -> v
                is Double -> v.toFloat()
                is Int -> v.toFloat()
                else -> 1.0f
            }
            extras.containsKey("scale") -> when (val v = extras.get("scale")) {
                is Double -> v.toFloat()
                is Float -> v
                is Int -> v.toFloat()
                else -> 1.0f
            }
            else -> 1.0f
        }

        val normalizedScale = if (rawScale > 3.0f) rawScale / 100f else rawScale
        val sizeScale = normalizedScale.coerceIn(0.65f, 1.35f)

        val shapeIndex = intent.getIntExtra("shapeIndex", 0)
        val placement = intent.getStringExtra("placement") ?: "أعلى الشاشة"
        val colorName = intent.getStringExtra("colorName") ?: "فيروزي"
        val decorated = intent.getBooleanExtra("decoration", true)
        val durationSeconds = intent.getIntExtra("durationSeconds", 12).coerceIn(3, 300)

        val extraBorder = intent.getIntExtra("borderColor", 0)
        val accentColor = if (extraBorder != 0) {
            extraBorder
        } else {
            resolveColor(colorName)
        }

        val surfaceColor = intent.getIntExtra("surfaceColor", Color.WHITE)
        val textColor = intent.getIntExtra("textColor", 0xFF0A192F.toInt())

        showOverlay(
            context = context,
            body = body,
            sizeScale = sizeScale,
            shapeIndex = shapeIndex,
            placement = placement,
            decorated = decorated,
            durationSeconds = durationSeconds,
            surface = surfaceColor,
            border = accentColor,
            text = textColor
        )
    }

    private fun resolveColor(colorName: String): Int {
        return when (colorName) {
            "زمردي" -> 0xFF10B981.toInt()
            "كحلي" -> 0xFF3B82F6.toInt()
            "ذهبي" -> 0xFFD97706.toInt()
            "فيروزي" -> 0xFF14B8A6.toInt()
            else -> 0xFF14B8A6.toInt()
        }
    }

    private fun resolveGravity(placement: String, density: Float): Pair<Int, Int> {
        return when (placement) {
            "وسط الشاشة" -> Pair(Gravity.CENTER, 0)
            "أسفل الشاشة" -> Pair(Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL, (64 * density).toInt())
            else -> Pair(Gravity.TOP or Gravity.CENTER_HORIZONTAL, (40 * density).toInt())
        }
    }

    private fun resolveCornerRadii(shapeIndex: Int, density: Float): FloatArray {
        return when (shapeIndex) {
            0 -> FloatArray(8) { 999f * density }
            1 -> FloatArray(8) { 18f * density }
            2 -> FloatArray(8) { 10f * density }
            3 -> floatArrayOf(
                10f * density, 10f * density,
                22f * density, 22f * density,
                22f * density, 22f * density,
                10f * density, 10f * density
            )
            else -> FloatArray(8) { 24f * density }
        }
    }

    private fun showOverlay(
        context: Context,
        body: String,
        sizeScale: Float,
        shapeIndex: Int,
        placement: String,
        decorated: Boolean,
        durationSeconds: Int,
        surface: Int,
        border: Int,
        text: Int
    ) {
        hideOverlay()

        val appContext = context.applicationContext
        val wm = appContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val density = appContext.resources.displayMetrics.density
        val screenWidthPx = appContext.resources.displayMetrics.widthPixels

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val (targetGravity, targetYOffset) = resolveGravity(placement, density)

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = targetGravity
            y = targetYOffset
        }

        val lengthFactor = when {
            body.length <= 25 -> 1.15f
            body.length <= 70 -> 1.0f
            body.length <= 140 -> 0.88f
            else -> 0.78f
        }
        val dynamicTextSize = (15.0f * sizeScale * lengthFactor).coerceIn(12.0f, 22f)

        val padH = ((16f + (body.length.coerceAtMost(120) / 120f) * 8f) * sizeScale * density).toInt()
        val padV = ((9f + (body.length.coerceAtMost(120) / 120f) * 5f) * sizeScale * density).toInt()
        val maxCardWidth = (screenWidthPx * 0.88f).toInt()

        val card = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(padH, padV, padH, padV)
            background = GradientDrawable().apply {
                setColor(surface)
                cornerRadii = resolveCornerRadii(shapeIndex, density)
                setStroke(
                    ((if (decorated) 2.5f else 1.2f) * density).toInt().coerceAtLeast(1),
                    border
                )
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val shadowAlpha = if (decorated) 0x88000000.toInt() else 0x33000000.toInt()
                val shadowColor = (border and 0x00FFFFFF) or shadowAlpha
                outlineSpotShadowColor = shadowColor
                outlineAmbientShadowColor = shadowColor
            }
            elevation = (if (decorated) 10f else 4f) * density
            setOnClickListener {
                hideOverlay()
            }
        }

        val bodyView = TextView(appContext).apply {
            this.text = body
            textSize = dynamicTextSize
            setTextColor(text)
            typeface = Typeface.create(Typeface.SANS_SERIF, if (decorated) Typeface.BOLD else Typeface.NORMAL)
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

            val dismissTask = Runnable { hideOverlay() }
            autoDismissRunnable = dismissTask
            mainHandler.postDelayed(dismissTask, durationSeconds * 1000L)
        } catch (_: Exception) {
            hideOverlay()
        }
    }
}
