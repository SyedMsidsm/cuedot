package app.cuedot

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS
import android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Holds the Flutter screens and hands them what [Store] knows. */
class MainActivity : FlutterActivity() {
    private lateinit var store: Store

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
                "openAccessibility" -> { waiting = true; openAccessibility(); result.success(null) }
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
        store.saveTime()
        val settings = store.settings
        val today = store.today
        val state = mapOf(
            "on" to (Watcher.running != null),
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

    /** Android hides the accessibility switch of apps that came as a file, until "Allow restricted settings" is tapped. */
    private fun installedFromFile() = Build.VERSION.SDK_INT >= 33 &&
        packageManager.getInstallSourceInfo(packageName).packageSource.let {
            it == PackageInstaller.PACKAGE_SOURCE_DOWNLOADED_FILE || it == PackageInstaller.PACKAGE_SOURCE_LOCAL_FILE
        }

    private fun openAccessibility() {
        val name = ComponentName(this, Watcher::class.java).flattenToString()
        startActivity(Intent(ACTION_ACCESSIBILITY_SETTINGS).putExtra(":settings:fragment_args_key", name))
    }

    private fun openAppInfo() = startActivity(Intent(ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))

    override fun onResume() {
        super.onResume()
        waiting = false
    }

    companion object {
        /** The way to the Flutter screens, while they are there. */
        private var screens: MethodChannel? = null

        /** True while somebody is in the phone's settings to turn Cuedot on. */
        private var waiting = false

        /** The counting was switched on or off. */
        fun switched(context: Context) {
            screens?.invokeMethod("switched", null)
            if (!waiting || Watcher.running == null) return
            // Brings Cuedot back, so nobody has to find the way out of the settings. They were opened on top of it.
            context.startActivity(
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            )
        }
    }
}
