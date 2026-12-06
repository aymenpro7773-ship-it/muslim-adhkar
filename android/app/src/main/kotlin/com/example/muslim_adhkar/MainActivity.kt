package com.example.muslim_adhkar

import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "muslim_adhkar/overlay_channel"

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null

    private var pendingOverlay: Map<*, *>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "requestOverlayPermission" -> {
                    if (hasOverlayPermission()) {
                        result.success(true)
                    } else {
                        requestDrawOverlayPermission()
                        result.success(false)
                    }
                }

                "showFloatingDhikr" -> {

                    val args = call.arguments as? Map<*, *>

                    if (args == null) {
                        result.error(
                            "INVALID_ARGUMENTS",
                            "بيانات الإشعار غير صحيحة",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    if (!hasOverlayPermission()) {
                        pendingOverlay = args
                        requestDrawOverlayPermission()
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    showOverlayFromArguments(args)

                    result.success(true)
                }

                "hideFloatingDhikr" -> {
                    removeOverlayCard()
                    pendingOverlay = null
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestDrawOverlayPermission() {

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {

            if (!Settings.canDrawOverlays(this)) {

                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName")
                )

                startActivity(intent)
            }
        }
    }

    override fun onResume() {
        super.onResume()

        if (hasOverlayPermission()) {

            pendingOverlay?.let { args ->

                showOverlayFromArguments(args)

                pendingOverlay = null
            }
        }
    }

    private fun showOverlayFromArguments(args: Map<*, *>) {

        val title = args["title"]?.toString() ?: "ذكر الله"

        val body = args["body"]?.toString() ?: ""

        val remaining = (args["remainingCount"] as? Number)?.toInt() ?: 0

        val primaryColor =
            (args["primaryColor"] as? Number)?.toInt()
                ?: 0xFF0F766E.toInt()

        val surfaceColor =
            (args["surfaceColor"] as? Number)?.toInt()
                ?: Color.WHITE

        val borderColor =
            (args["borderColor"] as? Number)?.toInt()
                ?: 0xFF2DD4BF.toInt()

        val textColor =
            (args["textColor"] as? Number)?.toInt()
                ?: 0xFF102A27.toInt()

        val anchor = args["anchor"]?.toString() ?: "top"

        val side = args["side"]?.toString() ?: "center"

        val scaleFactor =
            (args["scaleFactor"] as? Number)?.toFloat() ?: 1f

        val fontFamily = args["fontFamily"]?.toString() ?: ""

        val cardSize = args["cardSize"]?.toString() ?: "standard"

        val secondaryColor =
            (args["secondaryColor"] as? Number)?.toInt()
                ?: primaryColor

        val surfaceEndColor =
            (args["surfaceEndColor"] as? Number)?.toInt()
                ?: surfaceColor

        showOverlayCard(
            title = title,
            body = body,
            remainingCount = remaining,
            primaryColor = primaryColor,
            surfaceColor = surfaceColor,
            borderColor = borderColor,
            textColor = textColor,
            secondaryColor = secondaryColor,
            surfaceEndColor = surfaceEndColor,
            anchor = anchor,
            side = side,
            scaleFactor = scaleFactor,
            fontFamily = fontFamily,
            cardSize = cardSize
        )
    }

    private fun showOverlayCard(
        title: String,
        body: String,
        remainingCount: Int,
        primaryColor: Int,
        surfaceColor: Int,
        borderColor: Int,
        textColor: Int,
        secondaryColor: Int,
        surfaceEndColor: Int,
        anchor: String,
        side: String,
        scaleFactor: Float,
        fontFamily: String,
        cardSize: String
    ) {

        if (!hasOverlayPermission()) {
            return
        }

        removeOverlayCard()

        val wm = getSystemService(WINDOW_SERVICE) as WindowManager

        windowManager = wm

        val layoutType =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            }

        val verticalGravity = when (anchor) {
            "bottom" -> Gravity.BOTTOM
            "center" -> Gravity.CENTER_VERTICAL
            else -> Gravity.TOP
        }

        val horizontalGravity = when (side) {
            "left" -> Gravity.START
            "right" -> Gravity.END
            else -> Gravity.CENTER_HORIZONTAL
        }

        val width = when (cardSize) {
            "compact" -> dp(300)
            "large" -> dp(390)
            else -> dp(350)
        }

        val params = WindowManager.LayoutParams(
            width,
            WindowManager.LayoutParams.WRAP_CONTENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {

            gravity = verticalGravity or horizontalGravity

            y = dp(45)
        }

        val container = LinearLayout(this).apply {

            orientation = LinearLayout.VERTICAL

            layoutDirection = View.LAYOUT_DIRECTION_RTL

            setPadding(
                dp(18),
                dp(16),
                dp(18),
                dp(12)
            )

            background = GradientDrawable().apply {

                setColor(surfaceColor)

                cornerRadius = dp(20).toFloat()

                setStroke(dp(2), borderColor)
            }

            elevation = dp(12).toFloat()
        }

        val titleView = TextView(this).apply {

            text = title

            textSize = 17f * scaleFactor.coerceIn(0.7f, 1.5f)

            setTextColor(primaryColor)

            setTypeface(getOverlayTypeface(fontFamily), Typeface.BOLD)

            gravity = Gravity.CENTER

            setPadding(0, 0, 0, dp(8))
        }

        val bodyView = TextView(this).apply {

            text = body

            textSize = 15f * scaleFactor.coerceIn(0.7f, 1.5f)

            setTextColor(textColor)

            setTypeface(getOverlayTypeface(fontFamily))

            gravity = Gravity.CENTER

            setLineSpacing(dp(4).toFloat(), 1f)

            setPadding(
                dp(4),
                dp(5),
                dp(4),
                dp(12)
            )
        }

        val divider = View(this).apply {

            setBackgroundColor(borderColor)

            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(1)
            )
        }

        val actionRow = LinearLayout(this).apply {

            orientation = LinearLayout.HORIZONTAL

            gravity = Gravity.CENTER

            setPadding(0, dp(8), 0, 0)
        }

        val closeButton = Button(this).apply {

            text = "إغلاق"

            textSize = 12f

            setTextColor(primaryColor)

            setBackgroundColor(Color.TRANSPARENT)

            setOnClickListener {
                removeOverlayCard()
            }
        }

        val openButton = Button(this).apply {

            text = if (remainingCount > 0) {
                "فتح التطبيق"
            } else {
                "فتح التطبيق"
            }

            textSize = 12f

            setTextColor(Color.WHITE)

            background = GradientDrawable().apply {

                setColor(primaryColor)

                cornerRadius = dp(12).toFloat()
            }

            setOnClickListener {

                removeOverlayCard()

                val launchIntent =
                    packageManager.getLaunchIntentForPackage(packageName)

                launchIntent?.let {

                    it.addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP
                    )

                    startActivity(it)
                }
            }
        }

        actionRow.addView(
            closeButton,
            LinearLayout.LayoutParams(
                0,
                dp(46),
                1f
            )
        )

        actionRow.addView(
            openButton,
            LinearLayout.LayoutParams(
                0,
                dp(46),
                1f
            )
        )

        container.addView(titleView)

        container.addView(bodyView)

        container.addView(divider)

        container.addView(actionRow)

        try {

            overlayView = container

            wm.addView(container, params)

        } catch (e: Exception) {

            overlayView = null
        }
    }

    private fun getOverlayTypeface(fontFamily: String): Typeface {

        return try {

            when (fontFamily.lowercase()) {

                "serif" -> Typeface.SERIF

                "sans-serif" -> Typeface.SANS_SERIF

                "monospace" -> Typeface.MONOSPACE

                "cursive" -> Typeface.create(
                    "cursive",
                    Typeface.NORMAL
                )

                else -> Typeface.DEFAULT
            }

        } catch (e: Exception) {

            Typeface.DEFAULT
        }
    }

    private fun dp(value: Int): Int {

        return (value * resources.displayMetrics.density).toInt()
    }

    private fun removeOverlayCard() {

        val view = overlayView ?: return

        try {

            windowManager?.removeView(view)

        } catch (_: Exception) {

        } finally {

            overlayView = null
        }
    }

    override fun onDestroy() {

        removeOverlayCard()

        super.onDestroy()
    }
}
