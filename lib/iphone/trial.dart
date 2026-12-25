import 'package:flutter/foundation.dart';

import '../model.dart';
import 'watch.dart';

/// What the iPhone trial knows. It forgets everything when the app is closed.
class Trial extends ChangeNotifier {
  final clock = Stopwatch()..start();
  final watch = Watch(const Duration(seconds: 3));
  final counts = {for (final feed in Feed.values) feed: 0};
  final limits = const {Feed.reels: 50, Feed.shorts: 30};
  final notes = Notes();

  /// The kind of video on the screen now, or null.
  Feed? feed;
  Duration? since;

  /// Takes in one look at the page.
  void look(PageLook page) {
    final counted = watch.look(page.video, clock.elapsed);
    notes.look(page);
    if (counted) {
      final feed = page.video!.$1;
      counts[feed] = counts[feed]! + 1;
      notes.add('counted, now ${counts[feed]} ${feed.label}');
    }
    if (!counted && page.video?.$1 == feed && watch.since == since) return;
    feed = page.video?.$1;
    since = watch.since;
    notifyListeners();
  }

  /// The page was closed.
  void leave() => look(PageLook('', '/'));
}

/// What happened on the pages, to find out why something did not count.
/// It holds no names, titles or addresses: only what kind of page it was, and numbers.
class Notes {
  final lines = <String>[];
  final _numbers = <Object, int>{};
  String _last = '';

  static const _sites = ['instagram.com', 'youtube.com', 'google.com'];
  static const _parts = {
    'reels', 'reel', 'p', 'stories', 'explore', 'direct', 'accounts', 'login', 'onetap', 'challenge', 'audio', //
    'shorts', 'watch', 'feed', 'results', 'signin', 'v3', 'identifier', 'pwd', 'rejected',
  };

  void add(String line) {
    if (line == _last) return;
    _last = line;
    final now = DateTime.now();
    lines.add('${[now.hour, now.minute, now.second].map((n) => '$n'.padLeft(2, '0')).join(':')} $line');
    if (lines.length > 400) lines.removeAt(0);
  }

  void look(PageLook page) {
    if (page.host.isEmpty) return add('no page');
    final video = page.video;
    add(
      [
        '${site(page.host)} ${shape(page.path)}',
        '${page.videos} videos',
        if (page.big) '${page.plays ? 'plays' : 'stands still'}, file ${_number(page.source)}',
        if (video != null) '${video.$1.label} ${_number(video)}',
      ].join(', '),
    );
  }

  /// Every video gets a number, the first one 1.
  int _number(Object video) => _numbers.putIfAbsent(video, () => _numbers.length + 1);

  static String site(String host) =>
      _sites.firstWhere((site) => host == site || host.endsWith('.$site'), orElse: () => 'another site');

  /// The address with a star for every part that could say who or what it was.
  static String shape(String path) =>
      path.split('/').map((part) => part.isEmpty || _parts.contains(part) ? part : '*').join('/');
}
