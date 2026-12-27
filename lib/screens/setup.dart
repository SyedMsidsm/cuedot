import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../discs.dart';
import '../look.dart';
import '../model.dart';
import '../store.dart';
import '../widgets.dart';

void open(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

/// The first screen ever. The dot tells the whole story once: three warnings, a break, and it is over.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final _story = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  /// The size of the dot, in times of its size in the logo. 40 of them cover any screen.
  late final _size = TweenSequence([
    for (final (from, to, time, curve) in [
      (1.0, 1.45, 11.0, easeOut),
      (1.45, 1.45, 6.0, easeOut),
      (1.45, 2.05, 11.0, easeOut),
      (2.05, 2.05, 6.0, easeOut),
      (2.05, 2.9, 11.0, easeOut),
      (2.9, 2.9, 6.0, easeOut),
      (2.9, 40.0, 19.0, easeInOut),
      (40.0, 40.0, 6.0, easeInOut),
      (40.0, 1.0, 24.0, easeInOut),
    ])
      TweenSequenceItem(tween: Tween(begin: from, end: to).chain(CurveTween(curve: curve)), weight: time),
  ]).animate(_story);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && _story.isDismissed) _story.forward();
  }

  @override
  void dispose() {
    _story.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Frame(
      content: (room) {
        final logo = (room.height - 440).clamp(110.0, 232.0);
        return [
          SizedBox(height: logo * .25),
          Align(
            alignment: Alignment.centerLeft,
            child: CustomPaint(size: Size.square(logo), painter: LogoPainter(look.text, _size)),
          ),
          const SizedBox(height: 24),
          const Spacer(),
          Balanced(
            'Count every Reel and Short you watch',
            type(40, 46, weight: medium, spacing: -.025, color: look.text),
            room.width,
            header: true,
          ),
          const SizedBox(height: 16),
          Text(
            'You set a limit. Go past it and you get 3\u00a0warnings. Then Instagram and YouTube close for a break.',
            style: type(17, 26, color: look.text2),
          ),
          const SizedBox(height: 8),
        ];
      },
      foot: BigButton('Set my limits', () => open(context, const LimitsScreen(setup: true))),
    );
  }
}

/// Logo A from design/logo, on a grid of 256.
class LogoPainter extends CustomPainter {
  LogoPainter(this.color, this.dot) : super(repaint: dot);
  final Color color;

  /// How big the dot is, in times of its normal size.
  final Animation<double> dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 256);
    final body = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(22, 91)
      ..arcToPoint(const Offset(182, 91), radius: const Radius.circular(80))
      ..lineTo(182, 139)
      ..arcToPoint(const Offset(181.64, 146.63), radius: const Radius.circular(80))
      ..arcToPoint(const Offset(134.89, 211.93), radius: const Radius.circular(56), clockwise: false)
      ..arcToPoint(const Offset(22, 139), radius: const Radius.circular(80))
      ..close()
      ..moveTo(66, 88)
      ..lineTo(66, 142)
      ..arcToPoint(const Offset(138, 142), radius: const Radius.circular(36), clockwise: false)
      ..lineTo(138, 88)
      ..arcToPoint(const Offset(66, 88), radius: const Radius.circular(36), clockwise: false)
      ..close();
    canvas.drawPath(body, Paint()..color = color);
    canvas.drawCircle(const Offset(190, 202), 43 * dot.value, Paint()..color = Look.dot);
  }

  @override
  bool shouldRepaint(LogoPainter old) => old.color != color || old.dot != dot;
}

/// The two daily limits.
class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key, this.setup = false});
  final bool setup;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final cuedot = Cuedot.of(context);
    final settings = cuedot.settings;
    return Frame(
      back: true,
      content: (room) {
        final height = (room.height - 370).clamp(200.0, room.width * .83);
        final pair = pairLayout(settings[Setting.reels], settings[Setting.shorts], room.width, height);
        return [
          Balanced(
            setup ? 'How many a day?' : 'Daily limits',
            type(30, 38, weight: medium, spacing: -.015, color: look.text),
            room.width,
            header: true,
          ),
          const SizedBox(height: 8),
          Balanced('The circle is your limit. It fills up as you watch.', type(16, 24, color: look.text2), room.width),
          const SizedBox(height: 16),
          ExcludeSemantics(
            child: SizedBox(
              height: pair.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final feed in Feed.values)
                    Positioned.fromRect(rect: pair.discs[feed]!, child: Disc(settings[feed.limit])),
                ],
              ),
            ),
          ),
          for (final feed in Feed.values) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Text(feed.label, style: type(17, 32, weight: medium, color: look.text))),
                Text('${settings[feed.limit]} a day', style: type(16, 32, color: look.text2)),
              ],
            ),
            const SizedBox(height: 4),
            Dial(
              label: '${feed.label} a day',
              say: '${settings[feed.limit]} a day',
              value: settings[feed.limit],
              min: feed.limit.min,
              max: feed.limit.max,
              onChange: (value, {required done}) => cuedot.set(feed.limit, value, keep: done),
            ),
          ],
        ];
      },
      foot: setup ? BigButton('Next', () => open(context, const BreakLengthScreen(setup: true))) : null,
    );
  }
}

