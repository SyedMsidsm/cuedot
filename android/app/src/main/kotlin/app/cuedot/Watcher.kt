package app.cuedot

import android.app.AppOpsManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.AudioPlaybackConfiguration
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Parcel
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings.canDrawOverlays
import android.view.Display
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.WindowManager.LayoutParams
import kotlin.math.min

/**
 * Keeps running in the background. While Instagram or YouTube is in front, it listens for new videos to start, counts
 * them, shows the counter, and starts the warnings and the breaks. It learns three things from Android, and reads no
 * screen: which app is in front, when a sound player starts and stops, and when a finger touches the screen.
 */
class Watcher : Service() {
    private val main = Handler(Looper.getMainLooper())
    private val tracker = Tracker()
    private lateinit var front: Front
    private lateinit var store: Store
    private lateinit var screen: Context
    private lateinit var windows: WindowManager
    private lateinit var counter: Counter
    private lateinit var audio: AudioManager
    private lateinit var usage: UsageStatsManager

    /** The media players that are playing now, by their number. */
    private var playing = emptySet<Int>()

    /** When Android was last asked which app is in front, by the clock. */
    private var asked = 0L

    /** A warning or break that is on its way to the screen. */
    private var coming: Stop? = null

    /** The same as [StopActivity], but as a view on top, for phones that do not let it open. */
    private var cover: View? = null

    /** A window of one see-through dot, which is told when a finger goes down anywhere else. */
    private var ear: View? = null

    /** The app whose videos are watched now, or null, and the one watched last. */
    private var watching: Feed? = null
    private var last: Feed? = null

    /** The counter stays at least until then, also when no video is found. */
    private var holdCounter = 0L

    /** Since when one of the two apps is open next to the break, or 0. */
    private var besideSince = 0L

    private val look = Runnable { look() }

    private val sounds = object : AudioManager.AudioPlaybackCallback() {
        override fun onPlaybackConfigChanged(configs: List<AudioPlaybackConfiguration>) {
            playing = media(configs)
            look()
        }
    }

