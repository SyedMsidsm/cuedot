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
        front.went("launcher", "home")
        front.came(youtube, "main")
        assertEquals(Feed.SHORTS, front.alone)
        front.went(youtube, "main")
        front.came("pay", "main")
        assertNull(front.any)
    }

    @Test fun `going from one screen of the app to the next keeps it in front`() {
        front.came(instagram, "main")
        front.came(instagram, "story")
        front.went(instagram, "main")
        assertEquals(Feed.REELS, front.alone)
    }

    @Test fun `next to another app it is there, but not alone`() {
        front.came(youtube, "main")
        front.came("pay", "main")
        assertEquals(Feed.SHORTS, front.any)
        assertNull(front.alone)
        front.went("pay", "main")
        assertEquals(Feed.SHORTS, front.alone)
    }

    @Test fun `Cuedot itself does not count as another app`() {
        front.came(instagram, "main")
        front.came("app.cuedot", "stop")
        assertEquals(Feed.REELS, front.alone)
        front.went(instagram, "main")
        assertNull(front.any)
    }

    @Test fun `with both apps up, the newest one is meant`() {
        front.came(instagram, "main")
        front.came(youtube, "main")
        assertEquals(Feed.SHORTS, front.alone)
        front.came(instagram, "main")
        assertEquals(Feed.REELS, front.alone)
    }
}
