package app.cuedot

import android.app.AppOpsManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS
import android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION
import android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS
import android.provider.Settings.canDrawOverlays
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Holds the Flutter screens and hands them what [Store] knows. */
class MainActivity : FlutterActivity() {
    private lateinit var store: Store
    private val main = Handler(Looper.getMainLooper())

    /** The permission somebody is in the phone's settings for. */
    private var asked: ((Context) -> Boolean)? = null

    /** Android tells here when one of the two permissions is turned on or off. */
    private val changed = AppOpsManager.OnOpChangedListener { _, _ -> main.postDelayed(::permissionsChanged, 300) }

    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        val ops = getSystemService(AppOpsManager::class.java)
        ops.startWatchingMode(AppOpsManager.OPSTR_SYSTEM_ALERT_WINDOW, packageName, changed)
        ops.startWatchingMode(AppOpsManager.OPSTR_GET_USAGE_STATS, packageName, changed)
    }

    override fun onDestroy() {
        getSystemService(AppOpsManager::class.java).stopWatchingMode(changed)
        super.onDestroy()
    }

    private fun permissionsChanged() {
        Watcher.start(this)
        screens?.invokeMethod("switched", null)
        if (asked?.invoke(this) != true) return
        asked = null
        // Brings Cuedot back, so nobody has to find the way out of the settings. They were opened on top of it.
        startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP))
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        store = Store.of(this)
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "cuedot")
        screens = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> load(result)
                "set" -> result.success(store.set(call.argument("name")!!, call.argument("value")!!))
                "ready" -> { store.ready = true; result.success(null) }
                "shown" -> { store.shown(); result.success(null) }
                "openOverlay" -> { openOverlay(); result.success(null) }
                "openUsage" -> { openUsage(); result.success(null) }
                "openAppInfo" -> { openAppInfo(); result.success(null) }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        super.cleanUpFlutterEngine(engine)
        screens = null
    }

    private fun load(result: MethodChannel.Result) {
        // Also brings the counting back, should the phone have stopped it.
        Watcher.start(this)
        store.saveTime()
        val settings = store.settings
        val today = store.today
        val state = mapOf(
            "overlay" to canDrawOverlays(this),
            "usage" to Watcher.mayReadUsage(this),
            "ready" to store.ready,
            "settings" to mapOf(
                "reels" to settings.reels, "shorts" to settings.shorts, "seconds" to settings.seconds,
                "gap" to settings.gap, "breakMinutes" to settings.breakMinutes,
            ),
            "warnings" to today.warnings,
            "since" to today.since,
            "breakLeft" to store.breakLeft(),
            "breakLength" to store.breakLength,
            "shown" to listOf(store.lastShown(Feed.REELS), store.lastShown(Feed.SHORTS)),
            "maker" to Build.MANUFACTURER.lowercase(),
            "fromFile" to installedFromFile(),
        )
        store.allDays { days ->
            val rows = days.map { listOf(it.date, it.reels, it.shorts, it.reelsMs, it.shortsMs, it.breaks) }
            runOnUiThread { result.success(state + ("days" to rows)) }
        }
    }

    /** Android locks both switches for apps that came as a file, until "Allow restricted settings" is tapped. */
    private fun installedFromFile() = Build.VERSION.SDK_INT >= 33 &&
        packageManager.getInstallSourceInfo(packageName).packageSource.let {
            it == PackageInstaller.PACKAGE_SOURCE_DOWNLOADED_FILE || it == PackageInstaller.PACKAGE_SOURCE_LOCAL_FILE
        }

    private fun openOverlay() {
        asked = ::canDrawOverlays
        open(ACTION_MANAGE_OVERLAY_PERMISSION)
    }

    private fun openUsage() {
        asked = Watcher.Companion::mayReadUsage
        open(ACTION_USAGE_ACCESS_SETTINGS)
    }

    /** Some phones go straight to Cuedot's own switch. Others show the list of apps. */
    private fun open(settings: String) = try {
        startActivity(Intent(settings, Uri.fromParts("package", packageName, null)))
    } catch (_: ActivityNotFoundException) {
        startActivity(Intent(settings))
    }

    private fun openAppInfo() = startActivity(Intent(ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))

    override fun onResume() {
        super.onResume()
        asked = null
    }

    companion object {
        /** The way to the Flutter screens, while they are there. */
        private var screens: MethodChannel? = null

        /** The counting stopped, because a permission was taken away. */
        fun switched() {
            screens?.invokeMethod("switched", null)
        }
    }
}
