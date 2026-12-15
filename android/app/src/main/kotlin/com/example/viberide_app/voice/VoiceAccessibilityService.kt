package com.example.viberide_app.voice

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * System-wide automation: open target apps, find search fields, inject queries,
 * and optionally tap the first result / search action.
 *
 * Alias kept for older manifest entries via [RideSaathiVoiceAccessibilityService].
 */
open class VoiceAccessibilityService : AccessibilityService() {
    companion object {
        @Volatile
        var instance: VoiceAccessibilityService? = null

        private val PACKAGE_MAP = mapOf(
            "swiggy" to "in.swiggy.android",
            "zomato" to "com.application.zomato",
            "amazon" to "in.amazon.mShop.android.shopping",
            "flipkart" to "com.flipkart.android",
            "youtube" to "com.google.android.youtube",
            "maps" to "com.google.android.apps.maps",
            "chrome" to "com.android.chrome",
            "uber" to "com.ubercab",
            "ridesaathi" to "com.example.viberide_app",
        )

        fun resolvePackage(app: String?): String? {
            if (app.isNullOrBlank()) return null
            val key = app.trim().lowercase()
            PACKAGE_MAP[key]?.let { return it }
            return PACKAGE_MAP.entries.firstOrNull { key.contains(it.key) }?.value
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {}

    override fun onInterrupt() {}

    override fun onDestroy() {
        if (instance === this) instance = null
        super.onDestroy()
    }

    fun injectText(text: String) {
        val root = rootInActiveWindow ?: return
        val focused = findFocusedEditable(root) ?: findFirstEditable(root) ?: return
        val args = Bundle().apply {
            putCharSequence(
                AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                text,
            )
        }
        focused.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
    }

    /**
     * Launch [app] (friendly name or package), wait, then type [query] into a
     * search field and attempt to submit / open first result.
     */
    fun executeExternalCommand(app: String?, action: String?, query: String?) {
        val q = query?.trim().orEmpty()
        val act = action?.trim()?.lowercase().orEmpty()
        val pkg = resolvePackage(app)

        if (pkg != null) {
            launchPackage(pkg, q, act)
        } else if (q.isNotEmpty()) {
            launchWebSearch(q)
        }

        if (q.isEmpty()) return

        // Staged automation after the target app has time to draw.
        mainHandler.postDelayed({ tryFocusSearchAndType(q) }, 1600)
        mainHandler.postDelayed({ trySubmitSearch() }, 2400)
        if (act == "order" || act == "search") {
            mainHandler.postDelayed({ tryClickFirstResult() }, 3200)
        }
    }

    private fun launchPackage(pkg: String, query: String, action: String) {
        try {
            when {
                pkg == "com.google.android.apps.maps" && query.isNotEmpty() -> {
                    startActivity(
                        Intent(
                            Intent.ACTION_VIEW,
                            Uri.parse("geo:0,0?q=${Uri.encode(query)}"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                }
                pkg == "com.google.android.youtube" && query.isNotEmpty() -> {
                    startActivity(
                        Intent(
                            Intent.ACTION_VIEW,
                            Uri.parse("https://www.youtube.com/results?search_query=${Uri.encode(query)}"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                }
                else -> {
                    val launch = packageManager.getLaunchIntentForPackage(pkg)
                    if (launch != null) {
                        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(launch)
                    } else {
                        launchWebSearch(query.ifEmpty { pkg })
                    }
                }
            }
        } catch (_: Exception) {
            if (query.isNotEmpty()) launchWebSearch(query)
        }
    }

    private fun launchWebSearch(query: String) {
        try {
            startActivity(
                Intent(Intent.ACTION_WEB_SEARCH).putExtra("query", query)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        } catch (_: Exception) {
            try {
                startActivity(
                    Intent(
                        Intent.ACTION_VIEW,
                        Uri.parse("https://www.google.com/search?q=${Uri.encode(query)}"),
                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            } catch (_: Exception) {
            }
        }
    }

    private fun tryFocusSearchAndType(query: String) {
        val root = rootInActiveWindow ?: return
        val field = findSearchField(root) ?: findFirstEditable(root) ?: return
        field.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        field.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        val args = Bundle().apply {
            putCharSequence(
                AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
                query,
            )
        }
        field.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
    }

    private fun trySubmitSearch() {
        val root = rootInActiveWindow ?: return
        val submit = findByDesc(root, listOf("search", "go", "submit", "find"))
            ?: findByViewIdHint(root, listOf("search", "submit", "go"))
        submit?.performAction(AccessibilityNodeInfo.ACTION_CLICK)
    }

    private fun tryClickFirstResult() {
        val root = rootInActiveWindow ?: return
        val clickable = ArrayList<AccessibilityNodeInfo>()
        collectClickable(root, clickable)
        // Skip chrome chrome; pick a mid-list content row when possible.
        val candidate = clickable
            .drop(3)
            .firstOrNull { node ->
                val t = (node.text?.toString() ?: "") +
                    (node.contentDescription?.toString() ?: "")
                t.isNotBlank() && t.length in 3..80
            } ?: clickable.getOrNull(4)
        candidate?.performAction(AccessibilityNodeInfo.ACTION_CLICK)
    }

    private fun findSearchField(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        val id = node.viewIdResourceName?.lowercase().orEmpty()
        val desc = node.contentDescription?.toString()?.lowercase().orEmpty()
        val cls = node.className?.toString().orEmpty()
        val isEdit = cls.contains("EditText", ignoreCase = true) || node.isEditable
        if (isEdit && (
                id.contains("search") ||
                    desc.contains("search") ||
                    desc.contains("find") ||
                    id.contains("query")
                )
        ) {
            return node
        }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findSearchField(child)
            if (found != null) return found
        }
        return null
    }

    private fun findFirstEditable(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        if (node.isEditable ||
            node.className?.toString()?.contains("EditText", true) == true
        ) {
            return node
        }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findFirstEditable(child)
            if (found != null) return found
        }
        return null
    }

    private fun findFocusedEditable(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        if (node.isFocused && node.isEditable) return node
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findFocusedEditable(child)
            if (found != null) return found
        }
        return null
    }

    private fun findByDesc(
        node: AccessibilityNodeInfo,
        needles: List<String>,
    ): AccessibilityNodeInfo? {
        val desc = node.contentDescription?.toString()?.lowercase().orEmpty()
        val text = node.text?.toString()?.lowercase().orEmpty()
        if (node.isClickable && needles.any { desc.contains(it) || text.contains(it) }) {
            return node
        }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findByDesc(child, needles)
            if (found != null) return found
        }
        return null
    }

    private fun findByViewIdHint(
        node: AccessibilityNodeInfo,
        needles: List<String>,
    ): AccessibilityNodeInfo? {
        val id = node.viewIdResourceName?.lowercase().orEmpty()
        if (node.isClickable && needles.any { id.contains(it) }) return node
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findByViewIdHint(child, needles)
            if (found != null) return found
        }
        return null
    }

    private fun collectClickable(
        node: AccessibilityNodeInfo,
        out: MutableList<AccessibilityNodeInfo>,
    ) {
        if (node.isClickable) out.add(node)
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collectClickable(child, out)
        }
    }
}

/** Manifest-compatible name used by older RideSaathi builds. */
class RideSaathiVoiceAccessibilityService : VoiceAccessibilityService()
