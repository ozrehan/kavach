package space.serverpod.kavach_flutter

import android.accessibilityservice.AccessibilityService
import android.graphics.Rect
import android.os.Bundle
import android.os.SystemClock
import android.view.accessibility.AccessibilityEvent
import android.content.Intent
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.view.accessibility.AccessibilityNodeInfo

/**
 * Level 2 control for blind/elder users. Runs only after the user
 * turns Kavach ON in Android Accessibility Settings. Reads visible
 * screen text aloud (via Flutter TTS), taps an item by its text, and
 * scrolls. It never enters PIN/OTP/password and never acts secretly:
 * every action comes from an explicit Kavach button/voice command.
 *
 * Floating cursor: when the user also allowed "Display over other
 * apps", the cursor first glides to the tap target and pulses, then
 * the tap happens, so anyone watching sees exactly what Kavach taps.
 * Without that permission taps still work, just without a cursor.
 * On PIN/OTP/password screens the cursor hides and no tap happens.
 */
class KavachAccessibilityService : AccessibilityService() {
    companion object {
        var instance: KavachAccessibilityService? = null
    }

    private var lastSecureCheckMs = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // No event logging or tracking. Only job here: if a PIN/OTP/
        // password screen appears while the cursor is up, hide it.
        if (!KavachCursorOverlay.isShowing) return
        val now = SystemClock.uptimeMillis()
        if (now - lastSecureCheckMs < 500L) return
        lastSecureCheckMs = now
        if (isSecureScreen()) KavachCursorOverlay.hide()
    }

    override fun onInterrupt() {}

    override fun onDestroy() {
        KavachCursorOverlay.hide()
        if (instance == this) instance = null
        super.onDestroy()
    }

    fun readScreenText(): String {
        val root = rootInActiveWindow ?: return ""
        val out = StringBuilder()
        collectText(root, out, 0)
        return out.toString().trim().take(3000)
    }

    private fun collectText(node: AccessibilityNodeInfo, out: StringBuilder, depth: Int) {
        if (depth > 25 || out.length > 3000) return
        val text = node.text?.toString()?.trim()
        val desc = node.contentDescription?.toString()?.trim()
        val label = when {
            !text.isNullOrEmpty() -> text
            !desc.isNullOrEmpty() -> desc
            else -> null
        }
        if (label != null && !out.contains(label)) {
            if (out.isNotEmpty()) out.append(". ")
            out.append(label)
        }
        for (i in 0 until node.childCount) {
            node.getChild(i)?.let { collectText(it, out, depth + 1) }
        }
    }

    /**
     * True on PIN/OTP/password screens: a password field, or clear
     * "enter PIN/OTP/password" wording. Narrow on purpose so a scam
     * message merely mentioning OTP does not block normal use.
     */
    fun isSecureScreen(): Boolean {
        val root = rootInActiveWindow ?: return false
        return hasSecureNode(root, 0)
    }

    private fun hasSecureNode(node: AccessibilityNodeInfo, depth: Int): Boolean {
        if (depth > 25) return false
        if (node.isPassword) return true
        val label = ((node.text?.toString() ?: "") + " " +
            (node.contentDescription?.toString() ?: "")).lowercase()
        val securePhrases = listOf(
            "enter pin", "upi pin", "enter your pin", "pin dalo",
            "enter otp", "otp dalo", "enter password", "password dalo",
            "enter passcode", "mpin"
        )
        if (securePhrases.any { label.contains(it) }) return true
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            if (hasSecureNode(child, depth + 1)) return true
        }
        return false
    }

    /**
     * Finds the best node for [query] by visible text OR content
     * description. Icon buttons (WhatsApp Send, Search) carry only a
     * description, so text-only search could never tap them.
     * Exact match beats prefix beats contains; clickable wins ties.
     */
    private fun findNode(query: String): AccessibilityNodeInfo? {
        val root = rootInActiveWindow ?: return null
        val wanted = synonyms(query.trim().lowercase())
        var best: AccessibilityNodeInfo? = null
        var bestScore = -1
        fun visit(node: AccessibilityNodeInfo, depth: Int) {
            if (depth > 25) return
            val labels = listOfNotNull(
                node.text?.toString()?.trim()?.lowercase(),
                node.contentDescription?.toString()?.trim()?.lowercase()
            ).filter { it.isNotEmpty() }
            for (label in labels) {
                for (w in wanted) {
                    val score = when {
                        label == w -> 100
                        label.startsWith(w) -> 60
                        label.contains(w) -> 30
                        else -> -1
                    } + if (node.isClickable || node.isEditable) 10 else 0
                    if (score > bestScore) {
                        bestScore = score
                        best = node
                    }
                }
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { visit(it, depth + 1) }
            }
        }
        visit(root, 0)
        return if (bestScore >= 0) best else null
    }

    private fun synonyms(q: String): List<String> = when (q) {
        "send", "bhejo" -> listOf("send", "bhejo")
        "search", "khojo" -> listOf("search", "khojo")
        "message", "type a message" ->
            listOf("message", "type a message", "type message")
        "back", "peeche" -> listOf("back", "navigate up")
        "call", "phone" -> listOf("call", "voice call", "phone")
        else -> listOf(q)
    }

    private fun clickableSelfOrParent(
        node: AccessibilityNodeInfo
    ): AccessibilityNodeInfo? {
        var current: AccessibilityNodeInfo? = node
        var hops = 0
        while (current != null && hops < 6) {
            if (current.isClickable) return current
            current = current.parent
            hops++
        }
        return null
    }

    /**
     * Screen-pixel centre of the item matching [query], or null.
     * Used to send the floating cursor there before tapping.
     */
    fun locateByText(query: String): Pair<Int, Int>? {
        val node = findNode(query) ?: return null
        val target = clickableSelfOrParent(node) ?: node
        val bounds = Rect()
        target.getBoundsInScreen(bounds)
        if (bounds.isEmpty) return null
        return Pair(bounds.centerX(), bounds.centerY())
    }

    /**
     * Tap the item matching [query]. With [withCursor] and overlay
     * permission, the cursor glides there first, then the tap
     * happens. Never taps on a PIN/OTP/password screen.
     */
    fun tapByText(query: String, withCursor: Boolean = true): Boolean {
        if (isSecureScreen()) {
            KavachCursorOverlay.hide()
            return false
        }
        if (withCursor && KavachCursorOverlay.canDraw(this)) {
            val point = locateByText(query)
            if (point != null) {
                KavachCursorOverlay.moveTo(this, point.first, point.second, 650L) { ok ->
                    if (ok) tapByTextImmediate(query)
                }
                return true
            }
        }
        return tapByTextImmediate(query)
    }

    /**
     * The tap itself, no cursor: ACTION_CLICK first, then a real
     * gesture tap at the item centre for apps whose nodes report
     * clickable but ignore the action (common in chat apps).
     */
    private fun tapByTextImmediate(query: String): Boolean {
        val node = findNode(query) ?: return false
        val clickable = clickableSelfOrParent(node)
        if (clickable != null &&
            clickable.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        ) {
            return true
        }
        val bounds = Rect()
        (clickable ?: node).getBoundsInScreen(bounds)
        if (bounds.isEmpty) return false
        val path = Path().apply {
            moveTo(bounds.centerX().toFloat(), bounds.centerY().toFloat())
        }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 60))
            .build()
        return dispatchGesture(gesture, null, null)
    }

    /**
     * Scroll forward. With overlay permission the cursor first
     * glides to the middle of the screen and pulses, then the
     * scroll happens. Without it, scrolls immediately.
     */
    fun scrollForward(withCursor: Boolean = true): Boolean {
        val root = rootInActiveWindow ?: return false
        val scrollable = findScrollable(root, 0) ?: return false
        if (withCursor && KavachCursorOverlay.canDraw(this)) {
            val metrics = resources.displayMetrics
            KavachCursorOverlay.moveTo(
                this,
                metrics.widthPixels / 2,
                (metrics.heightPixels * 0.6f).toInt(),
                650L
            ) { ok ->
                if (ok) {
                    scrollable.performAction(
                        AccessibilityNodeInfo.ACTION_SCROLL_FORWARD
                    )
                }
            }
            return true
        }
        return scrollable.performAction(
            AccessibilityNodeInfo.ACTION_SCROLL_FORWARD
        )
    }

    private fun findScrollable(
        node: AccessibilityNodeInfo,
        depth: Int
    ): AccessibilityNodeInfo? {
        if (depth > 25) return null
        if (node.isScrollable) return node
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findScrollable(child, depth + 1)
            if (found != null) return found
        }
        return null
    }

    /** Visible elements for the agent loop: perceive step. */
    fun readElements(): List<Map<String, Any?>> {
        val root = rootInActiveWindow ?: return emptyList()
        val out = mutableListOf<Map<String, Any?>>()
        collectElements(root, out, 0)
        return out.take(80)
    }

    private fun collectElements(
        node: AccessibilityNodeInfo,
        out: MutableList<Map<String, Any?>>,
        depth: Int
    ) {
        if (depth > 25 || out.size >= 80) return
        val text = node.text?.toString()?.trim().orEmpty()
        val desc = node.contentDescription?.toString()?.trim().orEmpty()
        val label = text.ifEmpty { desc }
        if (label.isNotEmpty() || node.isEditable) {
            val bounds = Rect()
            node.getBoundsInScreen(bounds)
            out.add(
                mapOf(
                    "text" to text,
                    "desc" to desc,
                    "clickable" to node.isClickable,
                    "editable" to node.isEditable,
                    "password" to node.isPassword,
                    "x" to bounds.centerX(),
                    "y" to bounds.centerY(),
                    "left" to bounds.left,
                    "top" to bounds.top,
                    "right" to bounds.right,
                    "bottom" to bounds.bottom
                )
            )
        }
        for (i in 0 until node.childCount) {
            node.getChild(i)?.let { collectElements(it, out, depth + 1) }
        }
    }

    /** Type into focused or first editable field. Never password. */
    fun typeText(value: String): Boolean {
        if (isSecureScreen()) return false
        val root = rootInActiveWindow ?: return false
        val field = findEditable(root, 0) ?: return false
        if (field.isPassword) return false
        field.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        field.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        val args = Bundle()
        args.putCharSequence(
            AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE,
            value
        )
        if (field.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)) {
            return true
        }
        // Some chat fields ignore SET_TEXT; paste works there.
        val clipboard = getSystemService(CLIPBOARD_SERVICE)
            as android.content.ClipboardManager
        clipboard.setPrimaryClip(
            android.content.ClipData.newPlainText("Kavach Agent", value)
        )
        return field.performAction(AccessibilityNodeInfo.ACTION_PASTE)
    }

    private fun findEditable(
        node: AccessibilityNodeInfo,
        depth: Int
    ): AccessibilityNodeInfo? {
        if (depth > 25) return null
        if (node.isEditable && !node.isPassword && node.isFocused) return node
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            val found = findEditable(child, depth + 1)
            if (found != null) return found
        }
        if (node.isEditable && !node.isPassword) return node
        return null
    }

    fun goBack(): Boolean = performGlobalAction(GLOBAL_ACTION_BACK)
    fun goHome(): Boolean = performGlobalAction(GLOBAL_ACTION_HOME)

    fun scrollBackward(): Boolean {
        val root = rootInActiveWindow ?: return false
        val scrollable = findScrollable(root, 0) ?: return false
        return scrollable.performAction(
            AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD
        )
    }

    /** Launch installed app by label (partial) or package id. */
    fun openAppByName(name: String): Boolean {
        val query = name.trim().lowercase()
        if (query.isEmpty()) return false
        val pm = packageManager
        val alias = mapOf(
            "whatsapp" to "com.whatsapp",
            "youtube" to "com.google.android.youtube",
            "maps" to "com.google.android.apps.maps",
            "google maps" to "com.google.android.apps.maps",
            "settings" to "com.android.settings",
            "chrome" to "com.android.chrome",
            "gmail" to "com.google.android.gm",
            "camera" to "com.android.camera",
            "clock" to "com.google.android.deskclock",
            "phone" to "com.google.android.dialer",
            "amazon" to "in.amazon.mShop.android.shopping",
            "flipkart" to "com.flipkart.android",
            "meesho" to "com.meesho.supply"
        )
        val pkg = alias.entries.firstOrNull { query.contains(it.key) }?.value
        if (pkg != null) {
            pm.getLaunchIntentForPackage(pkg)?.let {
                it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(it)
                return true
            }
        }
        val launch = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val apps = pm.queryIntentActivities(launch, 0)
        val match = apps.firstOrNull {
            it.loadLabel(pm).toString().lowercase() == query ||
                it.activityInfo.packageName.lowercase() == query
        } ?: apps.firstOrNull {
            it.loadLabel(pm).toString().lowercase().contains(query)
        } ?: return false
        val intent = pm.getLaunchIntentForPackage(match.activityInfo.packageName)
            ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }
}
