package app.cuedot

import android.accessibilityservice.AccessibilityService
import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.PointF
import android.graphics.Rect
import android.os.SystemClock
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.view.WindowManager.LayoutParams
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sqrt

/** Keeps the counter on top of Instagram and YouTube. It can be dragged and sticks to the nearer side. */
class Counter(service: AccessibilityService, private val store: Store) {
    private val manager = service.getSystemService(WindowManager::class.java)
    private val density = service.resources.displayMetrics.density
    private val view = CounterView(service)
    private val size = (CounterView.WINDOW * density).toInt()
    private val slop = ViewConfiguration.get(service).scaledTouchSlop
    private var docking: ValueAnimator? = null
    private val place = LayoutParams(
        size, size, LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
        LayoutParams.FLAG_NOT_FOCUSABLE or LayoutParams.FLAG_LAYOUT_IN_SCREEN or LayoutParams.FLAG_LAYOUT_NO_LIMITS,
        PixelFormat.TRANSLUCENT,
    ).apply {
        gravity = Gravity.TOP or Gravity.LEFT
        layoutInDisplayCutoutMode = LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        fitInsetsTypes = 0
        title = "Cuedot counter"
    }
    var visible = false
        private set

    init {
        drag()
    }

    fun show(count: Int, limit: Int, feed: Feed) {
        view.set(count, limit, feed)
        if (visible) return
        visible = true
        dock(animate = false)
        manager.addView(view, place)
    }

    fun counted(count: Int, limit: Int, feed: Feed) = view.set(count, limit, feed, roll = true)

    fun seconds(since: Long?, needed: Long) = view.seconds(since, needed)

    fun hide() {
        if (!visible) return
        visible = false
        docking?.cancel()
        view.seconds(null, 1)
        manager.removeViewImmediate(view)
    }

    /** The middle of the counter on the screen, in pixels. */
    val middle: PointF get() = PointF(place.x + size / 2f, place.y + size / 2f)

    /** Puts the counter at its side of the screen, also after the screen turned. */
    fun dock(animate: Boolean = true) {
        val screen = manager.maximumWindowMetrics.bounds
        val inset = (12 - CounterView.MARGIN) * density
        val x = if (store.counterOnRight) (screen.width() - size - inset).toInt() else inset.toInt()
        val y = (store.counterDown * screen.height() - CounterView.MARGIN * density).toInt()
        docking?.cancel()
        if (!animate || !ValueAnimator.areAnimatorsEnabled()) return move(x, y)
        val fromX = place.x
        val fromY = place.y
        docking = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 320
            interpolator = Style.OUT
            addUpdateListener {
                val f = it.animatedValue as Float
                move((fromX + (x - fromX) * f).toInt(), (fromY + (y - fromY) * f).toInt())
            }
            start()
        }
    }

    private fun move(x: Int, y: Int) {
        place.x = x
        place.y = y
        if (view.isAttachedToWindow) manager.updateViewLayout(view, place)
    }

    @SuppressLint("ClickableViewAccessibility") // There is nothing to tap, only to drag.
    private fun drag() {
        val finger = PointF()
        val start = PointF()
        var moving = false
        view.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    docking?.cancel()
                    finger.set(event.rawX, event.rawY)
                    start.set(place.x.toFloat(), place.y.toFloat())
                    moving = false
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - finger.x
                    val dy = event.rawY - finger.y
                    if (hypot(dx, dy) > slop) moving = true
                    if (moving) move((start.x + dx).toInt(), (start.y + dy).toInt())
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (moving) letGo()
            }
            true
        }
    }

    private fun letGo() {
        val screen = manager.maximumWindowMetrics.bounds
        store.counterOnRight = middle.x > screen.width() / 2
        store.counterDown = keepOnScreen(place.y + CounterView.MARGIN * density, screen) / screen.height()
        dock()
    }

    /** Clear of the status bar and of the buttons at the bottom. */
    private fun keepOnScreen(y: Float, screen: Rect) = y.coerceAtMost(screen.height() - 206 * density).coerceAtLeast(112 * density)
}

/** The number, the dot that grows with it, and an arc for the seconds until a video counts. */
@SuppressLint("ViewConstructor")
class CounterView(context: Context) : View(context) {
    private val dp = resources.displayMetrics.density
    private val well = Style.paint(Style.WELL).apply { setShadowLayer(6 * dp, 0f, 1.5f * dp, 0x66000000) }
    private val dot = Style.paint(Style.DOT)
    private val ring = Style.paint(0x4DFFFFFF).apply { style = Paint.Style.STROKE; strokeWidth = 2 * dp }
    private val arc = Style.paint(Style.WHITE).apply { style = Paint.Style.STROKE; strokeWidth = 3 * dp }
    private val digits = Style.paint(Style.WHITE).apply {
        typeface = Style.font(context, 600)
        textAlign = Paint.Align.CENTER
        letterSpacing = -.03f
    }
    private val edge = Path()
    private val digit = Rect()

