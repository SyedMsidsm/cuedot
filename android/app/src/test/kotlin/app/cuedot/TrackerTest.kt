package app.cuedot

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class TrackerTest {
    private val tracker = Tracker()
    private var now = 10_000L
    private var count = 0
    private var watched = 0L

    /** Looks every 200 ms for [ms], the way the service does, and counts what was on for 3 seconds. */
    private fun see(page: Any?, ms: Long, above: Any? = null, below: Any? = null, player: Any = "player", place: Int = 0) {
        repeat((ms / 200).toInt()) {
            now += 200
            watched += tracker.look(page?.let { Seen(Feed.REELS, player, it, above, below, place) }, now)
            val since = tracker.watchingSince
            if (since != null && now - since >= 3000) {
                tracker.counted()
                count++
            }
        }
    }

    @Test fun `a video counts after 3 seconds, and only once`() {
        see("a", 3000)
        assertEquals(0, count)
        see("a", 400)
        assertEquals(1, count)
        see("a", 60_000)
        assertEquals(1, count)
    }

    @Test fun `quick skips do not count`() {
        for (page in listOf("a", "b", "c", "a", "b")) see(page, 2000)
        assertEquals(0, count)
    }

    @Test fun `every new video counts, also when the app uses its views again`() {
        for (page in listOf("a", "b", "c", "a", "b", "c", "a", "b")) see(page, 4000)
        assertEquals(8, count)
    }

    @Test fun `two views that take turns still count every video`() {
        see("a", 4000)
        see("b", 4000)
        see("a", 4000)
        assertEquals(3, count)
    }

    @Test fun `peeking at the next video and going back does not count twice`() {
        see("a", 4000)
        see("b", 600)
        see("a", 200, below = "b")
        see("a", 8000)
        assertEquals(1, count)
    }

    /** Swipes to [page]. For a moment the video before it, [from], is still partly there. */
    private fun forward(page: Any, from: Any) { see(page, 200, above = from); see(page, 4000) }
    private fun back(page: Any, from: Any) { see(page, 200, below = from); see(page, 4000) }

    @Test fun `swiping back and forward again does not count twice`() {
        see("a", 4000)
        forward("b", from = "a")
        back("a", from = "b")
        forward("b", from = "a")
        assertEquals(2, count)
        forward("c", from = "b")
        assertEquals(3, count)
    }

    @Test fun `going back a few videos does not count them again`() {
        see("a", 4000)
        see("b", 4000)
        forward("c", from = "b")
        back("b", from = "c")
        back("a", from = "b")
        forward("b", from = "a")
        forward("c", from = "b")
        assertEquals(3, count)
        forward("a", from = "c")
        assertEquals(4, count)
    }

    @Test fun `videos before the first one count, once`() {
        see("b", 4000)
        back("a", from = "b")
        assertEquals(2, count)
        forward("b", from = "a")
        assertEquals(2, count)
    }

    @Test fun `after going back, a quick swipe to an unknown video counts`() {
        see("a", 4000)
        forward("b", from = "a")
        back("a", from = "b")
        see("c", 4000)
        assertEquals(3, count)
    }

    @Test fun `going back to a skipped video gives it a fresh start`() {
        see("a", 1000)
        see("b", 600)
        see("a", 200, below = "b")
        see("a", 2600)
        assertEquals(0, count)
        see("a", 600)
        assertEquals(1, count)
    }

    @Test fun `leaving starts the seconds again, a blink does not`() {
        see("a", 2000)
        see(null, 400)
        see("a", 1400)
        assertEquals(1, count)

        see("b", 2000)
        see(null, 2000)
        see("b", 2000)
        assertEquals(1, count)
        see("b", 1400)
        assertEquals(2, count)
    }

    @Test fun `coming back to a counted video does not count it again`() {
        see("a", 4000)
        see(null, 20_000)
        see("a", 10_000)
        assertEquals(1, count)
    }

    @Test fun `a moment with nothing in the middle is not a new video`() {
        see("a", 4000)
        now += 200
        tracker.look(Seen(Feed.REELS, "player", null), now)
        see("a", 8000)
        assertEquals(1, count)
    }

    @Test fun `a player that is still empty has nothing to count`() {
        repeat(40) { now += 200; tracker.look(Seen(Feed.REELS, "player", null), now) }
        assertNull(tracker.watchingSince)
        see("a", 4000)
        assertEquals(1, count)
    }

    @Test fun `a video in another player is a new one`() {
        see("a", 4000)
        see("a", 4000, player = "other")
        assertEquals(2, count)
    }

    @Test fun `coming back to a new player at the same place is not a new video`() {
        see("a", 4000, place = 6)
        see("b", 4000, place = 7)
        see(null, 5000)
        tracker.look(Seen(Feed.REELS, "new", null), now)
        see("c", 8000, player = "new", place = 7)
        assertEquals(2, count)
        see("d", 4000, player = "new", place = 8)
        assertEquals(3, count)
    }

    @Test fun `after coming back, the 3 seconds start again`() {
        see("a", 2000, place = 7)
        see(null, 5000)
        see("b", 2600, player = "new", place = 7)
        assertEquals(0, count)
        see("b", 800, player = "new", place = 7)
        assertEquals(1, count)
    }

    @Test fun `videos opened one by one from a creator's page all count`() {
        for (player in listOf("first", "second", "third")) {
            see("a", 4000, player = player)
            see(null, 2000)
        }
        assertEquals(3, count)
    }

    @Test fun `the same place in the other app is another video`() {
        see("a", 4000, place = 7)
        repeat(20) { now += 200; tracker.look(Seen(Feed.SHORTS, "shorts", "b", place = 7), now) }
        assertEquals(now - 19 * 200, tracker.watchingSince)
    }

    @Test fun `only time on the screen is watched time`() {
        see("a", 2200)
        see(null, 30_000)
        see("a", 1200)
        assertEquals(3000, watched)

        now += 60_000
        watched = tracker.look(Seen(Feed.REELS, "player", "a"), now)
        assertEquals(1000, watched)
    }

    @Test fun `nothing on the screen means nothing to count`() {
        assertNull(tracker.watchingSince)
        see("a", 1000)
        see(null, 200)
        assertNull(tracker.watchingSince)
        assertNull(tracker.feed)
    }
}
