# Icons

Eight line icons, drawn in code: `_IconPainter` in [lib/widgets.dart](lib/widgets.dart). They come from the logo: even, round lines and one solid dot.

## Rules

- **Canvas:** 24 by 24. The drawing stays inside 2 to 22, the width of the lines included.
- **Lines:** 2 wide, round ends, round corners, one colour.
- **Dot:** a filled circle in the same colour as the lines. It marks the part that matters: the count in Today, the knobs in Settings, the keyhole in the lock. An icon that has no such part gets no dot.
- **Gaps:** 1.5 between a dot and the round end of a line next to it.
- **Boxes:** corners of 4.

## Sizes

24 in the tab bar, on buttons and beside text. 20 for the arrows at the end of a row and in the report. Both use the same drawing.

## Decisions

- Plus and minus reach only from 5 to 19, so they don't look bigger than the icons beside them.
- Back and Next sit 0.75 further to the side they point to, because an arrow head in the exact middle looks off centre.
- Yellow is never used for an icon. It only means "watched", "over your limit" or "break".

## Compare new icons with

Today, Settings and the lock.
