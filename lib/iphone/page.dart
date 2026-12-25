import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../look.dart';
import '../widgets.dart';
import 'counter.dart';
import 'trial.dart';
import 'watch.dart';

/// Apps leave out the last words of a browser's name. With them, pages give their normal version for the phone.
String browserName(String name) {
  if (name.contains('Safari/')) return name;
  final system = RegExp(r'OS (\d+)_(\d+)').firstMatch(name);
  final version = system == null ? '' : 'Version/${system[1]}.${system[2]} ';
  return '${name.replaceFirst('Mobile/', '${version}Mobile/')} Safari/604.1';
}

/// Buttons like "Open Instagram" lead out of Cuedot, straight into the real app or first to the App Store.
/// Returns where to, or null for a normal page.
String? leadsOut(String address) {
  final to = Uri.tryParse(address);
  if (!const {'https', 'http', 'about', 'blob', 'data'}.contains(to?.scheme)) return to?.scheme ?? 'nowhere';
  return const {'apps.apple.com', 'itunes.apple.com'}.contains(to?.host) ? 'the App Store' : null;
}

/// When a tap leads to another site, iOS first asks the apps on the phone. These sites belong to apps, so the last step
/// of a login would end in the real YouTube app. iOS does not ask when Cuedot opens the page itself.
bool belongsToApp(String? from, String to) {
  const sites = {
    'instagram.com', 'www.instagram.com', 'youtube.com', 'www.youtube.com', 'm.youtube.com', 'youtu.be', //
    'facebook.com', 'www.facebook.com', 'm.facebook.com',
  };
  final host = Uri.tryParse(to)?.host;
  return from != null && sites.contains(host) && Uri.tryParse(from)?.host != host;
}

/// Only in test builds: how YouTube's page takes the swipes, and what it asked for.
const _closer = r'''
(() => {
  const video = document.querySelector('video');
  if (!window.cuedotTouches) {
    performance.setResourceTimingBufferSize(3000);
    const seen = window.cuedotTouches = {touchstart: 0, touchmove: 0, touchend: 0, touchcancel: 0};
    for (const type in seen) addEventListener(type, () => { seen[type]++; }, {capture: true, passive: true});
  }
  const moved = (id) => {
    const one = document.getElementById(id);
    return one ? Math.round(new DOMMatrix(getComputedStyle(one).transform).m42) : '-';
  };
  const asked = performance.getEntriesByType('resource').filter((one) => /youtubei|videoplayback/.test(one.name) && !/log_event/.test(one.name)).slice(-3)
    .map((one) => new URL(one.name).pathname.split('/').pop() + ' ' + (one.responseStatus ?? '?') + ' ' + Math.round(one.duration));
  return [
    location.pathname.slice(-4), Object.values(window.cuedotTouches).join(' '), moved('carousel-items'), moved('carousel-player-slot'),
    video ? [video.readyState, video.networkState, video.error?.code ?? 0, Math.round(video.getBoundingClientRect().y)].join(' ') : 'no video',
    asked.join(', '), document.body.innerText.replace(/\s+/g, ' ').slice(0, 50),
  ].join(' | ');
})()
''';

/// Instagram or YouTube inside Cuedot, with the counter above the page.
class PageScreen extends StatefulWidget {
  const PageScreen(this.title, this.address, this.trial, {super.key, this.html});
  final String title, address;
  final Trial trial;

  /// Shows this instead of what is at [address].
  final String? html;

  @override
  State<PageScreen> createState() => _PageScreenState();
}

