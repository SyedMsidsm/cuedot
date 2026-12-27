<p align="center">
  <img src="docs/banner.png" alt="Cuedot counts your Reels and Shorts, then makes you stop. A daily limit, 3 warnings and a break.">
</p>

<p align="center">
  <a href="https://github.com/SyedMsidsm/cuedot/releases/download/v0.10.0/cuedot.apk">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/download-light.png">
      <img src="docs/download-dark.png" width="320" alt="Download for Android">
    </picture>
  </a>
</p>

<p align="center">
  Free and open source. No account, no ads, no tracking.<br>
  27 MB, for Android 11 and newer. <a href="#install-in-3-steps">How to install it</a>
</p>

## What it does

- **Counts while you watch.** A small counter sits on top of Instagram and YouTube. A video counts after 3 seconds, so quick skips don't.
- **Holds you to your limit.** Reels and Shorts each have their own daily limit.
- **Makes you stop.** Over the limit you get 3 warnings. Then both apps close for as long as you chose.
- **Shows your week and year**, in videos and in minutes.

![Six screens of Cuedot: today's numbers, the small counter on top of a video, the first and the last warning, the break with its clock, and the week report](docs/android-app.png)

It counts on a Samsung phone with Android 17, with the real Instagram and YouTube apps. Older Android versions and other phones have not been tried. It also makes [some mistakes](#what-it-gets-wrong). If something doesn't count, [write it here](https://github.com/SyedMsidsm/cuedot/issues) and say which phone and which Android version you have.

## Install in 3 steps

### 1. Download and install

1. Open this page on your phone and tap **Download for Android** above. Chrome warns about every app file. Tap **Download anyway**.
2. Open the file. The first time, tap **Settings** and turn on **Allow from this source**. Then go back and open the file again.
3. Tap **Install**. If Google Play Protect wants to check the app, tap **Scan app**, then **Install**.

### 2. Set your limits

Open Cuedot and tap **Set my limits**. Choose how many Reels and Shorts a day, and how long a break lasts.

<p align="center"><img src="docs/step-limits.png" width="260" alt="Cuedot's first screen, with the button Set my limits"></p>

### 3. Turn on two switches

Tap **Open settings**, choose **Cuedot** and turn the switch on. Do it once for each of the two.

<p align="center"><img src="docs/step-counting.png" width="260" alt="Cuedot's screen Turn on counting, with Display over other apps and Usage access"></p>

<p align="center"><img src="docs/step-switches.png" width="300" alt="The two switches in Android: Allow display over other apps, and Permit access to app usage data"></p>

On a Samsung phone they are called **Appear on top** and **Usage data access**.

That's it. Open Instagram or YouTube and watch.

### Is a switch greyed out?

Android locks these two switches for apps that don't come from a store. You unlock them once:

1. Tap the greyed out switch and close the message.
2. Go back to Cuedot and tap **Open app info**.
3. Tap the three dots at the top and choose **Allow restricted settings**.
4. Go back to Cuedot and tap **Open settings** again.

<p align="center"><img src="docs/step-unlock.png" width="300" alt="A greyed out switch, and Allow restricted settings behind the three dots in App info"></p>

### New versions

Install a new version over the old one, the same way. Your numbers stay.

**Coming from 0.9?** Cuedot no longer uses the accessibility permission. After the update, open Cuedot, tap **Turn on** and turn on the two switches above.

## Your privacy

Everything stays on your phone. The app does not even ask for internet access, so it cannot send anything.

Cuedot does not read your screen. It goes by three things that Android tells it:

- **Which app is in front.** It only acts for Instagram and YouTube.
- **When a video's sound starts and stops.** It does not hear the sound and does not use the microphone.
- **That a finger touched the screen**, not where.

It draws over Instagram and YouTube only. This matters for payment apps: [Google Pay](https://support.google.com/pay/india/answer/10728104?hl=en), for example, stops payments while another app is drawn over it.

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

## If counting stops

Cuedot keeps counting in the background and starts again by itself after a restart of the phone. If you force stop it, it stays off until you open it. Some phones put apps to sleep to save battery. On a Samsung phone, add Cuedot to **Never sleeping apps** in the battery settings.

<details>
<summary><b>How a new video is told apart</b></summary>

Every new Reel or Short starts a new sound player. A new sound after a swipe is a new video. A new sound without one is the same video starting again. [docs/plan.md](docs/plan.md) has all the rules in words.

</details>

<details>
<summary><b>Build it yourself</b></summary>

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer with the Android tools, and a phone with USB debugging switched on.

1. Connect the phone. If it has the downloaded Cuedot, remove that first: your own build has another signature.
2. Run `flutter run --release` in this folder.

Run the tests with `flutter test`, and in the `android` folder with `./gradlew :app:testDebugUnitTest`. Flutter makes `gradlew` when you build the app for the first time.

</details>

<details>
<summary><b>How it is built</b></summary>

- `lib/` has the screens you open yourself, in Flutter.
- `android/app/src/main/kotlin/app/cuedot/` counts, and shows the counter, the warnings and the break, in Kotlin. `Watcher.kt` runs in the background. The rules are in `Rules.kt`, `Tracker.kt` and `Front.kt`, which don't touch Android, so they are easy to test.
- `docs/plan.md` has the rules in words. `design/` has the design, with a version you can click through: open `design/preview/index.html`.

</details>

## Licence

[MIT](LICENSE). The letters are Lexend, under the [SIL Open Font License](fonts/OFL.txt).

Cuedot has nothing to do with Instagram, Meta, YouTube or Google.
