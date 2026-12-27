package app.cuedot

/**
 * Follows which app is in front, from Android's list of the screens that came up and went away. It knows nothing about
 * Android, so it is easy to test.
 */
class Front(private val own: String) {
    /** The screens that are up now, the newest last, each with the app it belongs to. */
    private val up = LinkedHashMap<String, String>()

    /** When each screen last went away the usual way. */
    private val left = HashMap<String, Long>()

    fun came(app: String, screen: String) {
        val key = "$app/$screen"
        up.remove(key)
        up[key] = app
    }

    /** The screen was left, at [time]. */
    fun went(app: String, screen: String, time: Long) {
        val key = "$app/$screen"
        up.remove(key)
        left[key] = time
    }

    /**
     * The screen is gone. Mostly it was left just before, and that says it all. An app that crashed or was closed by
     * force is only ever "gone". Just after it was left, this can also be the older one of two screens of one name, and
     * then the newer one stays.
     */
    fun stopped(app: String, screen: String, time: Long) {
        val key = "$app/$screen"
        val before = left[key]
        if (before == null || time - before > SHORTLY) up.remove(key)
    }

    fun clear() {
        up.clear()
        left.clear()
    }

    /** Instagram or YouTube, when one of them is on the screen, also next to another app. */
    val any: Feed?
        get() = up.values.reversed().firstNotNullOfOrNull(::feed)

    /**
     * The same, but only when no other app shares the screen. Only then Cuedot may draw on it, and only then it is
     * clear that a touch or a sound belongs to it.
     */
    val alone: Feed?
        get() = if (up.values.all { it == own || feed(it) != null }) any else null

    private fun feed(app: String) = Feed.entries.find { it.hostPackage == app }

    private companion object {
        /** Android says "gone" at most this long after a screen was left. */
        const val SHORTLY = 10_000L
    }
}
