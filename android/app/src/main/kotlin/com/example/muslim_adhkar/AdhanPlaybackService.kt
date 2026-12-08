package com.example.muslim_adhkar

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.content.res.AssetFileDescriptor
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.widget.Toast
import androidx.core.app.NotificationCompat
import io.flutter.FlutterInjector

class AdhanPlaybackService : Service() {

    companion object {
        const val ACTION_PLAY = "com.example.muslim_adhkar.PLAY_ADHAN"
        const val ACTION_STOP = "com.example.muslim_adhkar.STOP_ADHAN"

        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_PRAYER_TIME = "prayer_time"

        private const val CHANNEL_ID = "adhan_playback_channel"
        private const val NOTIFICATION_ID = 7301
        private const val DUPLICATE_GUARD_MS = 3000L
    }

    private var mediaPlayer: MediaPlayer? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastStartElapsedMs: Long = -10_000L
    private var lastStartedPrayer: String = ""

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopAdhan()
                return START_NOT_STICKY
            }

            ACTION_PLAY -> {
                val prayerName =
                    intent.getStringExtra(EXTRA_PRAYER_NAME) ?: "الصلاة"
                val prayerTime =
                    intent.getStringExtra(EXTRA_PRAYER_TIME) ?: ""
                startAdhan(prayerName, prayerTime)
            }
        }
        return START_NOT_STICKY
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
        prayerTime: String
    ) {
        val nowElapsed = SystemClock.elapsedRealtime()
        if (
            mediaPlayer?.isPlaying == true &&
            prayerName == lastStartedPrayer &&
            (nowElapsed - lastStartElapsedMs) < DUPLICATE_GUARD_MS
        ) {
            return
        }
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
            stopAdhan()
            return
        }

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
                setOnCompletionListener {
                    stopAdhan()
                }
                setOnErrorListener { _, _, _ ->
                    stopAdhan()
                    true
                }
                prepare()
                start()
            }
        } catch (_: Exception) {
            stopAdhan()
        } finally {
            try {
                descriptor.close()
            } catch (_: Exception) {
            }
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

    private fun stopPlayer() {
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

    private fun stopAdhan() {
        lastStartedPrayer = ""
        stopPlayer()
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        stopPlayer()
        super.onDestroy()
    }
}
