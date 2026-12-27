<img src="design/logo/concepts/a-cuedot-icon.svg" width="96" alt="">

# Cuedot

Counts the Instagram Reels and YouTube Shorts you watch, and makes you take a break when you go over your limit.

**[Download for Android](https://github.com/SyedMsidsm/cuedot/releases/download/v0.10.0/cuedot.apk)** (27 MB, Android 11 and newer), then [install it](#install-it).

![Six screens of Cuedot: today's numbers, the small counter on top of a video, the first and the last warning, the break with its clock, and the week report](docs/android-app.png)

- A small counter sits on top while you watch. A video counts after 3 seconds, so quick skips don't.
- Reels and Shorts each have their own daily limit.
- Over the limit you get 3 warnings. Then both apps are closed for as long as you chose.
- A report shows each week and each year, in videos and in minutes.
- Everything stays on your phone. No account, no ads, no tracking. The app does not even ask for internet access.

**Cuedot is new, and 0.10 counts in a new way.** It counts on a Samsung phone with Android 17, with the real Instagram and YouTube apps. Other phones have not been tried yet. It is a counter with [some mistakes](#what-it-gets-wrong). If something doesn't count, [write it here](https://github.com/SyedMsidsm/cuedot/issues) and say which phone and which Android version you have.

An iPhone version is planned.

## Install it

1. Open this page on your phone and tap **Download for Android** above. Chrome warns about every app file. Tap **Download anyway**.
2. Open the file. The first time, your browser is not allowed to install apps. Tap **Settings**, turn on **Allow from this source**, go back and open the file again.
3. Tap **Install**. If Google Play Protect wants to check the app, tap **Scan app**, then **Install**.
4. Open Cuedot and choose your limits.
5. Turn on counting. Cuedot needs two permissions: **Display over other apps** and **Usage access**. Tap **Open settings**, choose **Cuedot** and turn the switch on, once for each. On a Samsung phone they are called **Appear on top** and **Usage data access**.

### The switch is greyed out

Android locks these two switches for apps that don't come from a store. You unlock them once:

1. Tap the greyed out switch and close the message.
2. Go back to Cuedot and tap **Open app info**.
3. Tap the three dots at the top and choose **Allow restricted settings**.
4. Go back to Cuedot and tap **Open settings** again.

### New versions

Install a new version over the old one, the same way. Your numbers stay.

**Coming from 0.9?** Cuedot no longer uses the accessibility permission. After the update, open Cuedot, tap **Turn on** and allow the two permissions above.

## How it counts

Cuedot does not read your screen. It goes by three things that Android tells it:

- **Which app is in front** (usage access). It only acts for Instagram and YouTube.
- **When a video's sound starts and stops.** Every new Reel or Short starts a new sound player. Cuedot does not hear the sound itself and does not use the microphone.
- **That a finger touched the screen**, not where. A new sound after a swipe is a new video. A new sound without one is the same video starting again.

The counter, the warnings and the break are drawn over Instagram and YouTube only. When another app is in front, Cuedot shows nothing on it. This matters for payment apps: [Google Pay](https://support.google.com/pay/india/answer/10728104?hl=en), for example, stops payments while another app is drawn over it.

Cuedot keeps counting in the background and starts again by itself after a restart of the phone. If you force stop it, it stays off until you open it. Some phones put apps to sleep to save battery. If counting stops on a Samsung phone, add Cuedot to **Never sleeping apps** in the battery settings.

## What it gets wrong

- A **normal YouTube video** counts as one Short when you watch it upright. Turned sideways it doesn't.
- **Swiping back** to a video you have seen counts it again.
- Other sounds inside the two apps may count, such as **Instagram Stories, videos in the feed and voice messages**.
- A video **without sound** may not count at all.
- Reading the comments while a Short plays again and again can add one count.
- A video that moves on by itself, without your touch, is not counted again.
- **Music from another app** that changes songs while Instagram or YouTube is open could count.

## What it can't do

- Videos watched in split screen or in a pop-up window are not counted.
- It does not see Instagram or YouTube in a browser, and no other apps such as TikTok.
- It leans on a detail of Android that is not meant for apps, to tell one sound player from the next. A new Android version could break that.
- It is your own app on your own phone, so you can always stop it, take a permission away or remove it.

## Build it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer with the Android tools, and a phone with USB debugging switched on.

1. Connect the phone. If it has the downloaded Cuedot, remove that first: your own build has another signature.
2. Run `flutter run --release` in this folder.

Run the tests with `flutter test`, and in the `android` folder with `./gradlew :app:testDebugUnitTest`. Flutter makes `gradlew` when you build the app for the first time.

## How it is built

- `lib/` has the screens you open yourself, in Flutter.
- `android/app/src/main/kotlin/app/cuedot/` counts, and shows the counter, the warnings and the break, in Kotlin. `Watcher.kt` runs in the background. The rules are in `Rules.kt`, `Tracker.kt` and `Front.kt`, which don't touch Android, so they are easy to test.
- `docs/plan.md` has the rules in words. `design/` has the design, with a version you can click through: open `design/preview/index.html`.

## Licence

[MIT](LICENSE). The letters are Lexend, under the [SIL Open Font License](fonts/OFL.txt).

Cuedot has nothing to do with Instagram, Meta, YouTube or Google.
