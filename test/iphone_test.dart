import 'dart:convert';

import 'package:cuedot/iphone/counter.dart';
import 'package:cuedot/iphone/page.dart';
import 'package:cuedot/iphone/trial.dart';
import 'package:cuedot/iphone/watch.dart';
import 'package:cuedot/main_iphone.dart';
import 'package:cuedot/model.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake.dart';

void main() {
  setUpAll(loadLetters);

  group('which video is on the page', () {
    (Feed, String)? video(String address, {bool big = true}) {
      final uri = Uri.parse(address);
      return PageLook(uri.host, uri.path, big: big, videos: 5, source: 77).video;
    }

    test('Reels and Shorts have a name', () {
      expect(video('https://www.instagram.com/reels/DAbc-123_xY/'), (Feed.reels, 'DAbc-123_xY'));
      expect(video('https://www.instagram.com/reel/DAbc-123_xY/'), (Feed.reels, 'DAbc-123_xY'));
      expect(video('https://www.instagram.com/some.one_1/reel/DAbc-123_xY/'), (Feed.reels, 'DAbc-123_xY'));
      expect(video('https://m.youtube.com/shorts/-9p9mevWYU4'), (Feed.shorts, '-9p9mevWYU4'));
      expect(video('https://www.youtube.com/shorts/-9p9mevWYU4?feature=share'), (Feed.shorts, '-9p9mevWYU4'));
    });

    test('nothing else counts', () {
      for (final address in [
        'https://www.instagram.com/',
        'https://www.instagram.com/p/DAbc-123_xY/',
        'https://www.instagram.com/stories/some.one/123456/',
        'https://www.instagram.com/some.one/reels/',
        'https://www.instagram.com/reels/audio/123456789/',
        'https://m.youtube.com/watch',
        'https://m.youtube.com/@someone/shorts',
        'https://m.youtube.com/reels/DAbc-123_xY/',
        'https://notinstagram.com/reels/DAbc-123_xY/',
      ]) {
        expect(video(address), isNull, reason: address);
      }
      expect(video('https://www.instagram.com/reels/DAbc-123_xY/', big: false), isNull, reason: 'no video yet');
    });

    test('a list of Reels without a name goes by the file', () {
      expect(video('https://www.instagram.com/reels/'), (Feed.reels, '77'));
    });

    test('reads what the page answers', () {
      final look = PageLook.fromJson(
        jsonEncode({
          'host': 'm.youtube.com',
          'path': '/shorts/abcdefghijk',
          'videos': 1,
          'big': true,
          'plays': true,
          'source': -5,
        }),
      );
      expect((look.videos, look.plays, look.source, look.video), (1, true, -5, (Feed.shorts, 'abcdefghijk')));
    });
  });

  group('when it counts', () {
    late Watch watch;
    late int now;
    const a = (Feed.reels, 'aaaaa'), b = (Feed.reels, 'bbbbb');
    setUp(() {
      watch = Watch(const Duration(seconds: 3));
      now = 10000;
    });

    /// Looks every 250 ms for as long as [ms]. Returns how often something counted.
    int see((Feed, String)? video, int ms) {
      var counted = 0;
      for (final end = now + ms; now < end; now += 250) {
        if (watch.look(video, Duration(milliseconds: now))) counted++;
      }
      return counted;
    }

    test('after 3 seconds, once', () {
      expect(see(a, 3000), 0);
      expect(watch.since, const Duration(milliseconds: 10000));
      expect(see(a, 30000), 1);
      expect(watch.since, isNull);
    });

    test('swiping past does not count', () {
      expect(see(a, 2500) + see(b, 2500) + see((Feed.reels, 'ccccc'), 2500), 0);
    });

    test('going back to a counted one does not count again', () {
      expect(see(a, 4000) + see(b, 4000), 2);
      expect(see(a, 8000) + see(b, 8000), 0);
    });

    test('a skipped one can still count later, with its full time', () {
      expect(see(a, 2000) + see(b, 2000) + see(a, 2500), 0);
      expect(see(a, 1000), 1);
    });

    test('a moment without a video changes nothing, a longer one starts again', () {
      expect(see(a, 2000) + see(null, 500) + see(a, 500), 0);
      expect(see(a, 750), 1);
      expect(see(b, 2000) + see(null, 1500) + see(b, 2500), 0);
      expect(see(b, 1000), 1);
    });

    test('time in another app does not count', () {
      expect(see(a, 1000), 0);
      now += 60000;
      expect(see(a, 2500), 0);
      expect(see(a, 1000), 1);
    });

    test('the same name on both sites is two videos', () {
      expect(see(a, 4000) + see((Feed.shorts, 'aaaaa'), 4000), 2);
    });
  });

  test('the notes say nothing about a person or a video', () {
    final notes = Notes()
      ..look(PageLook('www.instagram.com', '/some.one/reel/DAbc-123_xY/', videos: 3, big: true, plays: true, source: 4))
      ..look(PageLook('www.instagram.com', '/some.one/reel/DAbc-123_xY/', videos: 3, big: true, plays: true, source: 4))
      ..look(PageLook('shop.example.org', '/secret/page'));
    expect(notes.lines.map((line) => line.substring(9)), [
      'instagram.com /*/reel/*/, 3 videos, plays, file 1, Reels 2',
      'another site /*/*, 0 videos',
    ]);
  });

  test('buttons cannot lead out of Cuedot', () {
    expect(leadsOut('instagram://mainfeed'), 'instagram');
    expect(leadsOut('vnd.youtube://shorts'), 'vnd.youtube');
    expect(leadsOut('https://apps.apple.com/app/instagram/id389801252'), 'the App Store');
    expect(leadsOut('https://www.instagram.com/accounts/login/'), isNull);
    expect(leadsOut('about:blank'), isNull);
  });

  test('the way back from a login stays in Cuedot', () {
    const youTube = 'https://m.youtube.com/signin?next=%2F', instagram = 'https://www.instagram.com/accounts/onetap/';
    expect(belongsToApp('https://accounts.google.com/v3/signin/challenge/pwd', youTube), isTrue);
    expect(belongsToApp('https://m.facebook.com/dialog/oauth', instagram), isTrue);
    expect(belongsToApp('https://m.youtube.com/', youTube), isFalse, reason: 'the same site never asks an app');
    expect(belongsToApp('https://m.youtube.com/', 'https://accounts.google.com/ServiceLogin'), isFalse);
    expect(belongsToApp(null, 'https://www.instagram.com/'), isFalse, reason: 'Cuedot opened the first page itself');
  });

  test('the browser name gets the words that Safari has', () {
    const app = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148';
    expect(browserName(app), endsWith('(KHTML, like Gecko) Version/18.7 Mobile/15E148 Safari/604.1'));
    expect(browserName(browserName(app)), browserName(app));
  });

  void phone(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844)
      ..padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
  }

  testWidgets('the start screen opens the notes, and they can be copied', (tester) async {
    phone(tester);
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add(call.arguments);
      return null;
    });
    await tester.pumpWidget(const TrialApp());
    expect(find.text('Open Instagram'), findsOneWidget);
    expect(find.bySemanticsLabel('0 Shorts today'), findsOneWidget);
    await tester.tap(find.text('What Cuedot saw'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    expect(copied, hasLength(1));
  });

  testWidgets('the counter shows the number, runs the arc and can be dragged', (tester) async {
    phone(tester);
    final clock = Stopwatch()..start();
    Future<void> show(int count, Duration? since) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData.fromView(tester.view),
          child: Docked(
            child: Counter(
              count: count,
              limit: 50,
              words: '$count of 50 Reels',
              since: since,
              needed: const Duration(seconds: 3),
              clock: clock,
            ),
          ),
        ),
      ),
    );
    await show(3, clock.elapsed);
    await tester.pump(const Duration(seconds: 1));
    await show(4, null);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('4 of 50 Reels'), findsOneWidget);

    expect(tester.getRect(find.byType(Counter)), const Rect.fromLTWH(390 - 12 - 56, 104, 56, 56));
    await tester.drag(find.byType(Counter), const Offset(-300, 200));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(Counter)).dx, 12);
    expect(tester.getTopLeft(find.byType(Counter)).dy, closeTo(304, 25));
  });
}