class _PageScreenState extends State<PageScreen> {
  final _web = WebKitWebViewController(
    WebKitWebViewControllerCreationParams(mediaTypesRequiringUserAction: const {}, allowsInlineMediaPlayback: true),
  );
  late final Widget _page = WebKitWebViewWidget(
    WebKitWebViewWidgetCreationParams(
      controller: _web,
      // The page gets every touch at once, so it scrolls like in Safari.
      gestureRecognizers: {Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new)},
      // Without this, some pages take no touches after the first one on iOS 26. Touches on the counter stay with it.
      uiKitGestureBlockingPolicy: .doNotBlockGesture,
    ),
  ).build(context);

  Timer? _looking;
  bool _asking = false;
  int _looks = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final guard = WebKitNavigationDelegate(const PlatformNavigationDelegateCreationParams());
    await guard.setOnNavigationRequest(_mayOpen);
    await guard.setOnWebResourceError(_error);
    await _web.setPlatformNavigationDelegate(guard);
    await _web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _web.setAllowsBackForwardNavigationGestures(true);
    await _web.setUserAgent(browserName(await _web.getUserAgent() ?? ''));
    await _load();
    if (mounted) _looking = Timer.periodic(const Duration(milliseconds: 250), (_) => _look());
  }

  Future<void> _load() {
    final html = widget.html;
    if (html != null) return _web.loadHtmlString(html, baseUrl: widget.address);
    return _web.loadRequest(LoadRequestParams(uri: Uri.parse(widget.address)));
  }

  /// Pages try to jump into the real app, and there nothing would count.
  Future<NavigationDecision> _mayOpen(NavigationRequest request) async {
    if (leadsOut(request.url) case final out?) {
      widget.trial.notes.add('stopped a jump to $out');
      return NavigationDecision.prevent;
    }
    if (request.isMainFrame && belongsToApp(await _web.currentUrl(), request.url)) {
      final to = Uri.parse(request.url);
      widget.trial.notes.add('kept ${Notes.site(to.host)} in Cuedot');
      Timer.run(() => _web.loadRequest(LoadRequestParams(uri: to)));
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  void _error(WebResourceError error) {
    widget.trial.notes.add('error ${error.errorCode}');
    if (error.errorType == WebResourceErrorType.webContentProcessTerminated) {
      _web.reload();
    } else if (error.isForMainFrame ?? false) {
      // Two codes only say that another page came first (-999), or that a jump was stopped (102).
      if (error.errorCode != -999 && error.errorCode != 102 && mounted) setState(() => _failed = true);
    }
  }

  Future<void> _look() async {
    if (_asking) return;
    _asking = true;
    try {
      final answer = await _web.runJavaScriptReturningResult(question);
      if (mounted) widget.trial.look(PageLook.fromJson('$answer'));
      if (kDebugMode && widget.title == 'YouTube' && _looks++ % 8 == 0) {
        widget.trial.notes.add('${await _web.runJavaScriptReturningResult(_closer)}');
      }
    } on Object catch (error) {
      // While a new page comes in, there is nobody to ask.
      widget.trial.notes.add('no answer, ${error.runtimeType}');
    } finally {
      _asking = false;
    }
  }

  @override
  void dispose() {
    _looking?.cancel();
    _web.loadRequest(LoadRequestParams(uri: Uri.parse('about:blank')));
    super.dispose();
  }

  void _close() {
    Navigator.pop(context);
    widget.trial.leave();
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Material(
      color: look.background,
      child: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  IconTap(LineIcon.back, 'Back to Cuedot', _close, size: 24, plain: true),
                  Expanded(
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: type(16, 24, weight: medium, color: look.text),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _page),
                  Positioned.fill(
                    child: ListenableBuilder(listenable: widget.trial, builder: (context, _) => _counter()),
                  ),
                  if (_failed) Positioned.fill(child: _retry(look)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Only there while a Reel or Short is on the screen.
  Widget _counter() {
    final trial = widget.trial;
    final feed = trial.feed;
    if (feed == null) return const SizedBox.shrink();
    final count = trial.counts[feed]!, limit = trial.limits[feed]!;
    return Docked(
      child: Counter(
        key: ValueKey(feed),
        count: count,
        limit: limit,
        words: '$count of $limit ${feed.label}',
        since: trial.since,
        needed: trial.watch.needed,
        clock: trial.clock,
      ),
    );
  }

  Widget _retry(Look look) => ColoredBox(
    color: look.background,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('The page did not load.\nIs your iPhone online?', textAlign: TextAlign.center, style: type(16, 24, color: look.text)),
          const SizedBox(height: 16),
          BigButton('Try again', () {
            setState(() => _failed = false);
            _load();
          }),
        ],
      ),
    ),
  );
}
