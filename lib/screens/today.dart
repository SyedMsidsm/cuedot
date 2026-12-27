import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../discs.dart';
import '../look.dart';
import '../model.dart';
import '../store.dart';
import '../widgets.dart';
import 'setup.dart';

/// 21:44 or 9:44 PM, the way the phone shows it.
String clock(BuildContext context, DateTime time) => MaterialLocalizations.of(
  context,
).formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cuedot = Cuedot.of(context);
    final now = cuedot.now;
    final date = cuedot.date;
    final ends = cuedot.breakEnds;
    final Widget last;
    if (!now.on) {
      last = Line(
        'Counting is off',
        child: BigButton('Turn on', () => open(context, const PermissionScreen()), height: 40),
      );
    } else if (cuedot.today.reels + cuedot.today.shorts == 0 && ends == null) {
      last = Line('Counts after ${cuedot.settings[Setting.seconds]} seconds', value: 'Ready');
    } else {
      last = const Line('Counting', value: 'On');
    }
    return Frame(
      content: (room) => [
        Head('Today', side: '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}'),
        const SizedBox(height: 20),
        _Discs(room.width, max(250, room.height - 40 - 20 - 24 - 114)),
        const SizedBox(height: 24),
        const Spacer(),
        if (ends != null)
          Line('Break', value: 'Apps open at ${clock(context, ends)}', first: true)
        else
          Line('Warnings', first: true, child: _Tally(now.warnings)),
        last,
      ],
    );
  }
}

/// How full the day is. The dots grow from the counts that were on this screen last.
class _Discs extends StatefulWidget {
  const _Discs(this.width, this.height);
  final double width, height;

  @override
  State<_Discs> createState() => _DiscsState();
}

class _DiscsState extends State<_Discs> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cuedot = Cuedot.of(context);
    if (Feed.values.any((f) => cuedot.now.shown[f] != cuedot.today.count(f))) cuedot.store.shown();
  }

  @override
  Widget build(BuildContext context) {
    final cuedot = Cuedot.of(context);
    final settings = cuedot.settings;
    final pair = pairLayout(settings[Setting.reels], settings[Setting.shorts], widget.width, widget.height);
    return SizedBox(
      height: pair.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: cuedot.now.on ? 1 : .45,
              child: Stack(
                clipBehavior: Clip.none,
                children: [for (final feed in Feed.values) _disc(cuedot, feed, pair.discs[feed]!)],
              ),
            ),
          ),
          for (final feed in Feed.values) _words(cuedot, feed, pair.discs[feed]!),
        ],
      ),
    );
  }

  String _left(int count, int limit) => count > limit ? '${number(count - limit)} over' : '${limit - count} left';

  Widget _disc(Cuedot cuedot, Feed feed, Rect place) {
    final count = cuedot.today.count(feed);
    final limit = cuedot.settings[feed.limit];
    final radius = place.width / 2;
    return Positioned.fromRect(
      rect: place,
      child: Semantics(
        label: '$count of $limit ${feed.label}, ${_left(count, limit)}',
        child: TweenAnimationBuilder(
          tween: Tween(
            begin: dotRadius(cuedot.now.shown[feed]!, limit, radius),
            end: dotRadius(count, limit, radius),
          ),
          duration: motion(context, slow),
          curve: easeOut,
          builder: (_, dot, _) => Disc(count, dot: dot, over: count > limit),
        ),
      ),
    );
  }

  /// The words sit in the corner next to the circle, as close as their height allows.
  Widget _words(Cuedot cuedot, Feed feed, Rect place) {
    final look = Look.of(context);
    final radius = place.width / 2;
    final deep = 54 * MediaQuery.textScalerOf(context).scale(1);
    final aside = radius + sqrt(max(0, radius * radius - (radius - deep) * (radius - deep))) + 14;
    final reels = feed == Feed.reels;
    return Positioned(
      left: reels ? aside : 0,
      right: reels ? 0 : aside,
      top: reels ? 2 : null,
      bottom: reels ? null : 2,
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: reels ? Alignment.topLeft : Alignment.bottomRight,
          child: Column(
            crossAxisAlignment: reels ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Text(feed.label, style: type(17, 24, weight: medium, color: look.text)),
              Text(
                _left(cuedot.today.count(feed), cuedot.settings[feed.limit]),
                style: type(17, 24, color: look.text2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three dots that get bigger, one for each warning, and the same in words.
class _Tally extends StatelessWidget {
  const _Tally(this.warnings);
  final int warnings;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final light = look.background.computeLuminance() > .5;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, size) in [10.0, 14.0, 18.0].indexed)
          Container(
            width: size,
            height: size,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < warnings ? Look.dot : null,
              border: Border.all(color: i < warnings && !light ? Look.dot : look.ring, width: 2),
            ),
          ),
        Text('$warnings of 3', style: type(16, 24, color: look.text2)),
      ],
    );
  }
}
