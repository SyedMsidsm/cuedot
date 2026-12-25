import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../look.dart';

/// The number, the dot that grows with it, and an arc for the seconds until a video counts.
/// On Android the same thing is drawn by Counter.kt.
class Counter extends StatefulWidget {
  const Counter({
    super.key,
    required this.count,
    required this.limit,
    required this.words,
    required this.since,
    required this.needed,
    required this.clock,
  });

  final int count, limit;

  /// What a screen reader says, for example "12 of 50 Reels".
  final String words;

  /// When the video came up, measured on [clock]. Null when there is nothing to count.
  final Duration? since;
  final Duration needed;
  final Stopwatch clock;

  static const size = 56.0;

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> with TickerProviderStateMixin {
  static const _letGo = Duration(milliseconds: 160);

  late final _roll = AnimationController(vsync: this, value: 1);
  late final _dot = AnimationController(vsync: this, value: _goal);
  late final _arc = AnimationController(vsync: this);
  late final _ink = AnimationController(vsync: this, value: 1);
  late int _before = widget.count;

  /// How far the dot reaches, as a part of the counter. Its area follows the count.
  double get _goal => min(1, sqrt(widget.count / widget.limit));

  @override
  void initState() {
    super.initState();
    _seconds();
  }

  @override
  void didUpdateWidget(Counter old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count || widget.limit != old.limit) {
      _before = old.count;
      _roll.value = 0;
      _roll.animateTo(1, duration: motion(context, normal), curve: easeOut);
      _dot.animateTo(_goal, duration: motion(context, slow), curve: easeOut);
    }
    if (widget.since != old.since) _seconds();
  }

  /// Runs the arc from the moment the video came up. Without a video it goes back, or fades when the video counted.
  void _seconds() {
    if (widget.since case final since?) {
      _ink.value = 1;
      _arc.value = (widget.clock.elapsed - since).inMilliseconds / widget.needed.inMilliseconds;
      _arc.animateTo(1, duration: widget.needed * (1 - _arc.value));
    } else if (_arc.value > .9) {
      _arc.value = 1;
      _ink.animateTo(0, duration: _letGo);
    } else {
      _arc.animateBack(0, duration: _letGo, curve: easeOut);
    }
  }

  @override
  void dispose() {
    for (final one in [_roll, _dot, _arc, _ink]) {
      one.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.words,
    child: CustomPaint(size: const Size.square(Counter.size), painter: _CounterPainter(this)),
  );
}

class _CounterPainter extends CustomPainter {
  _CounterPainter(this.of) : super(repaint: Listenable.merge([of._roll, of._dot, of._arc, of._ink]));
  final _CounterState of;

  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Counter.size / 2;
    final middle = size.center(Offset.zero);
    final full = of.widget.count >= of.widget.limit;
    canvas.drawCircle(
      middle + const Offset(0, 1.5),
      radius,
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(middle, radius, Paint()..color = const Color(0xFF0E0F10));
    _number(canvas, middle, _white);
    final dot = Rect.fromCircle(center: middle, radius: radius * of._dot.value);
    canvas.save();
    canvas.clipPath(Path()..addOval(dot));
    canvas.drawOval(dot, Paint()..color = Look.dot);
    _number(canvas, middle, Look.black);
    canvas.restore();

    final line = Paint()..style = PaintingStyle.stroke;
    if (!full) canvas.drawCircle(middle, 27, line..color = const Color(0x4DFFFFFF)..strokeWidth = 2);
    if (of._arc.value > 0) {
      line
        ..color = (full ? Look.black : _white).withValues(alpha: of._ink.value)
        ..strokeWidth = 3;
      canvas.drawArc(Rect.fromCircle(center: middle, radius: 26.5), -pi / 2, 2 * pi * of._arc.value, false, line);
    }
  }

  /// The old number rolls out at the top while the new one comes in from below.
  void _number(Canvas canvas, Offset middle, Color color) {
    const half = 13.0;
    final rolled = of._roll.value;
    canvas.save();
    canvas.clipRect(Rect.fromCenter(center: middle, width: Counter.size, height: 2 * half));
    if (rolled < 1) _one(canvas, of._before, middle.translate(0, -2.2 * half * rolled), color);
    _one(canvas, of.widget.count, middle.translate(0, 2.2 * half * (1 - rolled)), color);
    canvas.restore();
  }

  void _one(Canvas canvas, int number, Offset middle, Color color) {
    final letters = number < 100 ? 21.0 : number < 1000 ? 17.0 : 13.0;
    final painter = TextPainter(
      text: TextSpan(
        text: '$number',
        style: type(letters, letters, weight: FontWeight.w600, spacing: -.03, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, middle - Offset(painter.width / 2, painter.height / 2 + letters * .02));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_CounterPainter old) => true;
}

/// Keeps the counter at one side of the page. It can be dragged, and then it goes to the nearer side.
class Docked extends StatefulWidget {
  const Docked({super.key, required this.child});
  final Widget child;

  @override
  State<Docked> createState() => _DockedState();
}

class _DockedState extends State<Docked> {
  static const _edge = 12.0;

  bool _right = true;
  bool _held = false;

  /// Where it is while a finger holds it, and how far down it stays.
  Offset _at = Offset.zero;
  double _top = 104;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final space = box.biggest;
      // Clear of the buttons that the pages have at the top and at the bottom.
      final lowest = max(56.0, space.height - 206);
      final dock = Offset(_right ? space.width - Counter.size - _edge : _edge, _top.clamp(56.0, lowest));
      final place = _held ? _at : dock;
      return Stack(
        children: [
          AnimatedPositioned(
            duration: _held ? Duration.zero : motion(context, const Duration(milliseconds: 320)),
            curve: easeOut,
            left: place.dx,
            top: place.dy,
            child: GestureDetector(
              onPanStart: (_) => setState(() {
                _held = true;
                _at = dock;
              }),
              onPanUpdate: (finger) => setState(() => _at += finger.delta),
              onPanEnd: (_) => setState(() {
                _held = false;
                _right = _at.dx + Counter.size / 2 > space.width / 2;
                _top = _at.dy.clamp(56.0, lowest);
              }),
              child: widget.child,
            ),
          ),
        ],
      );
    },
  );
}
