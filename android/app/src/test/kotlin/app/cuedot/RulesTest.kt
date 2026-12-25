package app.cuedot

import org.junit.Assert.assertEquals
import org.junit.Test

class RulesTest {
    private val settings = Settings(reels = 50, shorts = 30, gap = 5)

    /** Counts videos of one kind and notes at which number something happened. */
    private fun watch(from: Day, feed: Feed, times: Int, settings: Settings = this.settings): Pair<Day, List<String>> {
        val steps = mutableListOf<String>()
        var day = from
        repeat(times) {
            val (next, step) = Rules.count(day, settings, feed)
            day = next
            if (step != Step.NOTHING) steps += "${day.count(feed)} $step"
        }
        return day to steps
    }

    @Test fun `warnings come at 51, 56 and 61 and the break at 66`() {
        val (day, steps) = watch(Day("d"), Feed.REELS, 66)
        assertEquals(listOf("51 WARNING", "56 WARNING", "61 WARNING", "66 BREAK"), steps)
        assertEquals(0, day.warnings)
        assertEquals(1, day.breaks)
    }

    @Test fun `after a break the next warning comes 5 videos later`() {
        val (_, steps) = watch(Day("d"), Feed.REELS, 86)
        assertEquals(listOf("71 WARNING", "76 WARNING", "81 WARNING", "86 BREAK"), steps.drop(4))
    }

    @Test fun `both apps share the same warnings`() {
        val (reels, first) = watch(Day("d", reels = 50, shorts = 30), Feed.REELS, 1)
        assertEquals(listOf("51 WARNING"), first)
        val (day, more) = watch(reels, Feed.SHORTS, 5)
        assertEquals(listOf("35 WARNING"), more)
        assertEquals(2, day.warnings)
    }

    @Test fun `videos inside the other limit do not bring the next warning closer`() {
        val (over, _) = watch(Day("d", reels = 50), Feed.REELS, 1)
        val (day, steps) = watch(over, Feed.SHORTS, 30)
        assertEquals(emptyList<String>(), steps)
        assertEquals(0, day.since)
    }

    @Test fun `a warning says how many videos are left`() {
        val left = mutableListOf<Int>()
        var day = Day("d", reels = 50)
        repeat(15) {
            val (next, step) = Rules.count(day, settings, Feed.REELS)
            day = next
            if (step == Step.WARNING) left += Rules.untilBreak(day, settings)
        }
        assertEquals(listOf(15, 10, 5), left)
    }

    @Test fun `other limits and gaps work the same way`() {
        val (_, steps) = watch(Day("d"), Feed.SHORTS, 6, Settings(shorts = 2, gap = 1))
        assertEquals(listOf("3 WARNING", "4 WARNING", "5 WARNING", "6 BREAK"), steps)
    }

    @Test fun `lowering the limit below the count warns on the next video`() {
        val (_, steps) = watch(Day("d", reels = 40), Feed.REELS, 1, settings.copy(reels = 30))
        assertEquals(listOf("41 WARNING"), steps)
    }
}
