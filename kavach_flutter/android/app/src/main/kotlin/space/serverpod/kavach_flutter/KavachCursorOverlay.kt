package space.serverpod.kavach_flutter

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.DisplayMetrics
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateDecelerateInterpolator
import kotlin.math.max

/**
 * Visible floating cursor drawn over other apps.
 *
 * Visual only: it never receives touches (FLAG_NOT_TOUCHABLE) and the
 * real tap still comes from the Accessibility service, only after the
 * user enables both permissions. The cursor hides on secure screens
 * (PIN/OTP/password) and when the task ends.
 */
object KavachCursorOverlay {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var windowManager: WindowManager? = null
    private var cursorView: CursorView? = null
    private var params: WindowManager.LayoutParams? = null
    private var animator: ValueAnimator? = null
    // Bumped on hide() so a running demo/move chain stops instead of
    // re-showing the cursor after the user hid it.
    private var generation = 0
    private var currentX = 0
    private var currentY = 0

    val isShowing: Boolean
        get() = cursorView != null

    /** Click ring/glow pulse at the current position, if showing. */
    fun pulse() {
        cursorView?.pulse {}
    }

    fun canDraw(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(context)

    @Suppress("DEPRECATION") // TYPE_PHONE fallback for API 24-25
    fun show(context: Context): Boolean {
        if (!canDraw(context)) return false
        if (cursorView != null) return true
        return try {
            val appContext = context.applicationContext
            val wm = appContext.getSystemService(Context.WINDOW_SERVICE)
                as WindowManager
            val metrics = screenSize(appContext)
            currentX = metrics.first / 2
            currentY = metrics.second / 2
            val view = CursorView(appContext)
            val size = dp(appContext, 72)
            val layoutParams = WindowManager.LayoutParams(
                size,
                size,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                } else {
                    WindowManager.LayoutParams.TYPE_PHONE
                },
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT
            )
            layoutParams.gravity = Gravity.TOP or Gravity.START
            layoutParams.x = currentX - size / 2
            layoutParams.y = currentY - size / 2
            wm.addView(view, layoutParams)
            windowManager = wm
            cursorView = view
            params = layoutParams
            true
        } catch (e: Exception) {
            cursorView = null
            params = null
            windowManager = null
            false
        }
    }

