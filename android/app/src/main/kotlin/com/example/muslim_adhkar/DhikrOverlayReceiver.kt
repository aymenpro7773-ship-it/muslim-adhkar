package com.example.muslim_adhkar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import org.json.JSONObject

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
        val appContext = context.applicationContext

        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            DhikrOverlayScheduler.restoreAll(appContext)
            return
        }

        val scheduledId = intent.getIntExtra("id", -1)
        if (scheduledId >= 0) {
            DhikrOverlayScheduler.reschedule(appContext, scheduledId)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !Settings.canDrawOverlays(appContext)
        ) return

        try {
            val stopServiceIntent = Intent(appContext, DhikrOverlayService::class.java).apply {
                action = DhikrOverlayService.ACTION_HIDE
            }
            appContext.startService(stopServiceIntent)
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
        val title = intent.getStringExtra("title") ?: "ذكر الله"
        val overlayType = intent.getStringExtra("overlayType") ?: "compact"
        val sectionKey = intent.getStringExtra("sectionKey") ?: ""
        val audioAsset = intent.getStringExtra("audioAsset") ?: ""
        val isWird = intent.getBooleanExtra("isWird", false)

        playConfiguredFeedback(appContext)

        showOverlay(
            context = appContext,
            title = title,
            body = body,
            sizeScale = sizeScale,
            shapeIndex = shapeIndex,
            placement = placement,
            decorated = decorated,
            durationSeconds = durationSeconds,
            surface = surfaceColor,
            border = accentColor,
            text = textColor,
            overlayType = overlayType,
            sectionKey = sectionKey,
            audioAsset = audioAsset,
            isWird = isWird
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
        title: String,
        body: String,
        sizeScale: Float,
        shapeIndex: Int,
        placement: String,
        decorated: Boolean,
        durationSeconds: Int,
        surface: Int,
        border: Int,
        text: Int,
        overlayType: String,
        sectionKey: String,
        audioAsset: String,
        isWird: Boolean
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
        val isCircle = overlayType == "circle"

        val card = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            gravity = Gravity.CENTER
            setPadding(
                if (isCircle) (24 * density).toInt() else padH,
                if (isCircle) (22 * density).toInt() else padV,
                if (isCircle) (24 * density).toInt() else padH,
                if (isCircle) (22 * density).toInt() else padV
            )
            background = GradientDrawable().apply {
                setColor(surface)
                if (isCircle) shape = GradientDrawable.OVAL
                else cornerRadii = resolveCornerRadii(shapeIndex, density)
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
                if (!isWird) hideOverlay()
            }
        }

        val titleView = TextView(appContext).apply {
            this.text = title
            textSize = (if (isCircle) 18f else dynamicTextSize) * sizeScale
            setTextColor(border)
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            gravity = Gravity.CENTER
            maxWidth = maxCardWidth
        }

        val bodyView = TextView(appContext).apply {
            this.text = body
            textSize = if (isCircle) 13.5f * sizeScale else dynamicTextSize
            setTextColor(text)
            typeface = Typeface.create(Typeface.SANS_SERIF, if (decorated) Typeface.BOLD else Typeface.NORMAL)
            gravity = Gravity.CENTER
            maxWidth = maxCardWidth
            setLineSpacing(4f * density, 1.15f)
            setOnClickListener {
                if (isWird) {
                    decrementWird(appContext, this)
                } else if (sectionKey.isNotEmpty()) {
                    openSection(appContext, sectionKey)
                } else {
                    hideOverlay()
                }
            }
        }

        if (isCircle) {
            card.addView(titleView)
            card.addView(bodyView)
            if (sectionKey.isNotEmpty()) {
                card.addView(actionPill(appContext, "قراءة الأذكار", border) {
                    openSection(appContext, sectionKey)
                })
            }
            if (audioAsset.isNotEmpty()) {
                card.addView(actionPill(appContext, "تشغيل الصوت", border) {
                    val audioIntent = Intent(appContext, DhikrMediaPlaybackService::class.java).apply {
                        action = DhikrMediaPlaybackService.ACTION_PLAY
                        putExtra("assetPath", audioAsset)
                        putExtra("title", title)
                    }
                    try {
                        ContextCompat.startForegroundService(appContext, audioIntent)
                    } catch (_: Exception) {
                    }
                })
            }
            card.addView(actionPill(appContext, "إخفاء", border) {
                hideOverlay()
            })
        } else {
            card.addView(bodyView)
        }

        try {
            overlayView = card
            wm.addView(card, params)

            if (!isCircle) {
                val dismissTask = Runnable { hideOverlay() }
                autoDismissRunnable = dismissTask
                mainHandler.postDelayed(dismissTask, durationSeconds * 1000L)
            }
        } catch (_: Exception) {
            hideOverlay()
        }
    }

    private fun actionPill(context: Context, label: String, color: Int, onClick: () -> Unit): View {
        return TextView(context).apply {
            text = label
            textSize = 13f
            setTextColor(color)
            gravity = Gravity.CENTER
            typeface = Typeface.DEFAULT_BOLD
            setPadding(18, 10, 18, 10)
            val bg = GradientDrawable().apply {
                setColor(0x14FFFFFF)
                cornerRadius = 28f
                setStroke(1, color)
            }
            background = bg
            setOnClickListener { onClick() }
            val params = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = 8 }
            layoutParams = params
        }
    }

    private fun openSection(context: Context, sectionKey: String) {
        val category = when (sectionKey.lowercase()) {
            "morning", "الصباح" -> 1
            "evening", "المساء" -> 2
            "friday", "الجمعة" -> 5
            else -> 0
        }
        val intent = Intent(context, MainActivity::class.java).apply {
            action = "com.example.muslim_adhkar.OPEN_SECTION"
            putExtra("categoryIndex", category)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        try { context.startActivity(intent) } catch (_: Exception) { }
    }

    private fun decrementWird(context: Context, view: TextView) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val raw = prefs.getString("flutter.wird_countdown_state_v2", null) ?: return
        try {
            val state = JSONObject(raw)
            val remaining = (state.optInt("remainingCount", state.optInt("targetCount", 100)) - 1).coerceAtLeast(0)
            state.put("remainingCount", remaining)
            state.put("updatedAt", java.time.Instant.now().toString())
            prefs.edit().putString("flutter.wird_countdown_state_v2", state.toString()).apply()
            view.text = if (remaining == 0) "اكتمل الورد، بارك الله فيك" else "${state.optString("text", "سبحان الله")}\n\nالمتبقي: $remaining"
            if (remaining == 0) mainHandler.postDelayed({ hideOverlay() }, 1200L)
        } catch (_: Exception) { }
    }

    private fun playConfiguredFeedback(context: Context) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (prefs.getBoolean("flutter.notifVibrationEnabled", false)) {
            try {
                val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
                } else {
                    @Suppress("DEPRECATION")
                    context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) vibrator.vibrate(VibrationEffect.createOneShot(120, VibrationEffect.DEFAULT_AMPLITUDE))
                else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(120)
                }
            } catch (_: Exception) { }
        }
        if (prefs.getBoolean("flutter.notifSoundEnabled", false)) {
            try { RingtoneManager.getRingtone(context, RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION))?.play() } catch (_: Exception) { }
        }
    }
}
