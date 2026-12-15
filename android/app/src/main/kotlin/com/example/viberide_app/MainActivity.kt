package com.example.viberide_app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.example.viberide_app.voice.RideSaathiVoiceAccessibilityService
import com.example.viberide_app.voice.VoiceOverlayService

class MainActivity : FlutterActivity() {
    private val channelName = "com.ridesaathi.app/voice_overlay"
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        VoiceOverlayService.flutterChannel = channel

        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "canDrawOverlays" -> {
                    result.success(
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        },
                    )
                }
                "requestOverlayPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        )
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                    }
                    result.success(null)
                }
                "startBubble" -> {
                    val ok = VoiceOverlayService.start(this)
                    result.success(ok)
                }
                "stopBubble" -> {
                    VoiceOverlayService.stop(this)
                    result.success(null)
                }
                "openAccessibilitySettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        },
                    )
                    result.success(null)
                }
                "launchExternal" -> {
                    val args = call.arguments as? Map<*, *>
                    val app = args?.get("app") as? String
                    val query = args?.get("query") as? String
                    launchExternal(app, query)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // Cold-start / relaunch from overlay bubble with a transcript.
        forwardVoiceTranscript(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        forwardVoiceTranscript(intent)
    }

    private fun forwardVoiceTranscript(intent: Intent?) {
        val text = intent?.getStringExtra("voice_transcript")?.trim().orEmpty()
        if (text.isEmpty()) return
        intent?.removeExtra("voice_transcript")
        channel?.invokeMethod("onOverlayTranscript", mapOf("text" to text))
    }

    private fun launchExternal(app: String?, query: String?) {
        val q = query?.trim().orEmpty()
        // Prefer accessibility injection when service is live.
        if (q.isNotEmpty() && RideSaathiVoiceAccessibilityService.instance != null) {
            RideSaathiVoiceAccessibilityService.instance?.injectText(q)
        }

        val lower = app?.lowercase().orEmpty()
        val intent = when {
            lower.contains("maps") || lower.contains("google map") -> {
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse(
                        if (q.isEmpty()) "geo:0,0"
                        else "geo:0,0?q=${Uri.encode(q)}",
                    ),
                )
            }
            lower.contains("uber") -> {
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse(
                        if (q.isEmpty()) "https://m.uber.com/"
                        else "https://m.uber.com/ul/?action=setPickup&dropoff[formatted_address]=${Uri.encode(q)}",
                    ),
                )
            }
            lower.contains("youtube") -> {
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse(
                        if (q.isEmpty()) "https://www.youtube.com/"
                        else "https://www.youtube.com/results?search_query=${Uri.encode(q)}",
                    ),
                )
            }
            lower.contains("chrome") || lower.contains("browser") -> {
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse(
                        if (q.isEmpty()) "https://www.google.com/"
                        else "https://www.google.com/search?q=${Uri.encode(q)}",
                    ),
                )
            }
            q.isNotEmpty() -> {
                Intent(Intent.ACTION_WEB_SEARCH).putExtra("query", q)
            }
            else -> null
        }

        intent?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            if (intent != null) startActivity(intent)
        } catch (_: Exception) {
            if (q.isNotEmpty()) {
                try {
                    startActivity(
                        Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/search?q=${Uri.encode(q)}"))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                } catch (_: Exception) {
                }
            }
        }
    }

    override fun onDestroy() {
        if (isFinishing) {
            VoiceOverlayService.flutterChannel = null
        }
        super.onDestroy()
    }
}