class BreakLengthScreen extends StatelessWidget {
  const BreakLengthScreen({super.key, this.setup = false});
  final bool setup;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final cuedot = Cuedot.of(context);
    final minutes = cuedot.settings[Setting.breakMinutes];
    final at = breakLengths.indexOf(minutes);
    final (n, unit) = breakWords(minutes);
    return Frame(
      back: true,
      content: (room) {
        final most = min(300.0, room.height - 270).clamp(170.0, 300.0);
        final size = most * (.44 + .56 * at / (breakLengths.length - 1));
        return [
          Balanced(
            setup ? 'How long is a break?' : 'Break length',
            type(30, 38, weight: medium, spacing: -.015, color: look.text),
            room.width,
            header: true,
          ),
          const SizedBox(height: 8),
          Balanced(
            'After 3 warnings, Instagram and YouTube close for this long.',
            type(16, 24, color: look.text2),
            room.width,
          ),
          const SizedBox(height: 24),
          const Spacer(),
          ExcludeSemantics(
            child: SizedBox(
              height: most,
              child: Center(
                child: SizedBox.square(
                  dimension: size,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(color: Look.dot, shape: BoxShape.circle),
                    child: Padding(
                      padding: EdgeInsets.all(size * .16),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MediaQuery.withNoTextScaling(
                          child: Column(
                            children: [
                              Text('$n', style: type(64, 60, weight: medium, spacing: -.04, color: Look.black)),
                              Text(unit, style: type(18, 24, weight: medium, color: Look.black)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 36),
          Dial(
            label: 'Break length',
            say: '$n $unit',
            value: at,
            min: 0,
            max: breakLengths.length - 1,
            onChange: (value, {required done}) =>
                cuedot.set(Setting.breakMinutes, breakLengths[value], keep: done),
          ),
          const Spacer(),
        ];
      },
      foot: setup ? BigButton('Next', () => open(context, const PermissionScreen(setup: true))) : null,
    );
  }
}

/// Asks for the two Android permissions. It closes by itself when both are given.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key, this.setup = false});
  final bool setup;

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool? _wasOn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cuedot = Cuedot.of(context);
    final on = cuedot.now.on;
    if (_wasOn == null && widget.setup) {
      // From here on, the app opens with Today, which also says when a permission is missing.
      cuedot.store.ready().then((_) => cuedot.load());
    }
    if (_wasOn == false && on) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
      });
    }
    _wasOn = on;
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final cuedot = Cuedot.of(context);
    final now = cuedot.now;
    final steps = [
      (
        now.samsung ? 'Appear on top' : 'Display over other apps',
        'For the counter, the warnings and the break.',
        now.overlay,
        cuedot.store.openOverlay,
      ),
      (
        now.samsung ? 'Usage data access' : 'Usage access',
        'To know when Instagram or YouTube is open.',
        now.usage,
        cuedot.store.openUsage,
      ),
    ];
    final plain = type(15, 23, color: look.text2);
    return Frame(
      back: true,
      content: (room) => [
        Balanced(
          now.on ? 'Counting is on' : 'Turn on counting',
          type(30, 38, weight: medium, spacing: -.015, color: look.text),
          room.width,
          header: true,
        ),
        const SizedBox(height: 8),
        Balanced(
          now.on
              ? 'Cuedot has both permissions. You can take them away in the same place.'
              : 'Cuedot needs two Android permissions. Turn on both.',
          type(16, 24, color: look.text2),
          room.width,
        ),
        const SizedBox(height: 24),
        for (final (i, (name, why, done, openIt)) in steps.indexed)
          Tap(
            onTap: openIt,
            corner: 0,
            builder: (context, down) => Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: down ? look.raised : null,
                border: Border(
                  top: i == 0 ? BorderSide(color: look.line) : BorderSide.none,
                  bottom: BorderSide(color: look.line),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 32, child: Text('${i + 1}', style: type(16, 24, weight: medium, color: look.text))),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: type(16, 24, color: look.text)),
                        Text(why, style: plain),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(done ? 'On' : 'Off', style: type(16, 24, weight: medium, color: done ? look.text : look.text2)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        if (!now.on) ...[
          Text('Android shows a list. Choose Cuedot and turn the switch on.', style: plain),
          const SizedBox(height: 12),
        ],
        Text(
          'Cuedot does not read your screen or use the microphone. It notices when a new video starts playing and '
          'that you touched the screen, not where. Nothing leaves your phone.',
          style: plain,
        ),
        if (now.fromFile && !now.on) ...[
          const SizedBox(height: 20),
          Text(
            'Is the switch greyed out? Tap it once and close the message. Then open the app info, tap the three '
            'dots at the top and choose Allow restricted settings. After that, try again.',
            style: plain,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: BigButton('Open app info', cuedot.store.openAppInfo, quiet: true, height: 44),
          ),
        ],
      ],
      // The first one that is missing.
      foot: BigButton('Open settings', now.overlay && !now.usage ? cuedot.store.openUsage : cuedot.store.openOverlay),
    );
  }
}
