/// Finds out which Reel or Short a web page shows, and when it counts. Nothing in here needs a phone.
library;

import 'dart:convert';

import '../model.dart';

/// Runs inside the page. The answer is the address, and the video that takes up most of the screen.
const question = '''
(() => {
  const videos = [...document.querySelectorAll('video')];
  let big = null, most = innerWidth * innerHeight / 10;
  for (const video of videos) {
    const box = video.getBoundingClientRect();
    const wide = Math.min(box.right, innerWidth) - Math.max(box.left, 0);
    const tall = Math.min(box.bottom, innerHeight) - Math.max(box.top, 0);
    if (wide > 0 && tall > 0 && wide * tall > most) { big = video; most = wide * tall; }
  }
  // The file has an address, or on newer iPhones it can be an object. Those get a number, below zero.
  const media = big?.srcObject, known = window.cuedot ??= {numbers: new WeakMap(), last: 0};
  if (media && !known.numbers.has(media)) known.numbers.set(media, --known.last);
  const source = media ? known.numbers.get(media)
    : [...(big?.currentSrc ?? '')].reduce((sum, letter) => (sum * 31 + letter.charCodeAt(0)) >>> 0, 0);
  return JSON.stringify({
    host: location.hostname, path: location.pathname,
    videos: videos.length, big: !!big, plays: !!big && !big.paused, source,
  });
})()
''';

/// What the page answered.
class PageLook {
  PageLook(this.host, this.path, {this.videos = 0, this.big = false, this.plays = false, this.source = 0});

  factory PageLook.fromJson(String answer) {
    final json = jsonDecode(answer) as Map<String, Object?>;
    return PageLook(
      json['host'] as String,
      json['path'] as String,
      videos: json['videos'] as int,
      big: json['big'] as bool,
      plays: json['plays'] as bool,
      source: json['source'] as int,
    );
  }

  final String host, path;

  /// How many videos the page holds. Most of them are above or below the screen.
  final int videos;

  /// Whether one of them takes up a good part of the screen, whether it plays, and a number for the file it plays.
  final bool big, plays;
  final int source;

  static final _names = {
    Feed.reels: RegExp(r'^/(?:[\w.]+/)?reels?/([\w-]{5,})/?$'),
    Feed.shorts: RegExp(r'^/shorts/([\w-]{5,})/?$'),
  };

  /// The kind of video on the screen and its name, or null. Posts, stories and long videos do not count.
  (Feed, String)? get video {
    if (!big) return null;
    for (final feed in Feed.values) {
      final site = '${feed.host.toLowerCase()}.com';
      if (host != site && !host.endsWith('.$site')) continue;
      final name = _names[feed]!.firstMatch(path)?.group(1);
      if (name != null) return (feed, name);
      // The list of Reels can open before the first one has its name in the address.
      if (feed == Feed.reels && path == '/reels/') return (feed, '$source');
    }
    return null;
  }
}

/// Decides when a video counts: after [needed] on the screen, and only once.
class Watch {
  Watch(this.needed);
  final Duration needed;

  final _counted = <(Feed, String)>{};
  (Feed, String)? _video;
  bool _there = false;
  Duration _since = Duration.zero, _last = Duration.zero, _left = Duration.zero;

  /// A video that is gone for less than this never really left.
  static const _blink = Duration(milliseconds: 700);

  /// After a longer pause between two looks, the phone was asleep or another app was in front.
  static const _asleep = Duration(seconds: 2);

  /// Since when the video on the screen has been there, or null when there is nothing left to count.
  Duration? get since => _there && !_counted.contains(_video) ? _since : null;

  /// Takes in one look at the page. True when the video counts now.
  bool look((Feed, String)? video, Duration now) {
    final gap = now - _last;
    _last = now;
    if (video == null) {
      if (_there) _left = now;
      _there = false;
      return false;
    }
    if (video != _video || (_there ? gap > _asleep : now - _left > _blink)) _since = now;
    _video = video;
    _there = true;
    return now - _since >= needed && _counted.add(video);
  }
}