    fun hide() {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            hideNow()
        } else {
            mainHandler.post { hideNow() }
        }
    }

    private fun hideNow() {
        generation++
        animator?.cancel()
        animator = null
        val view = cursorView
        if (view != null) {
            try {
                windowManager?.removeViewImmediate(view)
            } catch (e: Exception) {
                // Already removed; hiding must never crash the app.
            }
        }
        cursorView = null
        params = null
        windowManager = null
    }

    /** Smoothly move to (targetX, targetY), pulse a click ring, then call back. */
    fun moveTo(
        context: Context,
        targetX: Int,
        targetY: Int,
        durationMs: Long,
        onDone: (Boolean) -> Unit
    ) {
        mainHandler.post {
            if (!show(context)) {
                onDone(false)
                return@post
            }
            val view = cursorView
            val layoutParams = params
            val wm = windowManager
            if (view == null || layoutParams == null || wm == null) {
                onDone(false)
                return@post
            }
            animator?.cancel()
            val startX = currentX
            val startY = currentY
            val anim = ValueAnimator.ofFloat(0f, 1f)
            anim.duration = max(120L, durationMs)
            anim.interpolator = AccelerateDecelerateInterpolator()
            anim.addUpdateListener { valueAnimator ->
                val fraction = valueAnimator.animatedValue as Float
                currentX = (startX + (targetX - startX) * fraction).toInt()
                currentY = (startY + (targetY - startY) * fraction).toInt()
                layoutParams.x = currentX - layoutParams.width / 2
                layoutParams.y = currentY - layoutParams.height / 2
                try {
                    wm.updateViewLayout(view, layoutParams)
                } catch (e: Exception) {
                    // Overlay removed mid-flight; stop quietly.
                }
            }
            // Cancel also fires End: guard so onDone runs exactly once
            // (a second MethodChannel result would crash the app).
            var finished = false
            fun finish(ok: Boolean) {
                if (finished) return
                finished = true
                onDone(ok)
            }
            anim.addListener(object : android.animation.AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: android.animation.Animator) {
                    if (finished) return
                    view.pulse { finish(true) }
                }

                override fun onAnimationCancel(animation: android.animation.Animator) {
                    finish(false)
                }
            })
            animator = anim
            anim.start()
        }
    }

    /** Demo: visit the four screen corners so the user sees the cursor. */
    fun demoCorners(
        context: Context,
        durationMs: Long,
        onDone: (Boolean) -> Unit
    ) {
        val metrics = screenSize(context)
        val marginX = (metrics.first * 0.18).toInt()
        val marginY = (metrics.second * 0.18).toInt()
        val points = listOf(
            Pair(marginX, marginY),
            Pair(metrics.first - marginX, marginY),
            Pair(metrics.first - marginX, metrics.second - marginY),
            Pair(marginX, metrics.second - marginY),
            Pair(metrics.first / 2, metrics.second / 2)
        )
        val demoGeneration = generation
        fun step(index: Int) {
            if (generation != demoGeneration) {
                onDone(false)
                return
            }
            if (index >= points.size) {
                onDone(true)
                return
            }
            moveTo(context, points[index].first, points[index].second, durationMs) { ok ->
                if (ok) step(index + 1) else onDone(false)
            }
        }
        step(0)
    }

    @Suppress("DEPRECATION") // defaultDisplay fallback pre-API 30
    private fun screenSize(context: Context): Pair<Int, Int> {
        val wm = context.getSystemService(Context.WINDOW_SERVICE)
            as WindowManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = wm.currentWindowMetrics.bounds
            Pair(bounds.width(), bounds.height())
        } else {
            val metrics = DisplayMetrics()
            wm.defaultDisplay.getRealMetrics(metrics)
            Pair(metrics.widthPixels, metrics.heightPixels)
        }
    }

    private fun dp(context: Context, value: Int): Int =
        (value * context.resources.displayMetrics.density).toInt()

    /** Arrow pointer with a soft teal ring; pulse() expands the ring. */
    private class CursorView(context: Context) : View(context) {
        private val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(20, 184, 166)
            style = Paint.Style.STROKE
            strokeWidth = 6f
        }
        private val glowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.argb(70, 20, 184, 166)
            style = Paint.Style.FILL
        }
        private val arrowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(10, 30, 60)
            style = Paint.Style.FILL
        }
        private val arrowEdgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = 4f
            strokeJoin = Paint.Join.ROUND
        }
        private var pulseFraction = 0f
        private var pulseAnimator: ValueAnimator? = null

        fun pulse(onDone: () -> Unit) {
            pulseAnimator?.cancel()
            val anim = ValueAnimator.ofFloat(0f, 1f)
            anim.duration = 420L
            anim.addUpdateListener { valueAnimator ->
                pulseFraction = valueAnimator.animatedValue as Float
                invalidate()
            }
            var finished = false
            fun finish() {
                if (finished) return
                finished = true
                pulseFraction = 0f
                invalidate()
                onDone()
            }
            anim.addListener(object : android.animation.AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: android.animation.Animator) {
                    finish()
                }

                override fun onAnimationCancel(animation: android.animation.Animator) {
                    finish()
                }
            })
            pulseAnimator = anim
            anim.start()
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val cx = width / 2f
            val cy = height / 2f
            val baseRadius = width * 0.30f
            canvas.drawCircle(cx, cy, baseRadius, glowPaint)
            if (pulseFraction > 0f) {
                val ringAlpha = ((1f - pulseFraction) * 255).toInt()
                ringPaint.alpha = ringAlpha
                canvas.drawCircle(
                    cx,
                    cy,
                    baseRadius + pulseFraction * width * 0.20f,
                    ringPaint
                )
                ringPaint.alpha = 255
            }
            canvas.drawCircle(cx, cy, baseRadius, ringPaint)
            // Classic pointer arrow, tip at the centre of the ring.
            val s = width * 0.16f
            val path = Path()
            path.moveTo(cx, cy)
            path.lineTo(cx, cy + s * 1.9f)
            path.lineTo(cx + s * 0.55f, cy + s * 1.35f)
            path.lineTo(cx + s * 0.95f, cy + s * 2.1f)
            path.lineTo(cx + s * 1.35f, cy + s * 1.9f)
            path.lineTo(cx + s * 0.95f, cy + s * 1.15f)
            path.lineTo(cx + s * 1.55f, cy + s * 1.15f)
            path.close()
            canvas.drawPath(path, arrowPaint)
            canvas.drawPath(path, arrowEdgePaint)
        }
    }
}
