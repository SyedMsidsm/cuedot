# Plan

What Cuedot does, and why it works the way it does.

## Goal

Help people scroll less. The app counts each Instagram Reel and YouTube Short you watch, shows the number while you watch, and forces a break when you ignore your limit.

## Rules

What the app was made for:

- Instagram Reels and YouTube Shorts count. Chats and feed posts are not meant to (see below for what slips through).
- A video counts once it is watched, not when it appears.
- Reels and Shorts each have their own daily limit.
- Going over a limit gives a warning. After 3 warnings, Instagram and YouTube are both closed for a forced break.
- You set how long the break lasts. The apps open again only when it ends.
- Warnings go back to 0 after every forced break.
- A report shows the week and the year.

Three numbers that can be changed in settings:

- "Watched" means 3 seconds of playing. Quick skips do not count.
- Limits are a number of videos per day.
- Warnings are 5 videos apart. With a limit of 50 they come at 51, 56 and 61, and the break starts at 66.

The small print:

- Both apps share the same 3 warnings.
- A video that loops, or that you pause and play, counts once.
- Swiping back to a video counts it again.
- After a break, if the count is still over the limit, the next warning comes 5 videos later.
- Counts and warnings start again at midnight. A break that is running keeps running.
- Limits and break length cannot be changed during a break.
- The report shows videos and minutes, with Reels and Shorts apart. The week is by day, the year is by month.

## Android

The real Instagram and YouTube apps stay in use. Cuedot does not read the screen. It learns three things:

- Usage access tells which app is in front.
- Android tells every app when a sound player starts or stops. Each new video starts one. The player's number is read from its text form, which is not an official way.
- A one-dot window over the two apps is told when a finger touches the screen, but not where.

A new player right after a touch is a new video. A new player without a touch is the same one starting again. While somebody scrolls in the comments, a Short that starts again is also told by its short silence and by running exactly as long as before. A phone on its side shows a long video, so nothing counts then.

The counter, warnings and break need "Display over other apps". They are only drawn while Instagram or YouTube is in front, because payment apps stop when something is drawn over them. A background service with a notification keeps it all going, also after a restart.

The warnings and the break are a screen of their own, in front of the app, because that is what makes Instagram and YouTube pause the video. If Android does not let that screen open, the service covers the app itself.

The first version looked at the screen instead, which was more exact. It was dropped, because payment apps refused to work beside it and phones blocked installing it.

What this way gets wrong: a normal YouTube video counts as one Short; Stories, feed videos and voice messages with sound may count; videos without sound may not; swiping back counts again.

## iPhone (planned)

iOS gives apps no way to see Reels inside the real Instagram app. So the iPhone app will open the web versions of Instagram and YouTube inside itself and count there. One iOS Shortcut automation per app will send you to Cuedot when you tap the real Instagram or YouTube.

Google may refuse a YouTube login inside an app. Shorts still play without an account.

## Ways considered for iPhone

| Way | Good | Bad |
|---|---|---|
| Web versions inside our app (chosen) | Counts every video, free to install | Web versions feel a bit different |
| Apple's Screen Time tools with the real apps | Real apps stay in use | Minutes only, no video count, needs a $99 a year account |
| Android only | Quickest | No iPhone app |

## Data

Everything stays on the phone. No account, no ads, no tracking. Two phones keep two separate counts.

## Not included

Other apps such as TikTok, syncing between phones, and Instagram or YouTube opened in a browser.

## Where it stands

1. Design and logo: done.
2. Android app: the first version is out.
3. iPhone app: planned. It will be built on GitHub's Macs.
