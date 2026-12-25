package app.cuedot

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.PointF
import android.view.HapticFeedbackConstants
import android.view.View
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.widget.LinearLayout

/** One of the three warnings. The dot grows out of the counter, and further each time. */
@SuppressLint("ViewConstructor")
class WarningView(
    context: Context,
    private val fit: Fit,
    private val level: Int,
    feed: Feed,
    store: Store,
    private val counter: PointF,
    stopNow: () -> Unit,
    keepWatching: () -> Unit,
) : Dot(context) {
    /** Where the circle ends up and how big everything in it is, in units of the design. */
    private enum class Size(
        val title: String, val radius: Int, val x: Int, val y: Int,
        val left: Int, val right: Int, val top: Int, val high: Int,
        val titleSize: Int, val number: Int, val text: Int, val line: Int,
        val button: Int, val buttonText: Int, val buttonSide: Int, val corner: Int, val space: Int,
    ) {
        FIRST("First warning", 236, 262, 280, 76, 20, 148, 246, 20, 88, 16, 22, 48, 15, 16, 14, 18),
        SECOND("Second warning", 324, 250, 374, 32, 32, 192, 296, 26, 116, 18, 26, 52, 16, 20, 16, 18),
        LAST("Last warning", 432, 230, 330, 32, 32, 140, 354, 34, 148, 20, 28, 56, 16, 20, 16, 26),
    }

    private val size = Size.entries[level - 1]
    private val count = store.today.count(feed)
    private val words = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
    private val number = Style.text(context, "$count", size.number * fit.unit, size.number * fit.unit, Style.BLACK, 500)
    private val soft: List<View>
    private var open = 0f
    private var moving: ValueAnimator? = null

    /** The last warning reaches the status bar, so the icons there have to be black. */
    val coversTop = size == Size.LAST

    init {
        val settings = store.settings
        fun text(words: String, size: Int, line: Int, color: Int, weight: Int) =
            Style.text(context, words, size * fit.type, line * fit.type, color, weight)

        val title = text(size.title, size.titleSize, size.titleSize + 6, Style.BLACK, 500).apply { letterSpacing = -.01f }
        number.letterSpacing = -.05f
        val limit = text("${feed.label} today. Your limit is ${settings.limit(feed)}.", size.text, size.line, Style.BLACK_2, 400)
        val left = Rules.untilBreak(store.today, settings)
        val ahead = text(
            "$left more and both apps close for ${Style.length(settings.breakMinutes)}.",
            size.text, size.line, Style.BLACK, 500,
        )
        val stop = button("Stop now", Style.BLACK, Style.WHITE, stopNow)
        val keep = button("Keep watching", Style.BLACK_10, Style.BLACK, keepWatching)
        val buttons = LinearLayout(context).apply {
            clipChildren = false
            // With big letters there is no room for them next to each other.
            val needed = listOf(stop, keep).sumOf { it.measure(0, 0); it.measuredWidth } + fit.size(8)
            val fits = needed <= fit.size(390 - size.left - size.right)
            orientation = if (fits) LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
            addView(stop)
            addView(keep, if (fits) margin(left = 8) else margin(top = 8))
        }
        words.clipChildren = false
        words.addView(title)
        words.addView(number, margin())
        words.addView(limit)
        words.addView(ahead)
        words.addView(buttons, margin(top = size.space))
        addView(words, fit.place(size.top, size.left, size.right))
        soft = listOf(title, limit, ahead, buttons)
        soft.forEach { it.alpha = 0f }
        accessibilityPaneTitle = size.title
    }

    private fun button(words: String, back: Int, color: Int, action: () -> Unit) = Style.button(
        context, words, size.buttonText * fit.type, fit.size(size.buttonSide), size.corner * fit.unit, back, color, action,
    ).apply { setHeight(fit.size(size.button)) }

    private fun margin(top: Int = 0, left: Int = 0) = LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply {
        topMargin = fit.size(top)
        leftMargin = fit.size(left)
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        super.onLayout(changed, l, t, r, b)
        move(open)
    }

    /** Everything at once, for when the phone was turned. */
    fun show() {
        soft.forEach { it.alpha = 1f }
        move(1f)
    }

    /** Out of the counter. Until then this looks exactly like the counter, so nobody sees one take over from the other. */
    fun grow() {
        soft.forEach { Style.rise(it, if (it is LinearLayout) 220 else 160, 8 * fit.unit) }
        go(1f, 480)
        repeat(level) { postDelayed({ performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK) }, it * 160L) }
    }

    /** Back into the counter. */
    fun shrink(done: () -> Unit) {
        soft.forEach { it.animate().alpha(0f).setStartDelay(0).setDuration(120) }
        go(0f, 320, done)
    }

    private fun go(to: Float, ms: Long, done: () -> Unit = {}) {
        moving?.removeAllListeners()
        moving?.cancel()
        moving = ValueAnimator.ofFloat(open, to).apply {
            duration = ms
            interpolator = Style.OUT
            addUpdateListener { move(it.animatedValue as Float) }
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) = done()
            })
            start()
        }
    }

    /** 0 is the counter, 1 is the whole warning. The number travels between its place in the one and in the other. */
    private fun move(to: Float) {
        open = to
        val density = resources.displayMetrics.density
        // Bigger letters need more room. Then the circle grows with them.
        val extra = (words.height - fit.size(size.high)).coerceAtLeast(0)
        circle(
            mix(counter.x, fit.x(size.x), to),
            mix(counter.y, fit.y(size.y) + extra / 2, to),
            mix(CounterView.SIZE / 2 * density, size.radius * fit.unit + extra * .6f, to),
        )
        val scale = mix(CounterView.textSize(count) * density / (size.number * fit.unit), 1f, to)
        number.scaleX = scale
        number.scaleY = scale
        number.translationX = mix(counter.x - (words.left + number.left + number.width / 2f), 0f, to)
        number.translationY = mix(counter.y - (words.top + number.top + number.height / 2f), 0f, to)
    }

    private fun mix(a: Float, b: Float, part: Float) = a + (b - a) * part
}
