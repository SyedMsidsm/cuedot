package app.cuedot

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PointF
import android.text.format.DateFormat
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
import java.util.Date
import kotlin.math.hypot
import kotlin.math.max

/** The break. The dot covers the whole screen at the start and is as small as the counter when the time is up. */
@SuppressLint("ViewConstructor")
class BreakView(
    context: Context,
    private val fit: Fit,
    private val feed: Feed,
    private val store: Store,
    private val leave: () -> Unit,
    private val openApp: () -> Unit,
    /** Tells whether the yellow reaches the status bar and the navigation bar. */
    private val covers: (top: Boolean, bottom: Boolean) -> Unit,
) : FrameLayout(context) {
    private class Side(val text: Int, val soft: Int, val button: Int, val onButton: Int)

    private val middleX = fit.x(195)
    private val middleY = fit.y(372)
    private val small = CounterView.SIZE / 2 * resources.displayMetrics.density
    private val full = hypot(max(middleX, fit.width - middleX), max(middleY, fit.height - middleY))
    private val dark = FrameLayout(context)
    private val yellow = Dot(context)
    private val clocks = mutableListOf<ClockView>()
    private val soft = mutableListOf<View>()
    private val tick = Runnable { paint() }
    private var opening = false

    init {
        // Everything is there twice, in light on dark and in black on yellow. The dot decides which one shows where.
        fill(dark, Side(Style.LIGHT, Style.LIGHT_2, Style.LIGHT, Style.NIGHT))
        fill(yellow, Side(Style.BLACK, Style.BLACK_2, Style.BLACK, Style.WHITE))
        dark.setBackgroundColor(Style.NIGHT)
        dark.importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
        addView(dark)
        addView(yellow)
        accessibilityPaneTitle = "Break"
    }

    private fun fill(box: FrameLayout, side: Side) {
        val day = store.today
        val settings = store.settings
        val end = DateFormat.getTimeFormat(context).format(Date(System.currentTimeMillis() + store.breakLeft()))
        val why = Feed.entries.filter { day.count(it) > settings.limit(it) }
            .joinToString("\n") { "${day.count(it)} ${it.label} today. Your limit is ${settings.limit(it)}." }
        val clock = ClockView(context, fit, side.text)
        clocks += clock
        box.addView(text("Break", 28, 36, side.text, 500), fit.place(256))
        box.addView(clock, fit.place(316, 0, 0, fit.size(112)))
        box.addView(text("Instagram and YouTube\nopen at $end", 18, 26, side.text), fit.place(460))
        box.addView(text(why, 16, 26, side.soft), fit.place(460 + (60 * fit.type / fit.unit).toInt()))
        box.addView(button("Go to home screen", side.button, side.onButton, leave), foot(0))
        soft += (0 until box.childCount).map(box::getChildAt)
    }

    private fun text(words: String, size: Int, line: Int, color: Int, weight: Int = 400): TextView =
        Style.text(context, words, size * fit.type, line * fit.type, color, weight).apply { gravity = Gravity.CENTER_HORIZONTAL }

    private fun button(words: String, back: Int, color: Int, action: () -> Unit) =
        Style.button(context, words, 16 * fit.type, fit.size(20), 16 * fit.unit, back, color, action)

    /** A place at the bottom. 0 is the lowest one. */
    private fun foot(row: Int) = fit.place(0, 20, 20, fit.size(52)).apply {
        gravity = Gravity.BOTTOM
        topMargin = 0
        bottomMargin = (fit.foot + row * 60 * fit.unit).toInt()
    }

    override fun onWindowVisibilityChanged(visibility: Int) {
        super.onWindowVisibilityChanged(visibility)
        removeCallbacks(tick)
        if (visibility == VISIBLE && !opening) paint()
    }

    /** Shows nothing until [grow]. */
    fun hold() {
        opening = true
        visibility = INVISIBLE
    }

    /** Spreads out of the counter over the whole screen. */
    fun grow(counter: PointF) {
        opening = true
        visibility = VISIBLE
        dark.visibility = INVISIBLE
        soft.forEach { Style.rise(it, 420, 8 * fit.unit) }
        clocks.forEach { it.show(store.breakLeft()) }
        val all = hypot(max(counter.x, fit.width - counter.x), max(counter.y, fit.height - counter.y))
        ValueAnimator.ofFloat(small, all).apply {
            duration = 700
            interpolator = Style.IN_OUT
            addUpdateListener { yellow.circle(counter.x, counter.y, it.animatedValue as Float) }
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    opening = false
                    dark.visibility = VISIBLE
                    paint()
                }
            })
            start()
        }
    }

    /** Once a second, until the time is up. */
    private fun paint() {
        val left = store.breakLeft()
        if (left == 0L) return over()
        val radius = small + (full - small) * left / store.breakLength
        yellow.circle(middleX, middleY, radius)
        clocks.forEach { it.show(left) }
        // The icons of the phone sit in the corners, the bar at the bottom in the middle.
        covers(radius > hypot(middleX - fit.size(32), middleY - fit.size(20)), radius > fit.height - middleY)
        postDelayed(tick, left % 1000 + 1)
    }

    private fun over() {
        removeAllViews()
        setBackgroundColor(Style.NIGHT)
        val dot = Dot(context).apply { circle(middleX, middleY, small) }
        val over = store.today.count(feed) - store.settings.limit(feed)
        val more = if (over > 0) " You are still $over over today, so the next warning comes in ${Style.videos(store.settings.gap)}." else ""
        val title = text("Break over", 28, 36, Style.LIGHT, 500)
        val about = text("Warnings are back to 0.$more", 17, 26, Style.LIGHT_2)
        val open = button("Open ${feed.host}", Style.LIGHT, Style.NIGHT, openApp)
        val later = button("Not now", Style.NIGHT_RAISED, Style.LIGHT, leave)
        addView(dot)
        addView(title, fit.place(428))
        addView(about, fit.place(440 + (36 * fit.type / fit.unit).toInt()))
        addView(open, foot(1))
        addView(later, foot(0))
        listOf(title, about, open, later).forEach { Style.rise(it, 0, 8 * fit.unit) }
        accessibilityPaneTitle = "Break over"
        covers(false, false)
    }
}

