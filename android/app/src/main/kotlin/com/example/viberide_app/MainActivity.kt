package com.example.viberide_app

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.example.viberide_app.voice.VoiceAccessibilityService
import com.example.viberide_app.voice.VoiceOverlayService

class MainActivity : FlutterActivity() {
    /** Spec channel for hybrid AI Voice automation. */
    private val automationChannelName = "com.aivoice.agent/automation"

    /** Legacy RideSaathi channel (kept for older Dart bridges). */
    private val legacyChannelName = "com.ridesaathi.app/voice_overlay"

    private var automationChannel: MethodChannel? = null
    private var legacyChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        automationChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, automationChannelName)
        legacyChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, legacyChannelName)

        VoiceOverlayService.flutterChannel = automationChannel
        wireChannel(automationChannel)
        wireChannel(legacyChannel)

        forwardVoiceTranscript(intent)
    }

    private fun wireChannel(channel: MethodChannel?) {
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "checkPermissions", "canDrawOverlays" -> {
                    result.success(
                        mapOf(
                            "microphone" to true, // Dart also checks via permission_handler
                            "overlay" to canDrawOverlays(),
                            "accessibility" to isAccessibilityEnabled(),
                        ),
                    )
                }
                "requestOverlayPermission" -> {
                    requestOverlayPermission()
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
                "startFloatingBubble", "startBubble" -> {
                    result.success(VoiceOverlayService.start(this))
                }
                "stopFloatingBubble", "stopBubble" -> {
                    VoiceOverlayService.stop(this)
                    result.success(null)
                }
                "executeExternalCommand", "launchExternal" -> {
                    val args = call.arguments as? Map<*, *>
                    val app = (args?.get("targetApp") ?: args?.get("app")) as? String
                    val action = (args?.get("action") as? String) ?: "search"
                    val query = (args?.get("query") as? String).orEmpty()
                    executeExternal(app, action, query)
                    result.success(null)
                }
                "isBubbleRunning" -> result.success(VoiceOverlayService.isRunning())
                else -> result.notImplemented()
            }
        }
    }

    private fun canDrawOverlays(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun requestOverlayPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName"),
            )
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        }
    }

    private fun isAccessibilityEnabled(): Boolean {
        val am = getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
            ?: return false
        val enabled = am.getEnabledAccessibilityServiceList(
            AccessibilityServiceInfo.FEEDBACK_ALL_MASK,
        )
        val svc = "$packageName/${VoiceAccessibilityService::class.java.name}"
        val legacy =
            "$packageName/com.example.viberide_app.voice.RideSaathiVoiceAccessibilityService"
        return enabled.any {
            val id = it.resolveInfo?.serviceInfo?.let { si ->
                "${si.packageName}/${si.name}"
            } ?: it.id
            id == svc || id == legacy || id.contains("VoiceAccessibility") ||
                id.contains("RideSaathiVoiceAccessibility")
        }
    }

    private fun executeExternal(app: String?, action: String, query: String) {
        val accessibility = VoiceAccessibilityService.instance
        if (accessibility != null) {
            accessibility.executeExternalCommand(app, action, query)
            return
        }
        // Fallback without accessibility: open Maps / web search intents.
        val lower = app?.lowercase().orEmpty()
        val intent = when {
            lower.contains("maps") -> Intent(
                Intent.ACTION_VIEW,
                Uri.parse(
                    if (query.isEmpty()) "geo:0,0"
                    else "geo:0,0?q=${Uri.encode(query)}",
                ),
            )
            query.isNotEmpty() -> Intent(Intent.ACTION_WEB_SEARCH).putExtra("query", query)
            else -> null
        }
        intent?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            if (intent != null) startActivity(intent)
        } catch (_: Exception) {
        }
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
        val payload = mapOf("text" to text)
        automationChannel?.invokeMethod("onOverlayTranscript", payload)
        legacyChannel?.invokeMethod("onOverlayTranscript", payload)
    }

    override fun onDestroy() {
        if (isFinishing) {
            VoiceOverlayService.flutterChannel = null
        }
        super.onDestroy()
    }
}
