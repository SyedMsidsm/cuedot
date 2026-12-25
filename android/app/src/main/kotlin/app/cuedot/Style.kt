package app.cuedot

import android.animation.ObjectAnimator
import android.animation.PropertyValuesHolder
import android.animation.StateListAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.text.LineBreaker
import android.text.SpannableString
import android.text.style.LineHeightSpan
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.view.WindowMetrics
import android.view.animation.PathInterpolator
import android.widget.Button
import android.widget.FrameLayout
import android.widget.TextView
import kotlin.math.max
import kotlin.math.min

/** Colours, curves and type for everything that sits on top of other apps. The numbers come from design/design.md. */
object Style {
    const val DOT = 0xFFFFC21A.toInt()
    const val WELL = 0xFF0E0F10.toInt()
    const val NIGHT = 0xFF1B1C1E.toInt()
    const val NIGHT_RAISED = 0xFF2F3235.toInt()
    const val LIGHT = 0xFFF4F4F2.toInt()
    const val LIGHT_2 = 0xFFBCBEC1.toInt()
    const val BLACK = 0xFF000000.toInt()
    const val BLACK_2 = 0xBD000000.toInt()
    const val BLACK_10 = 0x1A000000
    const val WHITE = 0xFFFFFFFF.toInt()

    val OUT = PathInterpolator(.23f, 1f, .32f, 1f)
    val IN_OUT = PathInterpolator(.77f, 0f, .175f, 1f)

    private val fonts = HashMap<Int, Typeface>()

    /** The same Lexend files the Flutter screens use. */
    fun font(context: Context, weight: Int): Typeface = fonts.getOrPut(weight) {
        val name = when (weight) { 400 -> "Regular"; 500 -> "Medium"; else -> "SemiBold" }
        Typeface.createFromAsset(context.assets, "flutter_assets/fonts/Lexend-$name.ttf")
    }

    fun paint(color: Int) = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }

    /** [size] and [line] are in pixels. */
    fun text(context: Context, words: String, size: Float, line: Float, color: Int, weight: Int = 400) = TextView(context).apply {
        text = SpannableString(words).apply { setSpan(LineHeight(line.toInt()), 0, length, 0) }
        typeface = font(context, weight)
        setTextSize(TypedValue.COMPLEX_UNIT_PX, size)
        setTextColor(color)
        includeFontPadding = false
        breakStrategy = LineBreaker.BREAK_STRATEGY_BALANCED
    }

    /** Makes every line exactly this high, with the words in the middle of it. */
    private class LineHeight(private val px: Int) : LineHeightSpan {
        override fun chooseHeight(text: CharSequence, start: Int, end: Int, top: Int, height: Int, fm: Paint.FontMetricsInt) {
            fm.ascent -= Math.floorDiv(px - (fm.descent - fm.ascent), 2)
            fm.descent = fm.ascent + px
            fm.top = fm.ascent
            fm.bottom = fm.descent
        }
    }

    /** [size], [side] and [corner] are in pixels. */
    fun button(context: Context, words: String, size: Float, side: Int, corner: Float, back: Int, color: Int, action: () -> Unit) =
        Button(context, null, 0, 0).apply {
            text = words
            typeface = font(context, 500)
            setTextSize(TypedValue.COMPLEX_UNIT_PX, size)
            setTextColor(color)
            setPadding(side, 0, side, 0)
            gravity = Gravity.CENTER
            maxLines = 1
            isFocusable = true
            background = GradientDrawable().apply { setColor(back); cornerRadius = corner }
            stateListAnimator = press(this)
            setOnClickListener { action() }
        }

    private fun press(button: View) = StateListAnimator().apply {
        addState(intArrayOf(android.R.attr.state_pressed), scale(button, .97f))
        addState(intArrayOf(), scale(button, 1f))
    }

    private fun scale(view: View, to: Float) = ObjectAnimator.ofPropertyValuesHolder(
        view, PropertyValuesHolder.ofFloat(View.SCALE_X, to), PropertyValuesHolder.ofFloat(View.SCALE_Y, to),
    ).setDuration(140).apply { interpolator = OUT }

    /** Lets words come in: a short fade and a small step up. */
    fun rise(view: View, wait: Long, step: Float) {
        view.alpha = 0f
        view.translationY = step
        view.animate().alpha(1f).translationY(0f).setStartDelay(wait).setDuration(240).setInterpolator(OUT)
    }

    /** 1 minute, 30 minutes, 1 hour, 24 hours */
    fun length(minutes: Int): String {
        val (n, unit) = if (minutes < 60) minutes to "minute" else minutes / 60 to "hour"
        return "$n $unit${if (n == 1) "" else "s"}"
    }

    fun videos(n: Int) = "$n video${if (n == 1) "" else "s"}"
}

/** The design is drawn for a screen of 390 by 844. This fits it on any other one, in pixels. */
class Fit(context: Context, metrics: WindowMetrics) {
    private val density = context.resources.displayMetrics.density
    val width = metrics.bounds.width()
    val height = metrics.bounds.height()

    /** Pixels for one unit of the design. */
    val unit = min(min(width / 390f, height / 700f), 1.3f * density)

    /** The text size set on the phone, as far as the layout can take it. */
    val type = unit * context.resources.configuration.fontScale.coerceIn(1f, 1.3f)

    private val left = (width - 390 * unit) / 2
    private val top = (height - 844 * unit) * .4f

    /** The space under the buttons at the bottom, clear of the navigation bar. */
    val foot = max(40 * unit, metrics.windowInsets.getInsetsIgnoringVisibility(WindowInsets.Type.navigationBars()).bottom + 16 * density)

    fun x(design: Int) = left + design * unit
    fun y(design: Int) = top + design * unit
    fun size(design: Int) = (design * unit).toInt()

    /** A place for a view: [left] and [right] are its distance to the sides. */
    fun place(top: Int, left: Int = 32, right: Int = 32, height: Int = WRAP_CONTENT) =
        FrameLayout.LayoutParams(size(390 - left - right), height).apply {
            leftMargin = x(left).toInt()
            topMargin = y(top).toInt()
        }
}

/** A yellow circle. What is inside this view is only visible where the circle is. */
open class Dot(context: Context) : FrameLayout(context) {
    private val yellow = Style.paint(Style.DOT)
    private val edge = Path()
    private var x0 = 0f
    private var y0 = 0f
    private var radius = 0f

    init {
        setWillNotDraw(false)
    }

    fun circle(x: Float, y: Float, r: Float) {
        x0 = x
        y0 = y
        radius = r
        invalidate()
    }

    override fun dispatchDraw(canvas: Canvas) {
        canvas.drawCircle(x0, y0, radius, yellow)
        edge.reset()
        edge.addCircle(x0, y0, radius, Path.Direction.CW)
        canvas.save()
        canvas.clipPath(edge)
        super.dispatchDraw(canvas)
        canvas.restore()
    }
}
