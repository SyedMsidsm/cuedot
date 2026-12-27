package app.cuedot

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TrackerTest {
    private val tracker = Tracker()
    private var now = 100_000L
    private var count = 0
    private var watched = 0L
    private var front: Feed? = Feed.SHORTS
    private var playing = emptySet<Int>()

    private fun look() {
        watched += tracker.look(front, playing, now)
        val since = tracker.watchingSince
        if (since != null && now - since >= 3000) {
            tracker.counted()
            count++
        }
    }

    /** Lets time go by, with a look every 200 ms, the way the service does. */
    private fun pass(ms: Long) {
        repeat((ms / 200).toInt()) {
            now += 200
            look()
        }
    }

    private fun sound(vararg ids: Int) {
        playing = ids.toSet()
        look()
    }

    private fun touch() = tracker.touch(now)

    private fun open(app: Feed?) {
        front = app
        look()
    }

    /** YouTube stops the old player first and starts the new one a moment later. */
    private fun swipe(to: Int, stay: Long = 4000, silence: Long = 150) {
        touch()
        pass(400)
        sound()
        now += silence
        sound(to)
        pass(stay)
    }

    /** YouTube starts a Short again with a new player, after half a second of silence. */
    private fun loop(to: Int, stay: Long) {
        sound()
        now += 500
        sound(to)
        pass(stay)
    }

    /** Instagram starts the new player while the old one still plays. */
    private fun swipeReel(from: Int, to: Int, stay: Long = 4000) {
        touch()
        pass(400)
        sound(from, to)
        pass(200)
        sound(to)
        pass(stay)
    }

    private fun tapFirst(id: Int, stay: Long = 4000) {
        look()
        touch()
        pass(400)
        sound(id)
        pass(stay)
    }

    @Test fun `a video counts after 3 seconds of playing, and only once`() {
        tapFirst(1, stay = 2800)
        assertEquals(0, count)
        pass(400)
        assertEquals(1, count)
        pass(60_000)
        assertEquals(1, count)
    }

    @Test fun `every swipe to a new short counts`() {
        tapFirst(1)
        for (id in 2..6) swipe(id)
        assertEquals(6, count)
    }

    @Test fun `every swipe to a new reel counts`() {
        front = Feed.REELS
        tapFirst(1)
        for (id in 2..6) swipeReel(id - 1, id)
        assertEquals(6, count)
    }

    @Test fun `quick skips do not count`() {
        tapFirst(1, stay = 1000)
        for (id in 2..6) swipe(id, stay = 1000)
        assertEquals(0, count)
    }

    @Test fun `a short that starts again from the beginning is the same one`() {
        tapFirst(1)
        for (id in 2..10) loop(id, stay = 15_000)
        assertEquals(1, count)
    }

    @Test fun `scrolling in the comments does not count the loops, once one was seen`() {
        tapFirst(1, stay = 15_000)
        loop(2, stay = 6000)
        for (id in 3..8) {
            repeat(8) {
                touch()
                pass(1000)
            }
            touch()
            pass(600)
            touch()
            pass(400)
            loop(id, stay = 6000)
        }
        assertEquals(1, count)
    }

    @Test fun `comments opened before the first loop add one count at most`() {
        tapFirst(1, stay = 6000)
        for (id in 2..8) {
            repeat(8) {
                touch()
                pass(1000)
            }
            touch()
            pass(600)
            loop(id, stay = 6000)
        }
        assertEquals(2, count)
    }

    @Test fun `shorts watched for exactly as long each still count`() {
        tapFirst(1)
        for (id in 2..6) swipe(id)
        for (id in 7..9) swipe(id, silence = 1800)
        assertEquals(9, count)
    }

    @Test fun `a very short video that loops counts once, after 3 seconds in all`() {
        tapFirst(1, stay = 1000)
        for (id in 2..6) {
            sound(id)
            pass(1000)
        }
        assertEquals(1, count)
    }

    @Test fun `pause and play is the same video`() {
        tapFirst(1)
        repeat(3) {
            touch()
            pass(200)
            sound()
            pass(5000)
            touch()
            pass(200)
            sound(1)
            pass(5000)
        }
        assertEquals(1, count)
    }

    @Test fun `a loop right after pause and play is not a new video`() {
        tapFirst(1)
        touch()
        sound()
        pass(5000)
        touch()
        sound(1)
        pass(400)
        sound(2)
        pass(4000)
        assertEquals(1, count)
    }

    @Test fun `time in pause is not watching`() {
        tapFirst(1, stay = 1000)
        sound()
        pass(60_000)
        assertEquals(0, count)
        sound(1)
        pass(2000)
        assertEquals(1, count)
        assertTrue(watched in 3000..3400)
    }

    @Test fun `a new video that loads slowly after a swipe still counts`() {
        tapFirst(1)
        touch()
        pass(200)
        sound()
        pass(5000)
        sound(2)
        pass(4000)
        assertEquals(2, count)
    }

    @Test fun `a touch long before a loop changes nothing`() {
        tapFirst(1)
        touch()
        pass(2000)
        sound(2)
        pass(4000)
        assertEquals(1, count)
    }

    @Test fun `going back to a player that is still there does not count again`() {
        front = Feed.REELS
        tapFirst(1)
        swipeReel(1, 2)
        swipeReel(2, 1)
        swipeReel(1, 2)
        assertEquals(2, count)
    }

    @Test fun `two sounds that start together are one video`() {
        tapFirst(1)
        touch()
        pass(400)
        sound(2)
        sound(2, 3)
        pass(4000)
        assertEquals(2, count)
    }

    @Test fun `coming back to the app without a touch is the same video`() {
        tapFirst(1)
        open(null)
        sound()
        pass(60_000)
        open(Feed.SHORTS)
        sound(2)
        pass(4000)
        assertEquals(1, count)
    }

    @Test fun `going home with a swipe and coming back is the same video`() {
        tapFirst(1)
        touch()
        open(null)
        sound()
        pass(2000)
        open(Feed.SHORTS)
        sound(2)
        pass(4000)
        assertEquals(1, count)
    }

    @Test fun `each app keeps its own video`() {
        tapFirst(1)
        open(null)
        sound()
        open(Feed.REELS)
        tapFirst(2)
        open(null)
        sound()
        open(Feed.SHORTS)
        sound(3)
        pass(4000)
        assertEquals(2, count)
    }

    @Test fun `music that plays outside of the two apps never counts`() {
        front = null
        sound(9)
        pass(10_000)
        open(Feed.REELS)
        touch()
        pass(5000)
        assertEquals(0, count)
        assertEquals(0L, watched)
        assertFalse(tracker.watching)
    }

    @Test fun `nothing counts while the app is not in front`() {
        tapFirst(1, stay = 1000)
        open(null)
        pass(10_000)
        assertEquals(0, count)
    }

    @Test fun `minutes stop after 3 minutes in one player`() {
        tapFirst(1, stay = 600_000)
        assertEquals(180_000L, watched)
    }

    @Test fun `loops with new players keep adding minutes`() {
        tapFirst(1, stay = 100_000)
        sound(2)
        pass(100_000)
        sound(3)
        pass(100_000)
        assertEquals(300_000L, watched)
    }

    @Test fun `time the phone was asleep is not watched`() {
        tapFirst(1, stay = 1000)
        now += 3_600_000
        look()
        assertTrue(watched <= 2000)
    }

    @Test fun `the counter is wanted while a video plays and a little longer`() {
        look()
        assertFalse(tracker.watching)
        tapFirst(1)
        assertTrue(tracker.watching)
        sound()
        pass(8000)
        assertTrue(tracker.watching)
        pass(4000)
        assertFalse(tracker.watching)
        sound(1)
        assertTrue(tracker.watching)
        open(null)
        assertFalse(tracker.watching)
    }
}
