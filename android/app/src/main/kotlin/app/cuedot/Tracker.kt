package app.cuedot

import kotlin.math.abs

/**
 * Decides which video is playing and when it counts, from two signs: the sound players that are playing on the phone,
 * and the moments a finger touches the screen. Every new video starts a player of its own. A video that starts again
 * from the beginning can do that too. Then either nobody touched the screen, or it ran exactly as long as the time
 * before. It knows nothing about Android, so it is easy to test.
 */
class Tracker {
    private class Video(val feed: Feed) {
        var counted = false
        var played = 0L
    }

    /** [video] is null for a player that started outside of the two apps. [time] is how long it has been watched. */
    private class Player(val video: Video?) {
        var time = 0L
    }

    /** The players seen so far, oldest first. */
    private val players = LinkedHashMap<Int, Player>()

    /** The video that is on in each app, as far as it is known. */
    private val current = HashMap<Feed, Video>()

    private var front: Feed? = null
    private var playing = emptySet<Int>()
    private var lastLook = 0L
    private var touchedAt = NEVER
    private var swipedAt = NEVER
    private var heardAt = NEVER

    /** The player of the current video that just stopped, when that was, and how long the one before it had run. */
    private var ended: Player? = null
    private var endedAt = NEVER
    private var lastRun = NEVER

    /** A finger went down somewhere on the screen. */
    fun touch(now: Long) {
        touchedAt = now
    }

    /**
     * Takes in how things are [now]. [front] is the app whose videos are on the screen, or null. [playing] are the
     * sound players that are playing. Returns for how many milliseconds a video of the app that was in front at the
     * last look has been watched since then.
     */
    fun look(front: Feed?, playing: Set<Int>, now: Long): Long {
        val watched = watched(now)
        lastLook = now

        if (front != this.front) {
            this.front = front
            touchedAt = NEVER
            swipedAt = NEVER
            heardAt = NEVER
            ended = null
            lastRun = NEVER
        } else {
            val video = front?.let(current::get)
            if (video != null && isOn(video, this.playing) && !isOn(video, playing)) {
                ended = playerOf(video, this.playing)
                endedAt = now
                // It stopped right after a touch. So the next one to start is another one, even when it loads slowly.
                if (now - touchedAt <= SOON) swipedAt = now
            }
        }

        for (id in playing) {
            if (id in this.playing) continue
            val known = players[id]
            if (known == null) players[id] = Player(front?.let { started(it, now) }) else goOn(known, front)
        }
        this.playing = playing.toSet()
        forget()

        if (front != null && current[front]?.let { isOn(it, playing) } == true) heardAt = now
        return watched
    }

    private fun watched(now: Long): Long {
        val video = front?.let(current::get) ?: return 0
        val player = playerOf(video, playing) ?: return 0
        val gap = (now - lastLook).coerceIn(0, LONGEST_GAP)
        video.played += gap
        // A video this long is not a Reel or a Short. Its minutes stop counting.
        val left = (LONGEST_VIDEO - player.time).coerceIn(0, gap)
        player.time += gap
        return left
    }

    /** A player that is new. It shows the next video, or the same one once more. */
    private fun started(feed: Feed, now: Long): Video {
        val same = current[feed]
        val untouched = now - touchedAt > SOON && now - swipedAt > LOADING
        val again = same != null && (ranAsBefore(now) || untouched)
        touchedAt = NEVER
        swipedAt = NEVER
        return if (again) same!! else Video(feed).also { current[feed] = it }
    }

    /**
     * Whether this looks like a video that starts again while somebody scrolls in the comments: a short silence, after
     * running exactly as long as the time before. After a swipe the silence is shorter, or much longer.
     */
    private fun ranAsBefore(now: Long): Boolean {
        val run = ended?.time ?: return false
        val before = lastRun
        lastRun = run
        ended = null
        return now - endedAt in LOOP_SILENCE && abs(run - before) <= EVEN
    }

    /** A player that is known goes on: after a pause, or because somebody went back to its video. */
    private fun goOn(player: Player, front: Feed?) {
        val video = player.video ?: return
        if (video.feed != front) return
        current[front] = video
        touchedAt = NEVER
        swipedAt = NEVER
        ended = null
    }

    private fun playerOf(video: Video, playing: Set<Int>) = playing.firstNotNullOfOrNull { id -> players[id]?.takeIf { it.video === video } }

    private fun isOn(video: Video, playing: Set<Int>) = playerOf(video, playing) != null

    private fun forget() {
        val old = players.keys.iterator()
        while (players.size > REMEMBERED && old.hasNext()) if (old.next() !in playing) old.remove()
    }

    /** Since when the video that plays now counts as on the screen, or null when there is nothing left to count. */
    val watchingSince: Long?
        get() {
            val video = front?.let(current::get) ?: return null
            return if (video.counted || !isOn(video, playing)) null else lastLook - video.played
        }

    /** Marks the current video as counted. It will not count again. */
    fun counted() {
        front?.let(current::get)?.counted = true
    }

    /** Whether a video plays in the app in front, or did a moment ago. */
    val watching: Boolean get() = front != null && lastLook - heardAt <= LINGER

    private companion object {
        const val NEVER = Long.MIN_VALUE / 2

        /** A swipe or a tap on another video changes the sound within this long. */
        const val SOON = 1000L

        /** YouTube is silent for about half a second before a Short starts again. */
        val LOOP_SILENCE = 400L..800L

        /** How much two runs of one video can differ. */
        const val EVEN = 250L

        /** A new video that has to load first can take this long to start. */
        const val LOADING = 8000L

        /** The phone can fall asleep between two looks. That time was not watched. */
        const val LONGEST_GAP = 1000L

        /** Shorts and Reels are 3 minutes at most. */
        const val LONGEST_VIDEO = 180_000L

        /** The counter stays this long after the sound stops. */
        const val LINGER = 10_000L

        const val REMEMBERED = 64
    }
}
