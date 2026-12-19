package space.serverpod.kavach_flutter

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Level 2: Accessibility bridge. All actions fail soft when the
        // user has not enabled Kavach Agent in Accessibility Settings.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kavach/accessibility")
            .setMethodCallHandler { call, result ->
                try {
                    val service = KavachAccessibilityService.instance
                    when (call.method) {
                        "isEnabled" -> result.success(
                            service != null || accessibilityEnabledInSettings()
                        )
                        "openSettings" -> {
                            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                            result.success(true)
                        }
                        "readScreen" -> result.success(service?.readScreenText() ?: "")
                        "tapText" -> result.success(
                            service?.tapByText(
                                call.argument<String>("text") ?: "",
                                call.argument<Boolean>("withCursor") ?: true
                            ) ?: false
                        )
                        "scroll" -> result.success(
                            service?.scrollForward(
                                call.argument<Boolean>("withCursor") ?: true
                            ) ?: false
                        )
                        "scrollUp" -> result.success(service?.scrollBackward() ?: false)
                        "readElements" ->
                            result.success(service?.readElements() ?: emptyList<Any>())
                        "typeText" -> result.success(
                            service?.typeText(call.argument<String>("text") ?: "")
                                ?: false
                        )
                        "back" -> result.success(service?.goBack() ?: false)
                        "home" -> result.success(service?.goHome() ?: false)
                        "openApp" -> result.success(
                            service?.openAppByName(call.argument<String>("name") ?: "")
                                ?: false
                        )
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    when (call.method) {
                        "readScreen" -> result.success("")
                        "readElements" -> result.success(emptyList<Any>())
                        else -> result.success(false)
                    }
                }
            }

        // Floating cursor: visual pointer over other apps. Real tap
        // still comes from Accessibility; cursor hides on PIN screens.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kavach/cursor")
            .setMethodCallHandler { call, result ->
                try {
                    val service = KavachAccessibilityService.instance
                    when (call.method) {
                        "canDrawOverlays" ->
                            result.success(KavachCursorOverlay.canDraw(this))
                        "openOverlaySettings" -> {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                            result.success(true)
                        }
                        "showCursor" ->
                            result.success(KavachCursorOverlay.show(this))
                        "hideCursor" -> {
                            KavachCursorOverlay.hide()
                            result.success(true)
                        }
                        "isShowingCursor" ->
                            result.success(KavachCursorOverlay.isShowing)
                        "isSecureScreen" ->
                            result.success(service?.isSecureScreen() ?: false)
                        "locateText" -> {
                            val point = service?.locateByText(
                                call.argument<String>("text") ?: ""
                            )
                            if (point == null) {
                                result.success(null)
                            } else {
                                result.success(
                                    mapOf("x" to point.first, "y" to point.second)
                                )
                            }
                        }
                        "moveCursor" -> {
                            val x = call.argument<Int>("x") ?: 0
                            val y = call.argument<Int>("y") ?: 0
                            val duration =
                                (call.argument<Int>("durationMs") ?: 800).toLong()
                            if (service?.isSecureScreen() == true) {
                                KavachCursorOverlay.hide()
                                result.success(false)
                            } else {
                                KavachCursorOverlay.moveTo(
                                    this, x, y, duration
                                ) { ok -> result.success(ok) }
                            }
                        }
                        "demoCursor" -> {
                            val duration =
                                (call.argument<Int>("durationMs") ?: 800).toLong()
                            KavachCursorOverlay.demoCorners(
                                this, duration
                            ) { ok -> result.success(ok) }
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    when (call.method) {
                        "locateText" -> result.success(null)
                        else -> result.success(false)
                    }
                }
            }

        // Agent onboarding: mic runtime permission status.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kavach/permissions")
            .setMethodCallHandler { call, result ->
                try {
                    val perm = when (call.argument<String>("name")) {
                        "mic" -> android.Manifest.permission.RECORD_AUDIO
                                                else -> null
                    }
                    when (call.method) {
                        "check" -> result.success(
                            perm != null && checkSelfPermission(perm) ==
                                android.content.pm.PackageManager.PERMISSION_GRANTED
                        )
                        "request" -> {
                            if (perm == null) {
                                result.success(false)
                            } else {
                                requestPermissions(arrayOf(perm), 421)
                                result.success(true)
                            }
                        }
                        "openAppSettings" -> {
                            startActivity(
                                Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.parse("package:$packageName")
                                )
                            )
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.success(false)
                }
            }
    }

    /** True when Kavach Agent is switched ON in Accessibility Settings,
     *  even if the service instance has not bound to this process yet. */
    private fun accessibilityEnabledInSettings(): Boolean {
        return try {
            val enabled = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            enabled.split(':').any {
                it.contains(packageName) &&
                    it.contains("KavachAccessibilityService")
            }
        } catch (e: Exception) {
            false
        }
    }
}
