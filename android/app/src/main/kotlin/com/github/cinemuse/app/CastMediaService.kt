package com.github.cinemuse.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.drawable.Icon
import android.media.MediaMetadata
import android.media.VolumeProvider
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.roundToInt

class CastMediaService : Service() {
    companion object {
        const val ACTION_UPDATE = "com.github.cinemuse.app.cast.UPDATE"
        const val ACTION_TOGGLE_PLAY_PAUSE = "com.github.cinemuse.app.cast.TOGGLE_PLAY_PAUSE"
        const val ACTION_SKIP_BACKWARD = "com.github.cinemuse.app.cast.SKIP_BACKWARD"
        const val ACTION_SKIP_FORWARD = "com.github.cinemuse.app.cast.SKIP_FORWARD"
        const val ACTION_PREVIOUS_CHANNEL = "com.github.cinemuse.app.cast.PREVIOUS_CHANNEL"
        const val ACTION_NEXT_CHANNEL = "com.github.cinemuse.app.cast.NEXT_CHANNEL"
        const val ACTION_STOP = "com.github.cinemuse.app.cast.STOP"

        const val EXTRA_TITLE = "title"
        const val EXTRA_SUBTITLE = "subtitle"
        const val EXTRA_DEVICE_NAME = "deviceName"
        const val EXTRA_IMAGE_URL = "imageUrl"
        const val EXTRA_IS_PLAYING = "isPlaying"
        const val EXTRA_IS_BUFFERING = "isBuffering"
        const val EXTRA_IS_LIVE = "isLive"
        const val EXTRA_POSITION_MS = "positionMs"
        const val EXTRA_DURATION_MS = "durationMs"
        const val EXTRA_VOLUME_LEVEL = "volumeLevel"
        const val EXTRA_IS_MUTED = "isMuted"
        const val EXTRA_CASTING_STATUS = "castingStatus"
        const val EXTRA_PLAY_LABEL = "playLabel"
        const val EXTRA_PAUSE_LABEL = "pauseLabel"
        const val EXTRA_STOP_LABEL = "stopLabel"
        const val EXTRA_PREV_LABEL = "prevLabel"
        const val EXTRA_NEXT_LABEL = "nextLabel"

        private const val CHANNEL_ID = "cinemuse_cast_playback"
        private const val NOTIFICATION_ID = 4701
        private const val MAX_VOLUME_STEPS = 20
        private const val MAX_ARTWORK_PX = 512
        private const val LIVE_CANVAS_PX = 256
        private const val LIVE_LOGO_PADDING_PX = 24f
        private const val DEFAULT_DARK_COLOR = 0xFF141926.toInt()

        @Volatile
        var actionListener: ((String, Map<String, Any?>) -> Unit)? = null

        @Volatile
        var isRunning: Boolean = false
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var artworkExecutor: ExecutorService? = null
    private var mediaSession: MediaSession? = null
    private var volumeProvider: VolumeProvider? = null

    private var title: String = "Cinemuse"
    private var subtitle: String? = null
    private var deviceName: String = ""
    private var imageUrl: String? = null
    private var cachedArtworkUrl: String? = null
    private var cachedArtworkIsLive: Boolean = false
    private var cachedArtwork: Bitmap? = null
    private var cachedTintColor: Int = DEFAULT_DARK_COLOR
    private var isPlaying: Boolean = false
    private var isBuffering: Boolean = false
    private var isLive: Boolean = false
    private var positionMs: Long = 0L
    private var durationMs: Long = 0L
    private var volumeLevel: Double = 1.0
    private var isMuted: Boolean = false

    private var castingStatus: String? = null
    private var playLabel: String = "Play"
    private var pauseLabel: String = "Pause"
    private var stopLabel: String = "Stop"
    private var prevLabel: String = "Previous"
    private var nextLabel: String = "Next"

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        artworkExecutor = Executors.newSingleThreadExecutor()
        ensureNotificationChannel()
        initMediaSession()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_TOGGLE_PLAY_PAUSE -> {
                dispatchAction("togglePlayPause")
                return START_NOT_STICKY
            }
            ACTION_SKIP_BACKWARD -> {
                dispatchAction("skipBackward")
                return START_NOT_STICKY
            }
            ACTION_SKIP_FORWARD -> {
                dispatchAction("skipForward")
                return START_NOT_STICKY
            }
            ACTION_PREVIOUS_CHANNEL -> {
                dispatchAction("previousChannel")
                return START_NOT_STICKY
            }
            ACTION_NEXT_CHANNEL -> {
                dispatchAction("nextChannel")
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                dispatchAction("stop")
                stopSelfAndForeground()
                return START_NOT_STICKY
            }
            ACTION_UPDATE, null -> {
                intent?.let { applyExtras(it) }
                updateSessionAndNotification()
            }
        }
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        stopSelfAndForeground()
    }

    override fun onDestroy() {
        isRunning = false
        mediaSession?.isActive = false
        mediaSession?.release()
        mediaSession = null
        volumeProvider = null
        artworkExecutor?.shutdownNow()
        artworkExecutor = null
        cachedArtwork = null
        cachedArtworkUrl = null
        cachedTintColor = DEFAULT_DARK_COLOR
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }

    private fun stopSelfAndForeground() {
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Cinemuse Cast",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    setShowBadge(false)
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    private fun initMediaSession() {
        val provider = object : VolumeProvider(
            VOLUME_CONTROL_ABSOLUTE,
            MAX_VOLUME_STEPS,
            volumeStep()
        ) {
            override fun onAdjustVolume(direction: Int) {
                val next = (currentVolume + direction).coerceIn(0, MAX_VOLUME_STEPS)
                currentVolume = next
                volumeLevel = next.toDouble() / MAX_VOLUME_STEPS
                isMuted = next == 0
                dispatchAction("setVolume", mapOf("volume" to volumeLevel))
            }

            override fun onSetVolumeTo(volume: Int) {
                val next = volume.coerceIn(0, MAX_VOLUME_STEPS)
                currentVolume = next
                volumeLevel = next.toDouble() / MAX_VOLUME_STEPS
                isMuted = next == 0
                dispatchAction("setVolume", mapOf("volume" to volumeLevel))
            }
        }
        volumeProvider = provider

        mediaSession = MediaSession(this, "CinemuseCastSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    dispatchAction("play")
                }

                override fun onPause() {
                    dispatchAction("pause")
                }

                override fun onStop() {
                    dispatchAction("stop")
                    stopSelfAndForeground()
                }

                override fun onSeekTo(pos: Long) {
                    dispatchAction("seek", mapOf("positionMs" to pos.coerceAtLeast(0L)))
                }

                override fun onSkipToPrevious() {
                    dispatchAction("previousChannel")
                }

                override fun onSkipToNext() {
                    dispatchAction("nextChannel")
                }

                override fun onCustomAction(action: String, extras: Bundle?) {
                    when (action) {
                        "skipBackward" -> dispatchAction("skipBackward")
                        "skipForward" -> dispatchAction("skipForward")
                        "stop" -> {
                            dispatchAction("stop")
                            stopSelfAndForeground()
                        }
                    }
                }
            })
            setPlaybackToRemote(provider)
            isActive = true
        }
    }

    private fun applyExtras(intent: Intent) {
        if (intent.hasExtra(EXTRA_TITLE)) {
            title = intent.getStringExtra(EXTRA_TITLE)?.takeIf { it.isNotBlank() } ?: "Cinemuse"
        }
        if (intent.hasExtra(EXTRA_SUBTITLE)) {
            subtitle = intent.getStringExtra(EXTRA_SUBTITLE)?.takeIf { it.isNotBlank() }
        }
        if (intent.hasExtra(EXTRA_DEVICE_NAME)) {
            deviceName = intent.getStringExtra(EXTRA_DEVICE_NAME) ?: ""
        }
        if (intent.hasExtra(EXTRA_CASTING_STATUS)) {
            castingStatus = intent.getStringExtra(EXTRA_CASTING_STATUS)?.takeIf { it.isNotBlank() }
        }
        if (intent.hasExtra(EXTRA_PLAY_LABEL)) {
            playLabel = intent.getStringExtra(EXTRA_PLAY_LABEL)?.takeIf { it.isNotBlank() } ?: playLabel
        }
        if (intent.hasExtra(EXTRA_PAUSE_LABEL)) {
            pauseLabel = intent.getStringExtra(EXTRA_PAUSE_LABEL)?.takeIf { it.isNotBlank() } ?: pauseLabel
        }
        if (intent.hasExtra(EXTRA_STOP_LABEL)) {
            stopLabel = intent.getStringExtra(EXTRA_STOP_LABEL)?.takeIf { it.isNotBlank() } ?: stopLabel
        }
        if (intent.hasExtra(EXTRA_PREV_LABEL)) {
            prevLabel = intent.getStringExtra(EXTRA_PREV_LABEL)?.takeIf { it.isNotBlank() } ?: prevLabel
        }
        if (intent.hasExtra(EXTRA_NEXT_LABEL)) {
            nextLabel = intent.getStringExtra(EXTRA_NEXT_LABEL)?.takeIf { it.isNotBlank() } ?: nextLabel
        }

        val nextIsLive = intent.getBooleanExtra(EXTRA_IS_LIVE, isLive)
        val liveModeChanged = nextIsLive != isLive
        isLive = nextIsLive

        if (intent.hasExtra(EXTRA_IMAGE_URL) || liveModeChanged) {
            val nextUrl = if (intent.hasExtra(EXTRA_IMAGE_URL)) {
                intent.getStringExtra(EXTRA_IMAGE_URL)?.takeIf { it.isNotBlank() }
            } else {
                imageUrl
            }
            if (nextUrl != imageUrl || liveModeChanged) {
                imageUrl = nextUrl
                if (nextUrl == null) {
                    cachedArtworkUrl = null
                    cachedArtwork = null
                    cachedTintColor = DEFAULT_DARK_COLOR
                } else {
                    fetchArtworkAsync(nextUrl, isLive)
                }
            }
        }
        isPlaying = intent.getBooleanExtra(EXTRA_IS_PLAYING, isPlaying)
        isBuffering = intent.getBooleanExtra(EXTRA_IS_BUFFERING, isBuffering)
        positionMs = intent.getLongExtra(EXTRA_POSITION_MS, positionMs).coerceAtLeast(0L)
        durationMs = intent.getLongExtra(EXTRA_DURATION_MS, durationMs).coerceAtLeast(0L)
        volumeLevel = intent.getDoubleExtra(EXTRA_VOLUME_LEVEL, volumeLevel).coerceIn(0.0, 1.0)
        isMuted = intent.getBooleanExtra(EXTRA_IS_MUTED, isMuted)
    }

    private fun volumeStep(): Int {
        if (isMuted) return 0
        return (volumeLevel * MAX_VOLUME_STEPS).roundToInt().coerceIn(0, MAX_VOLUME_STEPS)
    }

    private fun effectiveArtist(): String {
        return castingStatus
            ?: if (deviceName.isNotBlank()) "Casting to $deviceName" else "Casting"
    }

    private fun updateSessionAndNotification() {
        val session = mediaSession ?: return
        volumeProvider?.currentVolume = volumeStep()

        var actions = PlaybackState.ACTION_PLAY or
            PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_PLAY_PAUSE or
            PlaybackState.ACTION_STOP

        val stateBuilder = PlaybackState.Builder()
        if (isLive) {
            actions = actions or
                PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                PlaybackState.ACTION_SKIP_TO_NEXT
        } else {
            if (durationMs > 0L) {
                actions = actions or PlaybackState.ACTION_SEEK_TO
            }
            stateBuilder.addCustomAction(
                PlaybackState.CustomAction.Builder(
                    "skipBackward",
                    prevLabel,
                    R.drawable.ic_cast_replay_10
                ).build()
            )
            stateBuilder.addCustomAction(
                PlaybackState.CustomAction.Builder(
                    "skipForward",
                    nextLabel,
                    R.drawable.ic_cast_forward_10
                ).build()
            )
        }
        stateBuilder.addCustomAction(
            PlaybackState.CustomAction.Builder(
                "stop",
                stopLabel,
                R.drawable.ic_cast_stop
            ).build()
        )

        val stateCode = when {
            isBuffering && !isPlaying -> PlaybackState.STATE_BUFFERING
            isPlaying -> PlaybackState.STATE_PLAYING
            else -> PlaybackState.STATE_PAUSED
        }

        session.setPlaybackState(
            stateBuilder
                .setActions(actions)
                .setState(
                    stateCode,
                    if (isLive) 0L else positionMs,
                    if (isPlaying) 1.0f else 0.0f,
                    SystemClock.elapsedRealtime()
                )
                .build()
        )

        val artist = effectiveArtist()
        val metadataBuilder = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
            .putLong(MediaMetadata.METADATA_KEY_DURATION, if (isLive) -1L else durationMs)
        if (!subtitle.isNullOrBlank()) {
            metadataBuilder.putString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE, subtitle)
        }
        val artwork = if (cachedArtworkUrl == imageUrl && cachedArtworkIsLive == isLive) {
            cachedArtwork
        } else {
            null
        }
        if (artwork != null) {
            metadataBuilder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, artwork)
        }
        session.setMetadata(metadataBuilder.build())

        val notification = buildNotification(session, artist, artwork)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Exception) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.notify(NOTIFICATION_ID, notification)
        }
    }

    private fun servicePendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, CastMediaService::class.java).apply {
            this.action = action
        }
        return PendingIntent.getService(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun actionOf(iconRes: Int, label: String, action: String, requestCode: Int): Notification.Action {
        val pendingIntent = servicePendingIntent(action, requestCode)
        return Notification.Action.Builder(
            Icon.createWithResource(this, iconRes),
            label,
            pendingIntent
        ).build()
    }

    private fun buildNotification(
        session: MediaSession,
        artist: String,
        artwork: Bitmap?
    ): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val prevAction = if (isLive) {
            actionOf(R.drawable.ic_cast_skip_prev, prevLabel, ACTION_PREVIOUS_CHANNEL, 1)
        } else {
            actionOf(R.drawable.ic_cast_replay_10, prevLabel, ACTION_SKIP_BACKWARD, 1)
        }
        val playPauseAction = if (isPlaying) {
            actionOf(R.drawable.ic_cast_pause, pauseLabel, ACTION_TOGGLE_PLAY_PAUSE, 2)
        } else {
            actionOf(R.drawable.ic_cast_play, playLabel, ACTION_TOGGLE_PLAY_PAUSE, 2)
        }
        val nextAction = if (isLive) {
            actionOf(R.drawable.ic_cast_skip_next, nextLabel, ACTION_NEXT_CHANNEL, 3)
        } else {
            actionOf(R.drawable.ic_cast_forward_10, nextLabel, ACTION_SKIP_FORWARD, 3)
        }
        val stopAction = actionOf(R.drawable.ic_cast_stop, stopLabel, ACTION_STOP, 4)

        val contentText = if (!subtitle.isNullOrBlank()) "$subtitle • $artist" else artist
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        builder
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(title)
            .setContentText(contentText)
            .setContentIntent(contentPendingIntent)
            .setCategory(Notification.CATEGORY_TRANSPORT)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setColorized(true)
            .setColor(cachedTintColor)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(prevAction)
            .addAction(playPauseAction)
            .addAction(nextAction)
            .addAction(stopAction)
            .setStyle(
                Notification.MediaStyle()
                    .setMediaSession(session.sessionToken)
                    .setShowActionsInCompactView(0, 1, 2)
            )

        if (artwork != null) {
            builder.setLargeIcon(artwork)
        }
        return builder.build()
    }

    private fun fetchArtworkAsync(url: String, isLiveArtwork: Boolean) {
        val executor = artworkExecutor ?: return
        executor.execute {
            var connection: HttpURLConnection? = null
            try {
                connection = (URL(url).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 5000
                    readTimeout = 5000
                    instanceFollowRedirects = true
                }
                connection.inputStream.use { input ->
                    val decoded = BitmapFactory.decodeStream(input) ?: return@execute
                    val tint = sampleDarkTint(decoded)
                    val prepared = if (isLiveArtwork) {
                        frameLiveLogo(decoded)
                    } else {
                        centerCropSquare(decoded)
                    }
                    if (prepared != decoded) {
                        decoded.recycle()
                    }
                    mainHandler.post {
                        if (isRunning && imageUrl == url && isLive == isLiveArtwork) {
                            cachedArtworkUrl = url
                            cachedArtworkIsLive = isLiveArtwork
                            cachedArtwork = prepared
                            cachedTintColor = tint
                            updateSessionAndNotification()
                        } else {
                            prepared.recycle()
                        }
                    }
                }
            } catch (_: Exception) {
                // Keep notification with default dark tint if download fails.
            } finally {
                connection?.disconnect()
            }
        }
    }

    private fun frameLiveLogo(logo: Bitmap): Bitmap {
        val canvasBitmap = Bitmap.createBitmap(LIVE_CANVAS_PX, LIVE_CANVAS_PX, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(canvasBitmap)
        canvas.drawColor(DEFAULT_DARK_COLOR)
        val available = LIVE_CANVAS_PX - (LIVE_LOGO_PADDING_PX * 2f)
        val scale = min(available / logo.width.coerceAtLeast(1), available / logo.height.coerceAtLeast(1))
        val drawW = logo.width * scale
        val drawH = logo.height * scale
        val left = (LIVE_CANVAS_PX - drawW) / 2f
        val top = (LIVE_CANVAS_PX - drawH) / 2f
        canvas.drawBitmap(logo, null, RectF(left, top, left + drawW, top + drawH), null)
        return canvasBitmap
    }

    private fun centerCropSquare(source: Bitmap): Bitmap {
        val size = minOf(source.width, source.height).coerceAtLeast(1)
        val target = min(size, MAX_ARTWORK_PX)
        val x = (source.width - size) / 2
        val y = (source.height - size) / 2
        val result = Bitmap.createBitmap(target, target, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(result)
        canvas.drawBitmap(source, Rect(x, y, x + size, y + size), Rect(0, 0, target, target), null)
        return result
    }

    private fun sampleDarkTint(bitmap: Bitmap): Int {
        val sample = Bitmap.createScaledBitmap(bitmap, 1, 1, true)
        val pixel = sample.getPixel(0, 0)
        if (sample != bitmap) sample.recycle()

        val alpha = Color.alpha(pixel)
        if (alpha < 64) return DEFAULT_DARK_COLOR

        // Blend 28% sampled hue into Cinemuse's dark base for guaranteed contrast.
        val blend = 0.28f
        val baseR = Color.red(DEFAULT_DARK_COLOR)
        val baseG = Color.green(DEFAULT_DARK_COLOR)
        val baseB = Color.blue(DEFAULT_DARK_COLOR)
        val r = (baseR + (Color.red(pixel) - baseR) * blend).roundToInt().coerceIn(0, 255)
        val g = (baseG + (Color.green(pixel) - baseG) * blend).roundToInt().coerceIn(0, 255)
        val b = (baseB + (Color.blue(pixel) - baseB) * blend).roundToInt().coerceIn(0, 255)
        return Color.rgb(r, g, b)
    }

    private fun dispatchAction(action: String, extras: Map<String, Any?> = emptyMap()) {
        mainHandler.post {
            actionListener?.invoke(action, extras)
        }
    }
}
