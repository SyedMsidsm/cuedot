package app.cuedot

/**
 * What one look at the screen found. [player] is the list the videos sit in and [page] is the video in the middle.
 * [above] and [below] are its neighbours, while they are partly visible. They stand for views: the same view is always
 * equal, but the apps use their views again for other videos. [place] is the number of the video in the list, from 0.
 */
data class Seen(
    val feed: Feed,
    val player: Any,
    val page: Any?,
    val above: Any? = null,
    val below: Any? = null,
    val place: Int = 0,
)

/** Decides which video is on the screen and when it counts. It knows nothing about Android, so it is easy to test. */
class Tracker {
    /** The videos this player has shown, in the order of its list. True for the ones that counted. */
    private val videos = mutableListOf<Boolean>()

    /** The one of them that is on the screen, the views it is in, and its place in the list. */
    private var at = 0
    private var page: Any? = null
    private var player: Any? = null
    private var place = 0

    private var since = 0L
    private var lastLook = 0L
    private var leftAt = 0L

    /** The kind of video on the screen now, or null. */
    var feed: Feed? = null
        private set

    /** The kind of video that was on the screen last. */
    var last: Feed? = null
        private set

    /** Takes in one look. Returns for how many milliseconds a video was on the screen since the last one. */
    fun look(seen: Seen?, now: Long): Long {
        val gap = now - lastLook
        lastLook = now
        // A new player that is still empty does not show a video yet.
        if (seen == null || seen.page == null && seen.player != player) {
            if (feed != null) leftAt = now
            feed = null
            return 0
        }

        val was = feed
        feed = seen.feed
        // Between two videos there can be a moment with nothing in the middle. That is not a new video.
        if (seen.page != null) {
            if (seen.player != player || seen.page != page) {
                turnTo(seen)
                since = now
            }
            place = seen.place
        }
        if (was == null && now - leftAt > BLINK) since = now
        last = seen.feed
        return if (was == seen.feed) gap.coerceAtMost(LONGEST_GAP) else 0
    }

    /** Another video came up. Somebody who swipes back, and then forward again, gets the ones they know. */
    private fun turnTo(seen: Seen) {
        // Coming back from the page of a creator, the app can build a new player that opens at the same place. That is
        // still the same video. Only place 0 says nothing, because every new list starts there.
        val cameBack = seen.feed == last && seen.place > 0 && seen.place == place
        when {
            seen.player != player -> if (!cameBack) {
                videos.clear()
                videos += false
                at = 0
            }
            seen.below == page -> if (at > 0) at-- else videos.add(0, false)
            seen.above == page && at < videos.lastIndex -> at++
            else -> {
                // The next one. After a very quick swipe nobody knows which way it went, but mostly it is forward.
                at++
                while (videos.size > at) videos.removeAt(at)
                videos += false
            }
        }
        player = seen.player
        page = seen.page
    }

    /** Since when the current video has been on the screen, or null when there is nothing left to count. */
    val watchingSince: Long?
        get() = if (feed != null && videos.getOrNull(at) == false) since else null

    /** Marks the current video as counted. It will not count again. */
    fun counted() {
        if (at < videos.size) videos[at] = true
    }

    private companion object {
        /** A video that is gone for less than this never really left. */
        const val BLINK = 700L

        /** The phone can fall asleep between two looks. That time was not watched. */
        const val LONGEST_GAP = 1000L
    }
}