    /** With the screen off there is nothing to do. */
    private val power = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = look()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int) = START_STICKY

    override fun onCreate() {
        super.onCreate()
        // Android wants this first, also when there is nothing to do.
        val kept = try {
            keepRunning()
            true
        } catch (_: IllegalStateException) {
            false
        }
        if (!kept || !allowed(this)) {
            stopSelf()
            return
        }
        store = Store.of(this)
        front = Front(packageName)
        audio = getSystemService(AudioManager::class.java)
        usage = getSystemService(UsageStatsManager::class.java)
        val display = getSystemService(DisplayManager::class.java).getDisplay(Display.DEFAULT_DISPLAY)
        screen = createDisplayContext(display).createWindowContext(LayoutParams.TYPE_APPLICATION_OVERLAY, null)
        windows = screen.getSystemService(WindowManager::class.java)
        counter = Counter(screen, store)
        running = this
        playing = media(audio.activePlaybackConfigurations)
        audio.registerAudioPlaybackCallback(sounds, main)
        registerReceiver(
            power,
            IntentFilter(Intent.ACTION_SCREEN_ON).apply {
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_USER_PRESENT)
            },
        )
        look()
    }

    /** A service that is not on the screen is only left running with a notification. */
    private fun keepRunning() {
        val notifications = getSystemService(NotificationManager::class.java)
        notifications.createNotificationChannel(NotificationChannel(CHANNEL, "Counting", NotificationManager.IMPORTANCE_LOW))
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val notification = Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_launcher_monochrome)
            .setContentTitle("Cuedot is counting")
            .setContentText("Reels and Shorts, in Instagram and YouTube")
            .setContentIntent(open)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(1, notification)
        }
    }

    private fun media(configs: List<AudioPlaybackConfiguration>) = configs
        .filter { it.audioAttributes.usage == AudioAttributes.USAGE_MEDIA }
        .map(::number)
        .toSet()

    /**
     * The number Android gave this player. There is no official way to ask for it. It is in the text form of the
     * player, and also the first thing in its packed form.
     */
    private fun number(player: AudioPlaybackConfiguration): Int {
        NUMBER.find(player.toString())?.let { return it.groupValues[1].toInt() }
        val parcel = Parcel.obtain()
        try {
            player.writeToParcel(parcel, 0)
            parcel.setDataPosition(0)
            return parcel.readInt()
        } finally {
            parcel.recycle()
        }
    }

    /** Asks Android which screens came up and went away since the last time. */
    private fun readFront() {
        val now = System.currentTimeMillis()
        // Reading a little twice does no harm. After a long pause, or a changed clock, read further back.
        val from = if (now - asked in 0..HOUR) asked - 2000 else now - if (asked == 0L) 24 * HOUR else HOUR
        asked = now
        val events = usage.queryEvents(from, now + 1000) ?: return
        val event = UsageEvents.Event()
        while (events.getNextEvent(event)) {
            val app = event.packageName ?: continue
            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> front.came(app, event.className.orEmpty())
                UsageEvents.Event.ACTIVITY_PAUSED -> front.went(app, event.className.orEmpty(), event.timeStamp)
                UsageEvents.Event.ACTIVITY_STOPPED -> front.stopped(app, event.className.orEmpty(), event.timeStamp)
                UsageEvents.Event.DEVICE_SHUTDOWN, UsageEvents.Event.DEVICE_STARTUP -> front.clear()
            }
        }
    }

    private fun look() {
        if (running !== this) return
        main.removeCallbacks(look)
        if (!allowed(this)) {
            stopSelf()
            MainActivity.switched()
            return
        }
        val now = SystemClock.uptimeMillis()
        if (!getSystemService(PowerManager::class.java).isInteractive) {
            tracker.look(null, playing, now)
            store.saveTime()
            listen(false)
            counter.hide()
            return
        }
        readFront()

        val host = front.any
        val onBreak = store.breakLeft() > 0
        if (host != null && onBreak) keepClosed(host, now) else besideSince = 0
        if (host == null) uncover()

        val stopped = onBreak || coming != null || cover != null || StopActivity.shown != null
        val shown = front.alone.takeUnless { stopped || lyingDown() }
        // The time since the last look belongs to the app that was in front then.
        val before = watching
        val watched = tracker.look(shown, playing, now)
        if (before != null) store.addTime(before, watched)
        watching = shown
        if (shown != null) last = shown
        listen(shown != null)

        val needed = store.settings.seconds * 1000L
        var next = if (host != null || counter.visible) OFTEN else IDLE
        if (shown != null) {
            if (tracker.watching || now <= holdCounter) showCounter(shown) else counter.hide()
            val since = tracker.watchingSince
            if (since != null && now - since >= needed) {
                count(shown, now)
            } else if (since != null) {
                next = min(next, since + needed - now)
            }
            counter.seconds(tracker.watchingSince, needed)
        } else {
            store.saveTime()
            if (coming == null && now > holdCounter) counter.hide()
        }
        main.postDelayed(look, next)
    }

    /** A phone on its side shows a long video. Reels and Shorts play upright. Tablets are used both ways. */
    private fun lyingDown(): Boolean {
        val bounds = windows.maximumWindowMetrics.bounds
        return bounds.width() > bounds.height() && screen.resources.configuration.smallestScreenWidthDp < 600
    }

    private fun showCounter(feed: Feed) = counter.show(store.today.count(feed), store.settings.limit(feed), feed)

    /** Starts or stops being told about touches. */
    private fun listen(on: Boolean) {
        if (on == (ear != null)) return
        if (!on) {
            windows.removeViewImmediate(ear)
            ear = null
            return
        }
        val view = View(screen)
        view.setOnTouchListener { _, event ->
            if (event.actionMasked == MotionEvent.ACTION_OUTSIDE) tracker.touch(SystemClock.uptimeMillis())
            false
        }
        val place = LayoutParams(
            1, 1, LayoutParams.TYPE_APPLICATION_OVERLAY,
            LayoutParams.FLAG_NOT_FOCUSABLE or LayoutParams.FLAG_NOT_TOUCH_MODAL or LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH,
            PixelFormat.TRANSLUCENT,
        ).apply {
            // Out of the way, in a corner.
            gravity = Gravity.TOP or Gravity.LEFT
            title = "Cuedot touch"
        }
        windows.addView(view, place)
        ear = view
    }

    private fun count(feed: Feed, now: Long) {
        tracker.counted()
        val step = store.count(feed)
        showCounter(feed)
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
                if (front.any != null) cover(stop)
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
            now - besideSince > 1500 -> goHome()
        }
    }

    private fun goHome() =
        startActivity(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))

    /** [StopActivity] has taken the counter's place. On a slow phone, [cover] may have been there first. */
    fun stopShown() {
        coming = null
        uncover()
        counter.hide()
    }

    /** The warning went back into the counter. */
    fun showCounter() {
        holdCounter = SystemClock.uptimeMillis() + 800
        last?.let(::showCounter)
        main.removeCallbacks(look)
        main.postDelayed(look, OFTEN)
    }

    private fun cover(stop: Stop) {
        val fit = Fit(screen, windows.maximumWindowMetrics)
        fun leave() {
            uncover()
            goHome()
        }
        val view = stop.view(screen, fit, store, close = {
            (cover as? WarningView)?.shrink {
                uncover()
                showCounter()
            }
        }, leave = ::leave, openApp = ::uncover, covers = { _, _ -> })
        cover = view
        if (stop.counter != null) (view as? BreakView)?.hold()
        windows.addView(
            view,
            LayoutParams(
                fit.width, fit.height, LayoutParams.TYPE_APPLICATION_OVERLAY,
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
    }

    private fun uncover() {
        cover?.let(windows::removeViewImmediate)
        cover = null
    }

    override fun onConfigurationChanged(new: Configuration) {
        super.onConfigurationChanged(new)
        if (running !== this) return
        counter.dock(animate = false)
        look()
    }

    override fun onDestroy() {
        super.onDestroy()
        if (running !== this) return
        running = null
        main.removeCallbacksAndMessages(null)
        audio.unregisterAudioPlaybackCallback(sounds)
        unregisterReceiver(power)
        listen(false)
        uncover()
        counter.hide()
        store.saveTime()
    }

    companion object {
        /** The one that runs now, or null. */
        var running: Watcher? = null
            private set

        private const val CHANNEL = "counting"
        private const val HOUR = 3_600_000L

        /** Milliseconds from one look to the next: with Instagram or YouTube on the screen, and without. */
        private const val OFTEN = 250L
        private const val IDLE = 700L

        private val NUMBER = Regex("piid:(\\d+)")

        /** Whether the owner has turned on "Usage access", which tells which app is in front. */
        fun mayReadUsage(context: Context): Boolean {
            val ops = context.getSystemService(AppOpsManager::class.java)
            return when (ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)) {
                AppOpsManager.MODE_ALLOWED -> true
                AppOpsManager.MODE_DEFAULT ->
                    context.checkSelfPermission(android.Manifest.permission.PACKAGE_USAGE_STATS) == PackageManager.PERMISSION_GRANTED
                else -> false
            }
        }

        fun allowed(context: Context) = canDrawOverlays(context) && mayReadUsage(context)

        /** Starts the counting, when both permissions are there. */
        fun start(context: Context) {
            if (!allowed(context)) return
            try {
                context.startForegroundService(Intent(context, Watcher::class.java))
            } catch (_: IllegalStateException) {
                // Android can refuse while Cuedot is in the background. Opening Cuedot tries again.
            }
        }
    }
}
