package app.cuedot

import android.accessibilityservice.AccessibilityService
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.graphics.PointF
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.SystemClock
import android.view.View
import android.view.WindowManager
import android.view.WindowManager.LayoutParams
import android.view.accessibility.AccessibilityEvent
import kotlin.math.min

/**
 * Runs while Instagram or YouTube is open. It looks for Reels and Shorts, counts them, and starts the warnings and
 * the breaks. Android only calls it for those two apps (see res/xml/watcher.xml).
 */
class Watcher : AccessibilityService() {
    private val main = Handler(Looper.getMainLooper())
    private val thread = HandlerThread("cuedot").apply { start() }
    private val worker = Handler(thread.looper)
    private val tracker = Tracker()
    private lateinit var store: Store
    private lateinit var counter: Counter

    private var looking = false
    private var changed = false
    private var lastLook = 0L
    private var nextLook = Long.MAX_VALUE

    /** A warning or break that is on its way to the screen. */
    private var coming: Stop? = null

    /** The same as [StopActivity], but as a view on top, for phones that do not let it open. */
    private var cover: View? = null

    /** Which of the two apps was open at the last look. */
    private var host: Feed? = null

    /** The counter stays at least until then, also when no video is found. */
    private var holdCounter = 0L

    /** Since when one of the two apps is open next to the break, or 0. */
    private var besideSince = 0L

    override fun onServiceConnected() {
        // With the cache on, Android sends the changes in all apps, not only in the two.
        if (Build.VERSION.SDK_INT >= 33) setCacheEnabled(false)
        store = Store.of(this)
        counter = Counter(this, store)
        running = this
        lookAt(0)
        MainActivity.switched(this)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        if (looking) changed = true else lookAt(lastLook + if (tracker.feed != null) FAST else SLOW)
    }

    private val look: Runnable = Runnable {
        nextLook = Long.MAX_VALUE
        lastLook = SystemClock.uptimeMillis()
        looking = true
        changed = false
        worker.post {
            // This asks the other app and can take a moment, so it is not on the main thread.
            val found = Screen.look(windows)
            main.post { saw(found) }
        }
    }

    /** Plans a look, unless there is one before it. */
    private fun lookAt(time: Long) {
        if (time >= nextLook) return
        nextLook = time
        main.removeCallbacks(look)
        main.postAtTime(look, time)
    }

    private fun saw(found: Screen.Look) {
        // It can be switched off while it looks.
        if (running !== this) return
        looking = false
        host = found.host
        val now = SystemClock.uptimeMillis()
        val onBreak = store.breakLeft() > 0
        if (found.host != null && onBreak) keepClosed(found.host, now) else besideSince = 0
        if (found.host == null) uncover()

        val stopped = onBreak || cover != null || StopActivity.shown != null
        val watched = tracker.look(found.seen.takeUnless { stopped }, now)
        val feed = tracker.feed
        val needed = store.settings.seconds * 1000L
        if (feed != null) {
            store.addTime(feed, watched)
            showCounter(feed)
            tracker.watchingSince?.let { if (now - it >= needed) count(feed, now) }
            counter.seconds(tracker.watchingSince, needed)
        } else {
            store.saveTime()
            if (coming == null && now > holdCounter) counter.hide()
        }

        when {
            // Android does not tell when somebody leaves the two apps. So look again while something is on the screen.
            feed != null || counter.visible || cover != null -> lookAt(min(now + OFTEN, tracker.watchingSince?.plus(needed) ?: Long.MAX_VALUE))
            changed || found.host != null && onBreak -> lookAt(now + SLOW)
        }
    }

    private fun showCounter(feed: Feed) = counter.show(store.today.count(feed), store.settings.limit(feed), feed)

    private fun count(feed: Feed, now: Long) {
        tracker.counted()
        val step = store.count(feed)
        counter.counted(store.today.count(feed), store.settings.limit(feed), feed)
        when (step) {
            Step.NOTHING -> Unit
            Step.WARNING -> stop(Stop(feed, store.today.warnings, counter.middle, now))
            Step.BREAK -> stop(Stop(feed, 0, counter.middle, now))
        }
    }

    private fun stop(stop: Stop) {
        coming = stop
        StopActivity.open(this, stop)
        main.postDelayed({
            if (coming === stop) {
                coming = null
                if (host != null) cover(stop)
            }
        }, 900)
    }

    /** Somebody opened one of the apps during the break. */
    private fun keepClosed(host: Feed, now: Long) {
        when {
            coming != null || cover != null -> Unit
            StopActivity.shown == null -> {
                besideSince = 0
                stop(Stop(host, 0, null, now))
            }
            besideSince == 0L -> besideSince = now
            // It stays there, next to the break. That happens with two apps on one screen.
            now - besideSince > 1500 -> performGlobalAction(GLOBAL_ACTION_HOME)
        }
    }

    /** [StopActivity] has taken the counter's place. On a slow phone, [cover] may have been there first. */
    fun stopShown() {
        coming = null
        uncover()
        counter.hide()
    }

    /** The warning went back into the counter. */
    fun showCounter() {
        holdCounter = SystemClock.uptimeMillis() + 800
        tracker.last?.let(::showCounter)
        lookAt(lastLook + OFTEN)
    }

    private fun cover(stop: Stop) {
        val manager = getSystemService(WindowManager::class.java)
        val fit = Fit(this, manager.maximumWindowMetrics)
        fun leave() {
            uncover()
            performGlobalAction(GLOBAL_ACTION_HOME)
        }
        val view = stop.view(this, fit, store, close = {
            (cover as? WarningView)?.shrink {
                uncover()
                showCounter()
            }
        }, leave = ::leave, openApp = ::uncover, covers = { _, _ -> })
        cover = view
        if (stop.counter != null) (view as? BreakView)?.hold()
        manager.addView(
            view,
            LayoutParams(
                fit.width, fit.height, LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
                LayoutParams.FLAG_NOT_FOCUSABLE or LayoutParams.FLAG_LAYOUT_IN_SCREEN or LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT,
            ).apply {
                layoutInDisplayCutoutMode = LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                fitInsetsTypes = 0
                title = "Cuedot"
            },
        )
        view.post {
            if (view is WarningView) view.grow()
            if (view is BreakView) stop.counter?.let(view::grow)
            // Only now, so that there is always one dot.
            counter.hide()
        }
        lookAt(lastLook + OFTEN)
    }

    private fun uncover() {
        cover?.let { getSystemService(WindowManager::class.java).removeViewImmediate(it) }
        cover = null
    }

    override fun onConfigurationChanged(new: Configuration) {
        super.onConfigurationChanged(new)
        if (running != null) counter.dock(animate = false)
    }

    override fun onInterrupt() = Unit

    override fun onDestroy() {
        super.onDestroy()
        running = null
        main.removeCallbacksAndMessages(null)
        thread.quitSafely()
        uncover()
        counter.hide()
        store.saveTime()
        MainActivity.switched(this)
    }

    companion object {
        /** The one that is on now, or null while the permission is off. */
        var running: Watcher? = null
            private set

        /** Milliseconds from one look to the next: while a video moves, when nothing moves, and outside of the videos. */
        private const val FAST = 120L
        private const val OFTEN = 250L
        private const val SLOW = 300L
    }
}
