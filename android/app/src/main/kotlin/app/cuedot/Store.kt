package app.cuedot

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import android.os.SystemClock
import android.provider.Settings.Global
import java.time.LocalDate
import java.util.concurrent.Executors

/**
 * Keeps the settings, one row per day and the running break, in this app's own storage on the phone.
 * Use it from the main thread.
 */
class Store private constructor(private val context: Context) {
    private val prefs = context.getSharedPreferences("cuedot", Context.MODE_PRIVATE)
    private val table = DayTable(context)
    private val disk = Executors.newSingleThreadExecutor()
    private var cached: Day? = null
    private var unsavedMs = 0L

    val settings: Settings
        get() {
            val start = Settings()
            return Settings(
                reels = prefs.getInt("reels", start.reels),
                shorts = prefs.getInt("shorts", start.shorts),
                seconds = prefs.getInt("seconds", start.seconds),
                gap = prefs.getInt("gap", start.gap),
                breakMinutes = prefs.getInt("breakMinutes", start.breakMinutes),
            )
        }

    /** Changes one setting. Does nothing while a break is running, so a break cannot be shortened. */
    fun set(name: String, value: Int): Boolean {
        val allowed = RANGES[name] ?: return false
        if (breakLeft() > 0) return false
        prefs.edit().putInt(name, value.coerceIn(allowed)).apply()
        return true
    }

    /** Today so far. Ask for it every time, because midnight starts a new one. */
    val today: Day
        get() {
            val date = LocalDate.now().toString()
            return cached?.takeIf { it.date == date } ?: (table.read(date) ?: Day(date)).also { cached = it }
        }

    fun count(feed: Feed): Step {
        val (day, step) = Rules.count(today, settings, feed)
        cached = day
        save()
        if (step == Step.BREAK) startBreak()
        return step
    }

    /** Adds time watched. It goes to the disk every few seconds, not every time. */
    fun addTime(feed: Feed, ms: Long) {
        if (ms <= 0) return
        val day = today
        cached = if (feed == Feed.REELS) day.copy(reelsMs = day.reelsMs + ms) else day.copy(shortsMs = day.shortsMs + ms)
        unsavedMs += ms
        if (unsavedMs >= 10_000) save()
    }

    fun saveTime() {
        if (unsavedMs > 0) save()
    }

    private fun save() {
        val day = cached ?: return
        unsavedMs = 0
        disk.execute { table.write(day) }
    }

    /** Hands over all days, oldest first. [done] runs on another thread. */
    fun allDays(done: (List<Day>) -> Unit) {
        disk.execute { done(table.readAll()) }
    }

    private fun startBreak() {
        val length = settings.breakMinutes * 60_000L
        prefs.edit()
            .putLong("breakLength", length)
            .putLong("breakEnd", System.currentTimeMillis() + length)
            .putLong("breakEndUptime", SystemClock.elapsedRealtime() + length)
            .putInt("breakBoot", boots())
            .apply()
    }

    val breakLength: Long get() = prefs.getLong("breakLength", 0)

    /** Milliseconds left of the break, or 0. Changing the phone's clock does not shorten it, a restart does not end it. */
    fun breakLeft(): Long {
        val left = if (prefs.getInt("breakBoot", -1) == boots()) {
            prefs.getLong("breakEndUptime", 0) - SystemClock.elapsedRealtime()
        } else {
            prefs.getLong("breakEnd", 0) - System.currentTimeMillis()
        }
        return left.coerceIn(0, breakLength)
    }

    private fun boots() = Global.getInt(context.contentResolver, Global.BOOT_COUNT, 0)

    /** The setup is done once the limits and the break length are chosen. */
    var ready: Boolean
        get() = prefs.getBoolean("ready", false)
        set(value) = prefs.edit().putBoolean("ready", value).apply()

    /** The counts the Today screen showed last, so its dots can grow from there. */
    fun lastShown(feed: Feed) = if (prefs.getString("shownDate", null) == today.date) prefs.getInt("shown$feed", 0) else 0

    fun shown() {
        val day = today
        prefs.edit().putString("shownDate", day.date).putInt("shownREELS", day.reels).putInt("shownSHORTS", day.shorts).apply()
    }

    /** Where the counter was left: which side, and how far down as a share of the screen. */
    var counterOnRight: Boolean
        get() = prefs.getBoolean("counterOnRight", true)
        set(value) = prefs.edit().putBoolean("counterOnRight", value).apply()
    var counterDown: Float
        get() = prefs.getFloat("counterDown", 208f / 844)
        set(value) = prefs.edit().putFloat("counterDown", value).apply()

    companion object {
        private val RANGES = mapOf(
            "reels" to 1..200, "shorts" to 1..200, "seconds" to 1..15, "gap" to 1..20, "breakMinutes" to 1..1440,
        )
        private var only: Store? = null

        fun of(context: Context) = only ?: Store(context.applicationContext).also { only = it }
    }
}

private class DayTable(context: Context) : SQLiteOpenHelper(context, "cuedot.db", null, 1) {
    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """CREATE TABLE days (date TEXT PRIMARY KEY, reels INTEGER NOT NULL, shorts INTEGER NOT NULL,
                reelsMs INTEGER NOT NULL, shortsMs INTEGER NOT NULL, breaks INTEGER NOT NULL,
                warnings INTEGER NOT NULL, since INTEGER NOT NULL)""",
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, from: Int, to: Int) = Unit

    fun read(date: String): Day? =
        readableDatabase.query("days", null, "date = ?", arrayOf(date), null, null, null).use { if (it.moveToFirst()) day(it) else null }

    fun readAll(): List<Day> =
        readableDatabase.query("days", null, null, null, null, null, "date").use { c -> List(c.count) { c.moveToNext(); day(c) } }

    fun write(day: Day) {
        val row = ContentValues().apply {
            put("date", day.date)
            put("reels", day.reels)
            put("shorts", day.shorts)
            put("reelsMs", day.reelsMs)
            put("shortsMs", day.shortsMs)
            put("breaks", day.breaks)
            put("warnings", day.warnings)
            put("since", day.since)
        }
        writableDatabase.replace("days", null, row)
    }

    private fun day(c: Cursor) = Day(c.getString(0), c.getInt(1), c.getInt(2), c.getLong(3), c.getLong(4), c.getInt(5), c.getInt(6), c.getInt(7))
}