    private var count = -1
    private var before = -1
    private var limit = 1
    private var feed: Feed? = null
    private var radius = 0f
    private var rolled = 1f
    private var rolling: ValueAnimator? = null
    private var growing: ValueAnimator? = null

    private var since: Long? = null
    private var needed = 1L
    private var letGoAt = 0L
    private var letGoFrom = 0f

    fun set(count: Int, limit: Int, feed: Feed, roll: Boolean = false) {
        if (count == this.count && limit == this.limit && feed == this.feed) return
        before = this.count
        this.count = count
        this.limit = limit
        this.feed = feed
        contentDescription = "$count of $limit ${feed.label}"
        val goal = if (count >= limit) DOT_FULL * dp else SIZE / 2 * dp * sqrt(count.toFloat() / limit)
        rolling?.cancel()
        growing?.cancel()
        if (roll && ValueAnimator.areAnimatorsEnabled()) {
            rolling = animate(0f, 1f, 240) { rolled = it }
            growing = animate(radius, goal, 480) { radius = it }
        } else {
            rolled = 1f
            radius = goal
        }
        invalidate()
    }

    private fun animate(from: Float, to: Float, ms: Long, set: (Float) -> Unit) = ValueAnimator.ofFloat(from, to).apply {
        duration = ms
        interpolator = Style.OUT
        addUpdateListener { set(it.animatedValue as Float); invalidate() }
        start()
    }

    /** Draws the arc from [since] on. Null lets it go: it runs back, or fades when the video counted. */
    fun seconds(since: Long?, needed: Long) {
        if (since == this.since) return
        val now = SystemClock.uptimeMillis()
        letGoFrom = this.since?.let { part(now, it) } ?: 0f
        letGoAt = now
        this.since = since
        this.needed = needed
        invalidate()
    }

    private fun part(now: Long, since: Long) = ((now - since).toFloat() / needed).coerceIn(0f, 1f)

    override fun onDraw(canvas: Canvas) {
        val c = width / 2f
        canvas.drawCircle(c, c, SIZE / 2 * dp, well)
        number(canvas, c, Style.WHITE)
        if (radius > 0) {
            edge.reset()
            edge.addCircle(c, c, radius, Path.Direction.CW)
            canvas.save()
            canvas.clipPath(edge)
            canvas.drawCircle(c, c, radius, dot)
            number(canvas, c, Style.BLACK)
            canvas.restore()
        }
        val full = count >= limit
        if (!full) canvas.drawCircle(c, c, 27 * dp, ring)
        seconds(canvas, c, if (full) Style.BLACK else Style.WHITE)
    }

    private fun number(canvas: Canvas, c: Float, color: Int) {
        val half = 13 * dp
        canvas.save()
        canvas.clipRect(0f, c - half, width.toFloat(), c + half)
        digits.color = color
        if (rolled < 1) one(canvas, before, c, c - 2.2f * half * rolled)
        one(canvas, count, c, c + 2.2f * half * (1 - rolled))
        canvas.restore()
    }

    private fun one(canvas: Canvas, n: Int, x: Float, y: Float) {
        digits.textSize = dp * textSize(n)
        digits.getTextBounds("0", 0, 1, digit)
        canvas.drawText(n.toString(), x, y + digit.height() / 2f, digits)
    }

    private fun seconds(canvas: Canvas, c: Float, color: Int) {
        val now = SystemClock.uptimeMillis()
        val start = since
        val gone = ((now - letGoAt) / 160f).coerceIn(0f, 1f)
        arc.color = color
        val part = when {
            start != null -> part(now, start)
            letGoFrom >= 1f -> { arc.alpha = (255 * (1 - gone)).toInt(); 1f }
            else -> letGoFrom * (1 - Style.OUT.getInterpolation(gone))
        }
        val r = 26.5f * dp
        if (part > 0) canvas.drawArc(c - r, c - r, c + r, c + r, -90f, 360 * min(part, 1f), false, arc)
        if (start != null && part < 1 || start == null && gone < 1 && letGoFrom > 0) postInvalidateOnAnimation()
    }

    companion object {
        const val SIZE = 56f

        /** Room around the counter for its shadow. */
        const val MARGIN = 8
        const val WINDOW = SIZE + 2 * MARGIN

        /** A little more than the counter, so no dark edge is left when the limit is reached. */
        const val DOT_FULL = 28f

        fun textSize(n: Int) = when { n < 100 -> 21; n < 1000 -> 17; else -> 13 }
    }
}