/** The time left. Every digit has its own place, so nothing moves sideways when the seconds change. */
@SuppressLint("ViewConstructor")
private class ClockView(context: Context, private val fit: Fit, color: Int) : View(context) {
    private val paint = Style.paint(color).apply { typeface = Style.font(context, 500) }
    private var time = ""

    fun show(ms: Long) {
        val left = (ms + 999) / 1000
        val h = left / 3600
        val m = left / 60 % 60
        val text = if (h > 0) "$h:%02d:%02d".format(m, left % 60) else "$m:%02d".format(left % 60)
        if (text == time) return
        time = text
        contentDescription = "$text left"
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val size = fit.unit * if (time.length > 5) 82 else 108
        fun room(c: Char) = size * if (c == ':') .3f else .61f
        val cut = time.indexOf(':').coerceAtLeast(0)
        val first = time.take(cut)
        val rest = time.drop(cut)
        paint.textSize = size
        paint.letterSpacing = -.03f
        val firstWidth = paint.measureText(first)
        val base = height / 2f + size * .375f
        var at = (width - firstWidth - rest.map(::room).sum()) / 2
        paint.textAlign = Paint.Align.LEFT
        canvas.drawText(first, at, base, paint)
        at += firstWidth
        paint.letterSpacing = 0f
        paint.textAlign = Paint.Align.CENTER
        for (c in rest) {
            canvas.drawText("$c", at + room(c) / 2, if (c == ':') base - size * .05f else base, paint)
            at += room(c)
        }
    }
}
