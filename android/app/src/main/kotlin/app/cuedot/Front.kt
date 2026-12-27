package app.cuedot

/**
 * Follows which app is in front, from Android's list of the screens that came up and went away. It knows nothing about
 * Android, so it is easy to test.
 */
class Front(private val own: String) {
    /** The screens that are up now, the newest last, each with the app it belongs to. */
    private val up = LinkedHashMap<String, String>()

    fun came(app: String, screen: String) {
        val key = "$app/$screen"
        up.remove(key)
        up[key] = app
    }

    fun went(app: String, screen: String) {
        up.remove("$app/$screen")
    }

    fun clear() = up.clear()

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
}
