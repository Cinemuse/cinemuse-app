package com.github.cinemuse.app

import android.Manifest
import android.app.ActivityManager
import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.cinemuse/platform"
    private val CAST_CHANNEL = "com.cinemuse/cast_session"
    private val REQ_POST_NOTIFICATIONS = 4701

    private var askedNotificationPermission = false
    private var castChannel: MethodChannel? = null
    private val castActionListener: (String, Map<String, Any?>) -> Unit = { action, extras ->
        Handler(Looper.getMainLooper()).post {
            val payload = HashMap<String, Any?>(extras.size + 1)
            payload["action"] = action
            payload.putAll(extras)
            castChannel?.invokeMethod("onAction", payload)
        }
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "isTV") {
                val uiModeManager = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
                val isTV = uiModeManager.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION
                result.success(isTV)
            } else if (call.method == "freeMemory") {
                // What the system can still give apps, caches it can drop included.
                val memory = ActivityManager.MemoryInfo()
                (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(memory)
                result.success(memory.availMem)
            } else if (call.method == "deviceName") {
                result.success("${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}")
            } else {
                result.notImplemented()
            }
        }

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CAST_CHANNEL)
        castChannel = channel
        CastMediaService.actionListener = castActionListener
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startOrUpdate" -> {
                    maybeRequestNotificationPermission()
                    val intent = Intent(this, CastMediaService::class.java).apply {
                        action = CastMediaService.ACTION_UPDATE
                        putExtra(CastMediaService.EXTRA_TITLE, call.argument<String>("title") ?: "Cinemuse")
                        putExtra(CastMediaService.EXTRA_SUBTITLE, call.argument<String>("subtitle"))
                        putExtra(CastMediaService.EXTRA_DEVICE_NAME, call.argument<String>("deviceName") ?: "")
                        putExtra(CastMediaService.EXTRA_IMAGE_URL, call.argument<String>("imageUrl"))
                        putExtra(CastMediaService.EXTRA_IS_PLAYING, call.argument<Boolean>("isPlaying") ?: false)
                        putExtra(CastMediaService.EXTRA_IS_BUFFERING, call.argument<Boolean>("isBuffering") ?: false)
                        putExtra(CastMediaService.EXTRA_IS_LIVE, call.argument<Boolean>("isLive") ?: false)
                        putExtra(
                            CastMediaService.EXTRA_POSITION_MS,
                            (call.argument<Number>("positionMs")?.toLong()) ?: 0L
                        )
                        putExtra(
                            CastMediaService.EXTRA_DURATION_MS,
                            (call.argument<Number>("durationMs")?.toLong()) ?: 0L
                        )
                        putExtra(
                            CastMediaService.EXTRA_VOLUME_LEVEL,
                            (call.argument<Number>("volumeLevel")?.toDouble()) ?: 1.0
                        )
                        putExtra(CastMediaService.EXTRA_IS_MUTED, call.argument<Boolean>("isMuted") ?: false)
                        putExtra(CastMediaService.EXTRA_CASTING_STATUS, call.argument<String>("castingStatus"))
                        putExtra(CastMediaService.EXTRA_PLAY_LABEL, call.argument<String>("playLabel"))
                        putExtra(CastMediaService.EXTRA_PAUSE_LABEL, call.argument<String>("pauseLabel"))
                        putExtra(CastMediaService.EXTRA_STOP_LABEL, call.argument<String>("stopLabel"))
                        putExtra(CastMediaService.EXTRA_PREV_LABEL, call.argument<String>("prevLabel"))
                        putExtra(CastMediaService.EXTRA_NEXT_LABEL, call.argument<String>("nextLabel"))
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                    } catch (_: IllegalStateException) {
                        // Android can block foreground service start while backgrounded.
                    }
                    result.success(null)
                }
                "stop" -> {
                    stopService(Intent(this, CastMediaService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun maybeRequestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !askedNotificationPermission) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                askedNotificationPermission = true
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_POST_NOTIFICATIONS)
            }
        }
    }

    override fun onDestroy() {
        if (CastMediaService.actionListener === castActionListener) {
            CastMediaService.actionListener = null
        }
        castChannel = null
        super.onDestroy()
    }
}
