package app.cuedot

/** The two kinds of video that count, and the app each one plays in. */
enum class Feed(val label: String, val host: String, val hostPackage: String) {
    REELS("Reels", "Instagram", "com.instagram.android"),
    SHORTS("Shorts", "YouTube", "com.google.android.youtube"),
}

/** What the owner has set. The defaults are the numbers the setup starts with. */
data class Settings(
    val reels: Int = 50,
    val shorts: Int = 30,
    val seconds: Int = 3,
    val gap: Int = 5,
    val breakMinutes: Int = 30,
) {
    fun limit(feed: Feed) = if (feed == Feed.REELS) reels else shorts
}

/** Everything about one day. A new day starts with zeros, so counts and warnings start again at midnight. */
data class Day(
    val date: String,
    val reels: Int = 0,
    val shorts: Int = 0,
    val reelsMs: Long = 0,
    val shortsMs: Long = 0,
    val breaks: Int = 0,
    /** Warnings since the last break. */
    val warnings: Int = 0,
    /** Videos over a limit since the last warning or break. */
    val since: Int = 0,
) {
    fun count(feed: Feed) = if (feed == Feed.REELS) reels else shorts
}

/** What one more video leads to. */
enum class Step { NOTHING, WARNING, BREAK }

object Rules {
    const val WARNINGS = 3

    fun count(day: Day, settings: Settings, feed: Feed): Pair<Day, Step> {
        val now = if (feed == Feed.REELS) day.copy(reels = day.reels + 1) else day.copy(shorts = day.shorts + 1)
        if (now.count(feed) <= settings.limit(feed)) return now to Step.NOTHING

        // The first video over a limit warns at once. After that, every few videos.
        val firstTimeOver = now.warnings == 0 && now.breaks == 0
        val since = now.since + 1
        return when {
            !firstTimeOver && since < settings.gap -> now.copy(since = since) to Step.NOTHING
            now.warnings < WARNINGS -> now.copy(warnings = now.warnings + 1, since = 0) to Step.WARNING
            else -> now.copy(warnings = 0, since = 0, breaks = now.breaks + 1) to Step.BREAK
        }
    }

    /** How many more videos until the break. */
    fun untilBreak(day: Day, settings: Settings) =
        (WARNINGS - day.warnings) * settings.gap + (settings.gap - day.since)
}
