package app.cuedot

import android.graphics.Rect
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityWindowInfo

/**
 * Finds the Reels or Shorts player. It uses the names, kinds and places of views and never reads their text.
 * When an update of Instagram or YouTube breaks the counting, the names to change are in [PLAYERS].
 */
object Screen {
    private val PLAYERS = mapOf(
        Feed.REELS to "com.instagram.android:id/clips_viewer_view_pager",
        Feed.SHORTS to "com.google.android.youtube:id/reel_recycler",
    )

    /** [host] is the app that is open, whatever it shows. [seen] is there only while a Reel or Short is on the screen. */
    class Look(val host: Feed?, val seen: Seen?)

    fun look(windows: List<AccessibilityWindowInfo>): Look {
        var host: Feed? = null
        for (window in windows) {
            if (window.type != AccessibilityWindowInfo.TYPE_APPLICATION || window.isInPictureInPictureMode) continue
            val root = window.root ?: continue
            // Any other app: only its package name was read.
            val feed = Feed.entries.find { it.hostPackage == root.packageName?.toString() } ?: continue
            host = host ?: feed
            val player = root.findAccessibilityNodeInfosByViewId(PLAYERS.getValue(feed)).find { it.isVisibleToUser } ?: continue
            return Look(feed, seen(feed, player))
        }
        return Look(host, null)
    }

    private fun seen(feed: Feed, player: AccessibilityNodeInfo): Seen {
        // YouTube's list holds the videos itself. In Instagram's pager there is one more list in between.
        val inside = children(player)
        val list = inside.singleOrNull()?.takeIf { it.className?.endsWith("RecyclerView") == true }
        val videos = (if (list != null) children(list) else inside)
            .filter { it.isVisibleToUser }
            .map { it to Rect().also(it::getBoundsInScreen) }
            .sortedBy { (_, box) -> box.top }

        val middle = Rect().also(player::getBoundsInScreen).centerY()
        val at = videos.indexOfFirst { (_, box) -> middle in box.top until box.bottom }
        if (at < 0) return Seen(feed, player, null)
        val video = videos[at].first
        return Seen(
            feed, player, video, videos.getOrNull(at - 1)?.first, videos.getOrNull(at + 1)?.first,
            video.collectionItemInfo?.rowIndex ?: 0,
        )
    }

    private fun children(node: AccessibilityNodeInfo) = (0 until node.childCount).mapNotNull(node::getChild)
}
