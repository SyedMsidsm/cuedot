<img src="design/logo/concepts/a-cuedot-icon.svg" width="96" alt="">

# Cuedot

Counts the Instagram Reels and YouTube Shorts you watch, and makes you take a break when you go over your limit.

**[Download for Android](https://github.com/SyedMsidsm/cuedot/releases/download/v0.9.0/cuedot.apk)** (27 MB, Android 11 and newer), then [install it](#install-it).

![Six screens of Cuedot: today's numbers, the small counter on top of a video, the first and the last warning, the break with its clock, and the week report](docs/android-app.png)

- A small counter sits on top while you watch. A video counts after 3 seconds, so quick skips don't.
- Reels and Shorts each have their own daily limit.
- Over the limit you get 3 warnings. Then both apps are closed for as long as you chose.
- A report shows each week and each year, in videos and in minutes.
- Everything stays on your phone. No account, no ads, no tracking. The app does not even ask for internet access.

**Cuedot is new.** It counts on a Samsung phone with Android 17 and the real Instagram app. YouTube Shorts were tested in an Android emulator, with the real YouTube app. Other phones have not been tried yet. If something doesn't count, [write it here](https://github.com/SyedMsidsm/cuedot/issues) and say which phone and which Android version you have.

An iPhone version is planned.

## Install it

1. Open this page on your phone and tap **Download for Android** above. Chrome warns about every app file. Tap **Download anyway**.
2. Open the file. The first time, your browser is not allowed to install apps. Tap **Settings**, turn on **Allow from this source**, go back and open the file again.
3. Tap **Install**. If Google Play Protect wants to check the app, tap **Scan app**, then **Install**.
4. Open Cuedot and choose your limits.
5. Turn on counting: tap **Open settings**, choose **Cuedot**, turn on the switch and tap **Allow**. On a Samsung phone, tap **Installed apps** first.

### Cuedot is greyed out

Android 13 and newer lock that switch for apps that don't come from the Play Store. You unlock it once:

1. Tap the grey **Cuedot** and close the message.
2. Go back to Cuedot and tap **Open app info**.
3. Tap the three dots at the top and choose **Allow restricted settings**. The dots are only there after step 1.
4. Go back to Cuedot and tap **Open settings** again.

### Your phone refuses to install it

- In some countries Google Play Protect [blocks every app](https://developers.google.com/android/play-protect/warning-dev-guidance) that uses the accessibility permission and comes from a browser, a chat or a file manager. Installing from a computer with a cable is not on Google's list: `adb install cuedot.apk`.
- If Advanced Protection is on, Android 17 [does not let apps like this one](https://www.androidauthority.com/android-17-beta-2-advanced-protection-mode-accessibility-apps-3648860) use the accessibility permission. Cuedot can't count then.

### New versions

Install a new version over the old one, the same way. Your numbers stay.

## Why it needs the accessibility permission

It is the only way on Android to see that a Reel or a Short is on the screen. Cuedot looks at Instagram and YouTube only. It sees which player is open and when the video changes. It does not read any text, it does not save what the video is, and it has no way to send anything.

Some banking apps don't like it when any accessibility service is on. If yours complains, turn Cuedot off in the accessibility settings while you use it.

## What it can't do

- It finds the players by the names that Instagram and YouTube give them. When one of those apps changes, counting can stop until the names here are updated: [Screen.kt](android/app/src/main/kotlin/app/cuedot/Screen.kt).
- It does not see Instagram or YouTube in a browser, and no other apps such as TikTok.
- It is your own app on your own phone, so you can always switch it off or remove it.

## Build it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or newer with the Android tools, and a phone with USB debugging switched on.

1. Connect the phone. If it has the downloaded Cuedot, remove that first: your own build has another signature.
2. Run `flutter run --release` in this folder.

Run the tests with `flutter test`, and in the `android` folder with `./gradlew :app:testDebugUnitTest`. Flutter makes `gradlew` when you build the app for the first time.

## How it is built

- `lib/` has the screens you open yourself, in Flutter.
- `android/app/src/main/kotlin/app/cuedot/` watches, counts, and shows the counter, the warnings and the break, in Kotlin. The rules are in `Rules.kt` and `Tracker.kt` and don't touch Android, so they are easy to test.
- `docs/plan.md` has the rules in words. `design/` has the design, with a version you can click through: open `design/preview/index.html`.

## Licence

[MIT](LICENSE). The letters are Lexend, under the [SIL Open Font License](fonts/OFL.txt).

Cuedot has nothing to do with Instagram, Meta, YouTube or Google.
