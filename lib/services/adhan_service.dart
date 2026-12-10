package com.example.muslim_adhkar

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.content.res.AssetFileDescriptor
import android.database.ContentObserver
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.core.app.NotificationCompat
import io.flutter.FlutterInjector

class AdhanPlaybackService : Service() {

    companion object {
        const val ACTION_PLAY = "com.example.muslim_adhkar.PLAY_ADHAN"
        const val ACTION_STOP = "com.example.muslim_adhkar.STOP_ADHAN"
        const val ACTION_POST_ADHAN_DUA = "com.example.muslim_adhkar.POST_ADHAN_DUA"

        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_PRAYER_TIME = "prayer_time"
        const val EXTRA_VOLUME = "volume"
        const val EXTRA_DUA_TITLE = "dua_title"
        const val EXTRA_DUA_BODY = "dua_body"

        const val POST_ADHAN_DUA_TITLE = "دعاء ما بعد الأذان"
        const val POST_ADHAN_DUA_TEXT =
            "اللهم رب هذه الدعوة التامة والصلاة القائمة آت سيدنا محمداً الوسيلة والفضيلة وابعثه مقاماً محموداً الذي وعدته."

        private const val CHANNEL_ID = "adhan_playback_channel"
        private const val DUA_CHANNEL_ID = "post_adhan_dua_channel"
        private const val NOTIFICATION_ID = 7301
        private const val DUA_NOTIFICATION_ID = 7304
        private const val DUPLICATE_GUARD_MS = 3000L
        private const val VOLUMES_PREF_PREFIX = "flutter.azkari_adhan_volumes_v1_"
        private const val STOPPED_PRAYER_PREF_KEY = "azkari_stopped_adhan_session_v1"
    }

    private var mediaPlayer: MediaPlayer? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastStartElapsedMs: Long = -10_000L
    private var lastStartedPrayer: String = ""
    private var activePrayerName: String = ""
    private var activePrayerTime: String = ""

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null

