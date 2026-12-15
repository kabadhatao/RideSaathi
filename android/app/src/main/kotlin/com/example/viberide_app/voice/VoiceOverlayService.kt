package com.example.viberide_app.voice

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageView
import androidx.core.app.NotificationCompat
import com.example.viberide_app.MainActivity
import com.example.viberide_app.R
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

/**
 * System-wide floating mic bubble. Speaks to Flutter via [flutterChannel]
 * when the engine is alive; otherwise launches RideSaathi with the transcript.
 *
 * Spec name alias: [FloatingOverlayService].
 */
class VoiceOverlayService : Service() {
    companion object {
        const val CHANNEL_ID = "ridesaathi_voice_overlay"
        const val NOTIF_ID = 42026
        var flutterChannel: MethodChannel? = null
        private var running = false

        fun start(context: Context): Boolean {
            return try {
                val intent = Intent(context, VoiceOverlayService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
                true
            } catch (_: Exception) {
                false
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, VoiceOverlayService::class.java))
        }

        fun isRunning(): Boolean = running
    }

    private var windowManager: WindowManager? = null
    private var bubbleView: View? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var listening = false
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        running = true
        createNotificationChannel()
        startForeground(NOTIF_ID, buildNotification())
        showBubble()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        hideBubble()
        stopSpeech()
        super.onDestroy()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val mgr = getSystemService(NotificationManager::class.java) ?: return
        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.voice_overlay_channel),
            NotificationManager.IMPORTANCE_LOW,
        )
        mgr.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val launch = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("RideSaathi AI Voice")
            .setContentText(getString(R.string.voice_overlay_notification))
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentIntent(launch)
            .setOngoing(true)
            .build()
    }

    private fun showBubble() {
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        val size = (56 * resources.displayMetrics.density).toInt()
        val params = WindowManager.LayoutParams(
            size,
            size,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            },
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.END
            x = (16 * resources.displayMetrics.density).toInt()
            y = (180 * resources.displayMetrics.density).toInt()
        }

        val container = FrameLayout(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0xE6111111.toInt())
            }
            elevation = 12f
            clipToOutline = true
        }
        val icon = ImageView(this).apply {
            setImageResource(android.R.drawable.ic_btn_speak_now)
            setColorFilter(0xFFC6F34D.toInt())
            setPadding(size / 5, size / 5, size / 5, size / 5)
        }
        container.addView(icon, FrameLayout.LayoutParams(size, size))

        var downX = 0f
        var downY = 0f
        var startX = 0
        var startY = 0
        var moved = false

        container.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX
                    downY = event.rawY
                    startX = params.x
                    startY = params.y
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - downX).toInt()
                    val dy = (event.rawY - downY).toInt()
                    if (abs(dx) > 8 || abs(dy) > 8) moved = true
                    // END gravity: x grows leftward as positive.
                    params.x = (startX - dx).coerceAtLeast(0)
                    params.y = (startY + dy).coerceAtLeast(0)
                    windowManager?.updateViewLayout(container, params)
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) toggleListen(icon)
                    true
                }
                else -> false
            }
        }

        bubbleView = container
        windowManager?.addView(container, params)
    }

    private fun hideBubble() {
        bubbleView?.let {
            try {
                windowManager?.removeView(it)
            } catch (_: Exception) {
            }
        }
        bubbleView = null
    }

    private fun toggleListen(icon: ImageView) {
        if (listening) {
            stopSpeech()
            icon.setColorFilter(0xFFC6F34D.toInt())
            return
        }
        startSpeech(icon)
    }

    private fun startSpeech(icon: ImageView) {
        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            deliverTranscript("")
            return
        }
        stopSpeech()
        listening = true
        icon.setColorFilter(0xFFFF6B6B.toInt())

        speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
            setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {}
                override fun onBeginningOfSpeech() {}
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onPartialResults(partialResults: Bundle?) {}
                override fun onEvent(eventType: Int, params: Bundle?) {}
                override fun onEndOfSpeech() {
                    listening = false
                    mainHandler.post { icon.setColorFilter(0xFFC6F34D.toInt()) }
                }

                override fun onError(error: Int) {
                    listening = false
                    mainHandler.post { icon.setColorFilter(0xFFC6F34D.toInt()) }
                }

                override fun onResults(results: Bundle?) {
                    listening = false
                    mainHandler.post { icon.setColorFilter(0xFFC6F34D.toInt()) }
                    val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val text = list?.firstOrNull().orEmpty()
                    if (text.isNotBlank()) deliverTranscript(text)
                }
            })
        }

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "en-IN")
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        }
        try {
            speechRecognizer?.startListening(intent)
        } catch (_: Exception) {
            listening = false
            icon.setColorFilter(0xFFC6F34D.toInt())
        }
    }

    private fun stopSpeech() {
        listening = false
        try {
            speechRecognizer?.cancel()
            speechRecognizer?.destroy()
        } catch (_: Exception) {
        }
        speechRecognizer = null
    }

    private fun deliverTranscript(text: String) {
        val channel = flutterChannel
        if (channel != null) {
            mainHandler.post {
                try {
                    channel.invokeMethod("onOverlayTranscript", mapOf("text" to text))
                } catch (_: Exception) {
                    openAppWithQuery(text)
                }
            }
        } else {
            openAppWithQuery(text)
        }
    }

    private fun openAppWithQuery(text: String) {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra("voice_transcript", text)
        }
        startActivity(intent)
    }
}

/** Spec-facing alias for [VoiceOverlayService]. */
typealias FloatingOverlayService = VoiceOverlayService

