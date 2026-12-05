package com.example.muslim_adhkar

import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestOverlayPermission" -> {
                        requestDrawOverlayPermission()
                        result.success(true)
                    }
                    "showFloatingDhikr" -> {
                        val args = call.arguments as? Map<*, *>
                        val title = args?.get("title")?.toString() ?: "ذكر"
                        val body = args?.get("body")?.toString() ?: ""
                        val remaining = (args?.get("remainingCount") as? Number)?.toInt() ?: 0
                        val primaryColor = (args?.get("primaryColor") as? Number)?.toInt() ?: 0xFF0F766E.toInt()
                        val surfaceColor = (args?.get("surfaceColor") as? Number)?.toInt() ?: 0xFFFFFFFF.toInt()
                        val borderColor = (args?.get("borderColor") as? Number)?.toInt() ?: 0xFF2DD4BF.toInt()
                        val textColor = (args?.get("textColor") as? Number)?.toInt() ?: 0xFF102A27.toInt()
                        val anchor = args?.get("anchor")?.toString() ?: "top"
                        val side = args?.get("side")?.toString() ?: "center"

                        showOverlayCard(
                            title = title,
                            body = body,
                            remainingCount = remaining,
                            primaryColor = primaryColor,
                            surfaceColor = surfaceColor,
                            borderColor = borderColor,
                            textColor = textColor,
                            anchor = anchor,
                            side = side
                        )
                        result.success(true)
                    }
                    "hideFloatingDhikr" -> {
                        removeOverlayCard()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestDrawOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (!Settings.canDrawOverlays(this)) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName")
                )
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
            }
        }
    }

    private fun showOverlayCard(
        title: String,
        body: String,
        remainingCount: Int,
        primaryColor: Int,
        surfaceColor: Int,
        borderColor: Int,
        textColor: Int,
        anchor: String,
        side: String
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            requestDrawOverlayPermission()
            return
        }

        removeOverlayCard()

        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val vGravity = when (anchor) {
            "bottom" -> Gravity.BOTTOM
            "center" -> Gravity.CENTER_VERTICAL
            else -> Gravity.TOP
        }

        val hGravity = when (side) {
            "left" -> Gravity.START
            "right" -> Gravity.END
            else -> Gravity.CENTER_HORIZONTAL
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = vGravity or hGravity
            y = 80
        }

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(42, 34, 42, 34)
            background = GradientDrawable().apply {
                setColor(surfaceColor)
                cornerRadius = 48f
                setStroke(5, borderColor)
            }
        }

        val titleView = TextView(this).apply {
            text = title
            textSize = 16f
            setTextColor(primaryColor)
        }

        val bodyView = TextView(this).apply {
            text = body
            textSize = 14f
            setTextColor(textColor)
            setPadding(0, 12, 0, 14)
        }

        val actionRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
        }

        val closeBtn = Button(this).apply {
            text = "إغلاق"
            setBackgroundColor(Color.TRANSPARENT)
            setTextColor(primaryColor)
            setOnClickListener { removeOverlayCard() }
        }

        val openBtn = Button(this).apply {
            text = if (remainingCount > 0) "فتح (متبقي $remainingCount)" else "فتح التطبيق"
            setBackgroundColor(primaryColor)
            setTextColor(Color.WHITE)
            setOnClickListener {
                removeOverlayCard()
                val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
                if (launchIntent != null) {
                    launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    startActivity(launchIntent)
                }
            }
        }

        actionRow.addView(closeBtn)
        actionRow.addView(openBtn)

        container.addView(titleView)
        container.addView(bodyView)
        container.addView(actionRow)

        overlayView = container
        try {
            wm.addView(container, params)
        } catch (_: Exception) {
            overlayView = null
        }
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
