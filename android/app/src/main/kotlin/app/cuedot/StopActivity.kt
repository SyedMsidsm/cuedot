package app.cuedot

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.PointF
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.SystemClock
import android.view.View
import android.view.WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS
import android.view.WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS
import android.window.OnBackInvokedDispatcher

/** A warning ([level] 1 to 3) or the break ([level] 0). [counter] is where the dot grows from, if it should grow. */
class Stop(val feed: Feed, val level: Int, val counter: PointF?, val since: Long) {
    /** Makes the view for it. [close] goes back to the video, [leave] goes to the home screen. */
    fun view(
        context: Context, fit: Fit, store: Store,
        close: () -> Unit, leave: () -> Unit, openApp: () -> Unit, covers: (Boolean, Boolean) -> Unit,
    ): View = when {
        level == 0 -> BreakView(context, fit, feed, store, leave, openApp, covers)
        else -> WarningView(context, fit, level, feed, store, counter ?: PointF(), leave, close)
    }

    companion object {
        /** The counter first shows the new number and its full dot. Then the dot grows. */
        const val WAIT = 420L
    }
}

/**
 * Shows a warning or the break on top of Instagram and YouTube. It is a see-through activity and not just a view on top,
 * because then the two apps notice and pause their video.
 */
class StopActivity : Activity() {
    private lateinit var store: Store
    private lateinit var audio: AudioManager
    private lateinit var stop: Stop
    private lateinit var view: View
    private var closing = false

    /** Asks the phone to pause what is playing, for as long as this is open. */
    private val quiet = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).build()

    @Suppress("DEPRECATION") // Drawing behind the bars is the default from Android 15 on.
    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        store = Store.of(this)
        audio = getSystemService(AudioManager::class.java)
        window.setDecorFitsSystemWindows(false)
        if (Build.VERSION.SDK_INT >= 33) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT, ::back)
        }
        read(intent)
        if (stop.level == 0 && store.breakLeft() == 0L || stop.level > 0 && saved != null) finish() else show(grow = saved == null)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        read(intent)
        show(grow = true)
    }

    private fun read(intent: Intent) {
        val counter = if (intent.hasExtra("x")) PointF(intent.getFloatExtra("x", 0f), intent.getFloatExtra("y", 0f)) else null
        stop = Stop(Feed.valueOf(intent.getStringExtra("feed")!!), intent.getIntExtra("level", 0), counter, intent.getLongExtra("since", 0))
    }

    private fun show(grow: Boolean) {
        closing = false
        val fit = Fit(this, windowManager.currentWindowMetrics)
        view = stop.view(this, fit, store, ::close, ::leave, ::openApp, ::bars)
        setContentView(view)
        val from = stop.counter
        val shown = view
        if (!grow || from == null) {
            (shown as? WarningView)?.show()
            settled()
            return
        }
        (shown as? BreakView)?.hold()
        shown.postDelayed({
            Watcher.running?.stopShown()
            if (shown is WarningView) shown.grow()
            if (shown is BreakView) shown.grow(from)
            shown.postDelayed(::settled, 700)
        }, (stop.since + Stop.WAIT - SystemClock.uptimeMillis()).coerceAtLeast(0))
    }

    /** Once the break covers everything, the app under it does not have to be drawn any more. */
    private fun settled() {
        Watcher.running?.stopShown()
        (view as? WarningView)?.let { bars(it.coversTop, false) }
        setTranslucent(stop.level > 0)
    }

    private fun bars(top: Boolean, bottom: Boolean) {
        val black = (if (top) APPEARANCE_LIGHT_STATUS_BARS else 0) or (if (bottom) APPEARANCE_LIGHT_NAVIGATION_BARS else 0)
        window.insetsController?.setSystemBarsAppearance(black, APPEARANCE_LIGHT_STATUS_BARS or APPEARANCE_LIGHT_NAVIGATION_BARS)
    }

    override fun onStart() {
        super.onStart()
        shown = this
        audio.requestAudioFocus(quiet)
    }

    override fun onStop() {
        super.onStop()
        shown = null
        audio.abandonAudioFocusRequest(quiet)
        // Left for another app. When only the screen went off, this has to be here when it goes on again.
        if (getSystemService(PowerManager::class.java).isInteractive) finish()
    }

    override fun onConfigurationChanged(new: Configuration) {
        super.onConfigurationChanged(new)
        show(grow = false)
    }

    /** Before Android 16. After that the callback above is used. */
    @Deprecated("Deprecated in Java")
    override fun onBackPressed() = back()

    private fun back() = if (stop.level > 0) close() else leave()

    private fun close() {
        if (closing) return
        closing = true
        bars(top = false, bottom = false)
        (view as WarningView).shrink {
            // The counter and the dot look the same now. Both stay for a moment, so that there is always one of them.
            Watcher.running?.showCounter()
            view.postDelayed({
                view.visibility = View.INVISIBLE
                finish()
                @Suppress("DEPRECATION") // The new way does not work for the last activity of a task.
                overridePendingTransition(0, 0)
            }, 100)
        }
    }

    private fun leave() = startActivity(
        Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
    )

    private fun openApp() {
        packageManager.getLaunchIntentForPackage(stop.feed.hostPackage)?.let(::startActivity)
        finish()
    }

    companion object {
        /** The one on the screen now, if there is one. */
        var shown: StopActivity? = null
            private set

        fun open(context: Context, stop: Stop) = context.startActivity(
            Intent(context, StopActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_ANIMATION or Intent.FLAG_ACTIVITY_NO_USER_ACTION)
                .putExtra("feed", stop.feed.name)
                .putExtra("level", stop.level)
                .putExtra("since", stop.since)
                .apply { stop.counter?.let { putExtra("x", it.x).putExtra("y", it.y) } },
        )
    }
}
