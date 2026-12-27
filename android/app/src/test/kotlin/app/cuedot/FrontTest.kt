package app.cuedot

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class FrontTest {
    private val front = Front("app.cuedot")
    private val instagram = Feed.REELS.hostPackage
    private val youtube = Feed.SHORTS.hostPackage

    @Test fun `the app that came up last is in front`() {
        front.came("launcher", "home")
        assertNull(front.any)
        front.went("launcher", "home", 0)
        front.came(youtube, "main")
        assertEquals(Feed.SHORTS, front.alone)
        front.went(youtube, "main", 0)
        front.came("pay", "main")
        assertNull(front.any)
    }

    @Test fun `going from one screen of the app to the next keeps it in front`() {
        front.came(instagram, "main")
        front.came(instagram, "story")
        front.went(instagram, "main", 0)
        assertEquals(Feed.REELS, front.alone)
    }

    @Test fun `next to another app it is there, but not alone`() {
        front.came(youtube, "main")
        front.came("pay", "main")
        assertEquals(Feed.SHORTS, front.any)
        assertNull(front.alone)
        front.went("pay", "main", 0)
        assertEquals(Feed.SHORTS, front.alone)
    }

    @Test fun `Cuedot itself does not count as another app`() {
        front.came(instagram, "main")
        front.came("app.cuedot", "stop")
        assertEquals(Feed.REELS, front.alone)
        front.went(instagram, "main", 0)
        assertNull(front.any)
    }

    @Test fun `an app that crashed or was closed by force is gone`() {
        front.came("other", "main")
        front.stopped("other", "main", 5_000)
        front.came(instagram, "main")
        assertEquals(Feed.REELS, front.alone)
        front.stopped(instagram, "main", 9_000)
        assertNull(front.any)
    }

    @Test fun `also when it was left and opened again a while before`() {
        front.came(instagram, "main")
        front.went(instagram, "main", 1_000)
        front.came(instagram, "main")
        front.stopped(instagram, "main", 60_000)
        assertNull(front.any)
    }

    @Test fun `the older one of two screens of one name can go`() {
        front.came(instagram, "modal")
        front.went(instagram, "modal", 1_000)
        front.came(instagram, "modal")
        front.stopped(instagram, "modal", 1_800)
        assertEquals(Feed.REELS, front.alone)
    }

    @Test fun `with both apps up, the newest one is meant`() {
        front.came(instagram, "main")
        front.came(youtube, "main")
        assertEquals(Feed.SHORTS, front.alone)
        front.came(instagram, "main")
        assertEquals(Feed.REELS, front.alone)
    }
}
