# Design

The clickable version is [preview/index.html](preview/index.html). This page holds the numbers the app is built from.
Pixel values are for a screen 390 wide and 844 tall.

## The idea

One yellow dot shows how much you have watched.

In film and TV, a small mark in the corner of the picture warns that the reel is about to end or a break is about to start. It is called a cue dot. Here the same dot is the counter, the warning and the break:

- it grows in the counter while you watch
- it spreads further over the video with each warning
- it covers the whole screen when the break starts, then shrinks as the time passes

Two rules come from this:

1. **Only counts and time are round.** Buttons, panels and tabs are rounded rectangles.
2. **Yellow only means "watched", "over your limit" or "break".** It is never used for a normal button or as decoration.

## Colours

| Name | Dark | Light | Used for |
| --- | --- | --- | --- |
| Dot | `#FFC21A` | `#FFC21A` | the dot, always with black text on it |
| Background | `#212325` | `#E9EAEC` | screens |
| Raised | `#2C2F32` | `#FFFFFF` | small buttons, tab groups, pressed rows |
| Track | `#3A3D41` | `#D6D8DB` | the empty part of a slider |
| Text | `#F4F4F2` | `#1B1C1E` | main text, main button |
| Text 2 | `#BCBEC1` | `#4A4D51` | second line, values |
| Text 3 | `#999CA0` | `#5F6266` | small notes, inactive tabs |
| Well | `#0E0F10` | `#1B1C1E` | the empty circle behind the dot |
| Ring | `#63676C` | `#1B1C1E` | edge of the empty circle |
| Panel | `#151618` | `#1B1C1E` | behind the chart, dark in both themes |
| Bar | `#8D9095` | `#8D9095` | chart bars inside the limit |

Text reaches a contrast of at least 5 to 1. Only things that are switched off are fainter (locked settings, the circles while counting is off). The dot and the chart sit on dark in both themes, because yellow on a light background is hard to see.

## Type

Lexend, weights 400, 500 and 600. SIL Open Font License, so it can be packed into the app.

| Where | Size / line | Weight |
| --- | --- | --- |
| First open headline | 40 / 46 | 500 |
| Screen title | 28 / 36 | 500 |
| Break clock | 108 (82 from one hour up) | 500 |
| Counter number | 21 (17 from 100 up) | 600 |
| Text and buttons | 16 / 24 | 400, 500 |
| Smallest text | 12 / 16 | 400 |

Lexend digits have different widths. In the break clock, every digit after the first colon gets its own box, 0.61 of the font size wide, so the clock does not shake.

## Sizes

- Screen edge 20. Everything sits on steps of 4.
- Main button 52 tall, corner 16. Small button 44 by 44, corner 12. Chart panel corner 22.
- Every tap area is at least 44 tall, also where the button looks smaller (report tabs 38, "Turn on" 40).
- Chart bars are narrower than a finger, so the table below the chart has the same numbers.

## The dot

- **Size:** its area follows the count. `radius = circle radius × √(count ÷ limit)`, never more than 1.06 × the circle.
- **Number:** drawn twice, once light on dark and once black on yellow. The yellow copy is cut to the dot, so the number changes colour exactly where the dot covers it. In Flutter: a `Stack` with a `ClipPath`.
- **Counter:** 56 wide, 12 from the edge. You can drag it. It docks to the nearer side. It is only there while a Reel or Short is on screen.
- **Today:** two circles. A bigger limit is a bigger circle.

| Moment | Circle radius | Centre |
| --- | --- | --- |
| First warning | 236 | 262, 280 |
| Second warning | 324 | 250, 374 |
| Last warning | 432 | 230, 330 |
| Break | `28 + 484 × time left ÷ break length` | 195, 372 |

## Motion

Two curves. Out: `cubic-bezier(.23, 1, .32, 1)`. In and out: `cubic-bezier(.77, 0, .175, 1)`.

| Moment | What moves | Time |
| --- | --- | --- |
| Watching | a white arc runs around the counter | 3 seconds, even speed |
| Skipped too soon | the arc goes back | 160 ms |
| A video counts | the number rolls up, the dot grows | 240 ms, 480 ms |
| Warning opens | the dot grows out of the counter and the number travels with it | 480 ms |
| | title and text rise 8 px, then the buttons | 240 ms, start at 160 and 220 ms |
| Warning closes | text fades, dot and number go back into the counter | 120 ms, 320 ms |
| Break starts | yellow fills the screen from the counter, then the text rises | 700 ms, 240 ms |
| During the break | the dot shrinks with the time left | the whole break |
| Opening Today | the dots grow from the last number you saw to now | 480 ms |
| Report changes | bars and limit lines change height | 240 ms |
| First open | the dot grows in 3 steps, fills the screen, shrinks back | 2.8 seconds, once |

Not animated on purpose: tabs, tables, settings rows and the report when it opens. You see those often.

**Less motion** (phone setting): nothing grows or travels. Warnings and the break fade in. The 3 second arc stays, because it is information. On Android this setting switches every animation off, so there they are just there at once.

Every animation can be interrupted. Closing a warning while it is still opening works from where it is.

## Report

- Week: Monday to Sunday, arrows for earlier weeks. Year: an average day for each month.
- Reels go up, Shorts go down, on one scale. Each has a dashed line at its limit.
- Only the part over the limit is yellow. A 2 px gap separates it from the grey part.
- Tap a bar for its numbers. The table below has every number too.
- Limits are in videos, so the Minutes view has no limit lines.

## Words

- Short, plain sentences. No blame and no jokes about willpower.
- Always say what happens next: "10 more and both apps close for 30 minutes."
- A button says what it does: "Stop now", "Keep watching", "Open settings".
- No skip button in a break, and the settings that could shorten it are locked.

## To settle on a real phone

- Vibration with the warnings: 1, 2 and 3 taps is the idea.
- The best starting place for the counter, clear of Instagram's and YouTube's own buttons.
- The exact words in the iPhone Shortcuts steps.