    private var volumeObserver: ContentObserver? = null
    private var lastObservedVolume: Int = Int.MIN_VALUE
    private var isStopping: Boolean = false
    private var postDuaDispatchedForCurrentSession: Boolean = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(Context.WINDOW_SERVICE) as? WindowManager
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopAdhan(showPostDua = true)
                return START_NOT_STICKY
            }

            ACTION_PLAY -> {
                val prayerName =
                    intent.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
                val prayerTime =
                    intent.getStringExtra(EXTRA_PRAYER_TIME) ?: ""
                val extraVol = if (intent.hasExtra(EXTRA_VOLUME)) {
                    intent.getDoubleExtra(EXTRA_VOLUME, -1.0)
                } else {
                    -1.0
                }

                if (isPrayerAlreadyStopped(prayerName, prayerTime)) {
                    stopAdhan(showPostDua = false)
                    return START_NOT_STICKY
                }

                val resolvedVolume = resolveAdhanVolume(prayerName, extraVol)
                startAdhan(prayerName, prayerTime, resolvedVolume)
            }
        }
        return START_NOT_STICKY
    }

    private fun canDrawOverOtherApps(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
    }

    private fun showAdhanOverlayCard(prayerName: String, prayerTime: String) {
        if (!canDrawOverOtherApps()) return
        val wm = windowManager ?: return

        removeAdhanOverlayCard()

        mainHandler.post {
            try {
                val density = resources.displayMetrics.density
                fun dp(value: Int): Int = (value * density).toInt()

                val cardBackground = GradientDrawable().apply {
                    shape = GradientDrawable.RECTANGLE
                    cornerRadius = dp(18).toFloat()
                    setColor(Color.parseColor("#132A22"))
                    setStroke(dp(2), Color.parseColor("#C59B27"))
                }

                val rootLayout = LinearLayout(this).apply {
                    orientation = LinearLayout.VERTICAL
                    background = cardBackground
                    setPadding(dp(18), dp(16), dp(18), dp(16))
                    layoutDirection = View.LAYOUT_DIRECTION_RTL
                }

                val titleView = TextView(this).apply {
                    text = "حان الآن موعد أذان $prayerName"
                    setTextColor(Color.WHITE)
                    textSize = 16f
                    typeface = android.graphics.Typeface.DEFAULT_BOLD
                }

                val timeView = TextView(this).apply {
                    text = if (prayerTime.isNotEmpty()) {
                        "وقت الصلاة: $prayerTime"
                    } else {
                        "الاستماع إلى الأذان"
                    }
                    setTextColor(Color.parseColor("#E6D5A3"))
                    textSize = 13f
                    setPadding(0, dp(4), 0, dp(12))
                }

                val stopButton = Button(this).apply {
                    text = "إيقاف الأذان"
                    setTextColor(Color.WHITE)
                    textSize = 14f
                    background = GradientDrawable().apply {
                        shape = GradientDrawable.RECTANGLE
                        cornerRadius = dp(12).toFloat()
                        setColor(Color.parseColor("#B91C1C"))
                    }
                    setOnClickListener {
                        stopAdhan(showPostDua = true)
                    }
                }

                rootLayout.addView(titleView)
                rootLayout.addView(timeView)
                rootLayout.addView(
                    stopButton,
                    LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT,
                        LinearLayout.LayoutParams.WRAP_CONTENT
                    )
                )

                val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                } else {
                    @Suppress("DEPRECATION")
                    WindowManager.LayoutParams.TYPE_PHONE
                }

                val params = WindowManager.LayoutParams(
                    WindowManager.LayoutParams.MATCH_PARENT,
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    layoutType,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                    x = 0
                    y = dp(48)
                    width = resources.displayMetrics.widthPixels - dp(24)
                }

                wm.addView(rootLayout, params)
                overlayView = rootLayout
            } catch (_: Exception) {
            }
        }
    }

    private fun removeAdhanOverlayCard() {
        val currentView = overlayView ?: return
        overlayView = null
        mainHandler.post {
            try {
                windowManager?.removeViewImmediate(currentView)
            } catch (_: Exception) {
                try {
                    windowManager?.removeView(currentView)
                } catch (_: Exception) {
                }
            }
        }
    }

    private fun buildSessionKey(prayerName: String, prayerTime: String): String {
        return "${prayerName.trim()}_${prayerTime.trim()}"
    }

    private fun markPrayerStopped(prayerName: String, prayerTime: String) {
        if (prayerName.isBlank()) return
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val key = buildSessionKey(prayerName, prayerTime)
            prefs.edit()
                .putString(STOPPED_PRAYER_PREF_KEY, "$key|${System.currentTimeMillis()}")
                .apply()
        } catch (_: Exception) {
        }
    }

    private fun isPrayerAlreadyStopped(prayerName: String, prayerTime: String): Boolean {
        if (prayerName.isBlank()) return false
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString(STOPPED_PRAYER_PREF_KEY, null) ?: return false
            val parts = raw.split("|")
            if (parts.size != 2) return false
            val savedKey = parts[0]
            val savedAtMs = parts[1].toLongOrNull() ?: return false
            val elapsedMs = System.currentTimeMillis() - savedAtMs
            if (savedKey == buildSessionKey(prayerName, prayerTime) && elapsedMs in 0..(25 * 60 * 1000L)) {
                return true
            }
        } catch (_: Exception) {
        }
        return false
    }

    private fun registerVolumeButtonObserver() {
        unregisterVolumeButtonObserver()
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            lastObservedVolume = audioManager?.getStreamVolume(AudioManager.STREAM_ALARM)
                ?: audioManager?.getStreamVolume(AudioManager.STREAM_MUSIC)
                ?: Int.MIN_VALUE

            val observer = object : ContentObserver(mainHandler) {
                override fun onChange(selfChange: Boolean, uri: Uri?) {
                    super.onChange(selfChange, uri)
                    if (mediaPlayer == null) return
                    val am = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
                    val currentAlarmVol = am.getStreamVolume(AudioManager.STREAM_ALARM)
                    val currentMusicVol = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                    val currentVol = if (currentAlarmVol != lastObservedVolume && lastObservedVolume != Int.MIN_VALUE) {
                        currentAlarmVol
                    } else {
                        currentMusicVol
                    }
                    if (lastObservedVolume != Int.MIN_VALUE && currentVol != lastObservedVolume) {
                        lastObservedVolume = currentVol
                        mainHandler.post {
                            stopAdhan(showPostDua = true)
                        }
                    } else {
                        lastObservedVolume = currentVol
                    }
                }
            }
            volumeObserver = observer
            contentResolver.registerContentObserver(
                Settings.System.CONTENT_URI,
                true,
                observer
            )
        } catch (_: Exception) {
        }
    }

    private fun unregisterVolumeButtonObserver() {
        volumeObserver?.let {
            try {
                contentResolver.unregisterContentObserver(it)
            } catch (_: Exception) {
            }
        }
        volumeObserver = null
        lastObservedVolume = Int.MIN_VALUE
    }

    private fun resolveAdhanVolume(prayerName: String, extraVol: Double): Float {
        if (extraVol in 0.0..1.0) {
            return extraVol.toFloat()
        }
        try {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val key = "$VOLUMES_PREF_PREFIX$prayerName"
            val raw = prefs.all[key]
            val saved = when (raw) {
                is Double -> raw
                is Float -> raw.toDouble()
                is Number -> raw.toDouble()
                is String -> raw.toDoubleOrNull()
                else -> null
            }
            if (saved != null && saved in 0.0..1.0) {
                return saved.toFloat()
            }
        } catch (_: Exception) {
        }
        return 0.85f
    }

    private fun openAdhanAssetDescriptor(): AssetFileDescriptor? {
        val loader = FlutterInjector.instance().flutterLoader()
        val candidates = listOf(
            loader.getLookupKeyForAsset("assets/audio/adhan_call.mp3"),
            "flutter_assets/assets/audio/adhan_call.mp3",
            "assets/audio/adhan_call.mp3"
        )
        for (path in candidates) {
            try {
                return assets.openFd(path)
            } catch (_: Exception) {
            }
        }
        return null
    }

    private fun startAdhan(
        prayerName: String,
        prayerTime: String,
        volume: Float
    ) {
        val nowElapsed = SystemClock.elapsedRealtime()
        if (
            mediaPlayer?.isPlaying == true &&
            prayerName == lastStartedPrayer &&
            (nowElapsed - lastStartElapsedMs) < DUPLICATE_GUARD_MS
        ) {
            return
        }
        isStopping = false
        postDuaDispatchedForCurrentSession = false
        activePrayerName = prayerName
        activePrayerTime = prayerTime
        lastStartElapsedMs = nowElapsed
        lastStartedPrayer = prayerName

        createNotificationChannel()

        val notification = createNotification(prayerName, prayerTime)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(
                NOTIFICATION_ID,
                notification
            )
        }

        stopPlayer()

        val descriptor = openAdhanAssetDescriptor()
        if (descriptor == null) {
            mainHandler.post {
                Toast.makeText(
                    applicationContext,
                    "تعذر العثور على ملف صوت الأذان (assets/audio/adhan_call.mp3)",
                    Toast.LENGTH_SHORT
                ).show()
            }
            stopAdhan(showPostDua = false)
            return
        }

        val safeVol = volume.coerceIn(0.0f, 1.0f)

        try {
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(
                    descriptor.fileDescriptor,
                    descriptor.startOffset,
                    descriptor.length
                )
                setVolume(safeVol, safeVol)
                setOnCompletionListener {
                    stopAdhan(showPostDua = true)
                }
                setOnErrorListener { _, _, _ ->
                    stopAdhan(showPostDua = false)
                    true
                }
                prepare()
                setVolume(safeVol, safeVol)
                if (safeVol > 0.0f) {
                    start()
                    registerVolumeButtonObserver()
                    showAdhanOverlayCard(prayerName, prayerTime)
                } else {
                    stopAdhan(showPostDua = false)
                }
            }
        } catch (_: Exception) {
            stopAdhan(showPostDua = false)
        } finally {
            try {
                descriptor.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun dispatchPostAdhanDua() {
        if (postDuaDispatchedForCurrentSession) return
        postDuaDispatchedForCurrentSession = true

        createDuaNotificationChannel()

        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val openPendingIntent = openIntent?.let {
            PendingIntent.getActivity(
                this,
                7305,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val duaNotification = NotificationCompat.Builder(this, DUA_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(POST_ADHAN_DUA_TITLE)
            .setContentText(POST_ADHAN_DUA_TEXT)
            .setStyle(NotificationCompat.BigTextStyle().bigText(POST_ADHAN_DUA_TEXT))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .apply {
                if (openPendingIntent != null) {
                    setContentIntent(openPendingIntent)
                }
            }
            .build()

        try {
            val manager = getSystemService(NotificationManager::class.java)
            manager.notify(DUA_NOTIFICATION_ID, duaNotification)
        } catch (_: Exception) {
        }

        try {
            val broadcastIntent = Intent(ACTION_POST_ADHAN_DUA).apply {
                setPackage(packageName)
                putExtra(EXTRA_PRAYER_NAME, activePrayerName)
                putExtra(EXTRA_DUA_TITLE, POST_ADHAN_DUA_TITLE)
                putExtra(EXTRA_DUA_BODY, POST_ADHAN_DUA_TEXT)
            }
            sendBroadcast(broadcastIntent)
        } catch (_: Exception) {
        }
    }

    private fun createNotification(
        prayerName: String,
        prayerTime: String
    ): Notification {
        val stopIntent = Intent(this, AdhanPlaybackService::class.java).apply {
            action = ACTION_STOP
        }

        val stopPendingIntent = PendingIntent.getService(
            this,
            7302,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val openPendingIntent = openIntent?.let {
            PendingIntent.getActivity(
                this,
                7303,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("حان الآن موعد أذان $prayerName")
            .setContentText(
                if (prayerTime.isNotEmpty()) "وقت الصلاة: $prayerTime"
                else "حان وقت الصلاة"
            )
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .addAction(
                android.R.drawable.ic_media_pause,
                "إيقاف الأذان",
                stopPendingIntent
            )
            .apply {
                if (openPendingIntent != null) {
                    setContentIntent(openPendingIntent)
                }
            }
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "أذان الصلاة",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار تشغيل الأذان"
                setSound(null, null)
                enableVibration(true)
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun createDuaNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                DUA_CHANNEL_ID,
                "دعاء ما بعد الأذان",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعار دعاء ما بعد الأذان"
                enableVibration(true)
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun stopPlayer() {
        unregisterVolumeButtonObserver()
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
    }

    private fun stopAdhan(showPostDua: Boolean = true) {
        if (isStopping) return
        isStopping = true

        val finishedPrayerName = activePrayerName
        val finishedPrayerTime = activePrayerTime

        lastStartedPrayer = ""
        activePrayerName = ""
        activePrayerTime = ""

        removeAdhanOverlayCard()
        stopPlayer()
        markPrayerStopped(finishedPrayerName, finishedPrayerTime)

        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()

        if (showPostDua && finishedPrayerName.isNotEmpty()) {
            dispatchPostAdhanDua()
        }
    }

    override fun onDestroy() {
        removeAdhanOverlayCard()
        stopPlayer()
        super.onDestroy()
    }
}
