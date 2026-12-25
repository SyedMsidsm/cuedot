import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'look.dart';

/// Something to tap. [builder] knows whether a finger is on it.
class Tap extends StatefulWidget {
  const Tap({super.key, required this.onTap, required this.builder, this.label, this.selected, this.corner = 12});
  final VoidCallback? onTap;
  final Widget Function(BuildContext context, bool down) builder;

  /// What a screen reader says, when the words inside are not enough.
  final String? label;
  final bool? selected;
  final double corner;

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _down = false;
  bool _focus = false;

  void _press(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) {
    final tap = widget.onTap;
    return Semantics(
      container: true,
      button: true,
      enabled: tap != null,
      selected: widget.selected,
      label: widget.label,
      onTap: tap,
      excludeSemantics: widget.label != null,
      child: FocusableActionDetector(
        enabled: tap != null,
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => tap?.call())},
        onShowFocusHighlight: (focus) => setState(() => _focus = focus),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: tap,
          onTapDown: tap == null ? null : (_) => _press(true),
          onTapUp: tap == null ? null : (_) => _press(false),
          onTapCancel: tap == null ? null : () => _press(false),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: _focus ? Border.all(color: Look.of(context).text, width: 2) : null,
              borderRadius: BorderRadius.circular(widget.corner),
            ),
            child: widget.builder(context, _down),
          ),
        ),
      ),
    );
  }
}

/// The wide button. A [quiet] one is for the second choice.
class BigButton extends StatelessWidget {
  const BigButton(this.words, this.onTap, {super.key, this.quiet = false, this.height = 52});
  final String words;
  final VoidCallback onTap;
  final bool quiet;
  final double height;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final small = height < 52;
    final corner = small ? 12.0 : 16.0;
    return Tap(
      onTap: onTap,
      corner: corner,
      builder: (context, down) => AnimatedScale(
        scale: down ? .97 : 1,
        duration: motion(context, quick),
        curve: easeOut,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: small ? 16 : 20),
          decoration: BoxDecoration(color: quiet ? look.raised : look.text, borderRadius: BorderRadius.circular(corner)),
          child: Center(
            widthFactor: 1,
            child: Text(
              words,
              maxLines: 1,
              style: type(small ? 15 : 16, 24, weight: medium, color: quiet ? look.text : look.onText),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small square button with an icon.
class IconTap extends StatelessWidget {
  const IconTap(this.icon, this.label, this.onTap, {super.key, this.size = 22, this.plain = false, this.color});
  final LineIcon icon;
  final String label;
  final VoidCallback? onTap;
  final double size;

  /// Without a tile behind it.
  final bool plain;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Tap(
      onTap: onTap,
      label: label,
      builder: (context, down) => AnimatedScale(
        scale: down ? .94 : 1,
        duration: motion(context, quick),
        curve: easeOut,
        child: Opacity(
          opacity: onTap == null ? .35 : 1,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: plain ? null : BoxDecoration(color: look.raised, borderRadius: BorderRadius.circular(12)),
            child: IconView(icon, size: size, color: color ?? look.text),
          ),
        ),
      ),
    );
  }
}

/// 24 by 24, round lines of 2, and one solid dot where it fits. See ICONS.md.
enum LineIcon { today, report, settings, lock, plus, minus, back, next }

class IconView extends StatelessWidget {
  const IconView(this.icon, {super.key, this.size = 24, required this.color});
  final LineIcon icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _IconPainter(icon, color));
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color);
  final LineIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final solid = Paint()..color = color;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(List<double> p) {
      final path = Path()..moveTo(p[0], p[1]);
      for (var i = 2; i < p.length; i += 2) {
        path.lineTo(p[i], p[i + 1]);
      }
      canvas.drawPath(path, stroke);
    }

    void dot(double x, double y, double r) => canvas.drawCircle(Offset(x, y), r, solid);
    switch (icon) {
      case LineIcon.today:
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        dot(12, 12, 4);
      case LineIcon.report:
        line([4.5, 20, 4.5, 13]);
        line([12, 20, 12, 4]);
        line([19.5, 20, 19.5, 8.5]);
      case LineIcon.settings:
        line([3, 7, 8.25, 7]);
        line([19.75, 7, 21, 7]);
        line([3, 17, 4.25, 17]);
        line([15.75, 17, 21, 17]);
        dot(14, 7, 3.25);
        dot(10, 17, 3.25);
      case LineIcon.lock:
        canvas.drawPath(
          Path()
            ..moveTo(8, 10)
            ..lineTo(8, 7.5)
            ..arcToPoint(const Offset(16, 7.5), radius: const Radius.circular(4))
            ..lineTo(16, 10),
          stroke,
        );
        canvas.drawRRect(RRect.fromLTRBR(5, 10, 19, 21, const Radius.circular(4)), stroke);
        dot(12, 15.5, 1.75);
      case LineIcon.plus:
        line([12, 5, 12, 19]);
        line([5, 12, 19, 12]);
      case LineIcon.minus:
        line([5, 12, 19, 12]);
      case LineIcon.back:
        line([14.5, 5.5, 8, 12, 14.5, 18.5]);
      case LineIcon.next:
        line([9.5, 5.5, 16, 12, 9.5, 18.5]);
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon != icon || old.color != color;
}

/// One screen. It scrolls when the phone is too small for it. On a tablet the content stays narrow, in the middle.
class Frame extends StatelessWidget {
  const Frame({super.key, required this.content, this.foot, this.back = false});

  /// Gets the space there is for it.
  final List<Widget> Function(Size room) content;

  /// Stays at the bottom, when there is space left.
  final Widget? foot;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return Material(
      color: Look.of(context).background,
      child: Padding(
        padding: EdgeInsets.only(top: safe.top),
        child: LayoutBuilder(
          builder: (context, box) {
            final top = back ? 64.0 : 16.0;
            final bottom = foot == null ? 24.0 : max(40, safe.bottom + 16).toDouble();
            final room = Size(min(box.maxWidth - 40, 520), box.maxHeight - top - bottom);
            return CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  // The height is measured before the layout. A Padding takes part in that, a SizedBox with a width does not.
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: (box.maxWidth - room.width) / 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (back)
                          Container(
                            height: top,
                            padding: const EdgeInsets.only(top: 12),
                            alignment: Alignment.topLeft,
                            transform: Matrix4.translationValues(-8, 0, 0),
                            child: IconTap(LineIcon.back, 'Back', () => Navigator.pop(context), size: 24, plain: true),
                          )
                        else
                          SizedBox(height: top),
                        ...content(room),
                        if (foot != null) ...[const Spacer(), const SizedBox(height: 24), foot!],
                        SizedBox(height: bottom),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Breaks the lines so that they are about equally long, and no single word is left on the last one.
class Balanced extends StatelessWidget {
  const Balanced(this.words, this.style, this.width, {super.key, this.align = TextAlign.start, this.header = false});
  final String words;
  final TextStyle style;
  final double width;
  final TextAlign align;

  /// Whether it is a title, for screen readers.
  final bool header;

  @override
  Widget build(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    );
    double tall(double width) => (painter..layout(maxWidth: width)).height;
    final height = tall(width);
    var low = width / 2, high = width;
    while (high - low > 1) {
      final middle = (low + high) / 2;
      tall(middle) > height ? low = middle : high = middle;
    }
    painter.dispose();
    return Semantics(
      header: header,
      child: Align(
        alignment: align == TextAlign.center ? Alignment.center : Alignment.centerLeft,
        child: SizedBox(width: min(high + 1, width), child: Text(words, style: style, textAlign: align)),
      ),
    );
  }
}

/// The title of a screen, with something small next to it.
class Head extends StatelessWidget {
  const Head(this.title, {super.key, this.side = ''});
  final String title, side;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: type(28, 40, weight: medium, spacing: -.015, color: look.text)),
        ),
        Expanded(
          child: Text(side, textAlign: TextAlign.end, maxLines: 1, style: type(15, 24, color: look.text2)),
        ),
      ],
    );
  }
}

/// A row with a line under it. The first one in a list also has a line above it. When the value does not fit next to the
/// label, it goes under it.
class Line extends StatelessWidget {
  const Line(this.label, {super.key, this.value = '', this.child, this.onTap, this.first = false, this.faint = false, this.arrow});
  final String label, value;

  /// Goes to the right of the value.
  final Widget? child;
  final VoidCallback? onTap;
  final bool first, faint;

  /// Whether an arrow shows that there is another screen behind it. Unless given, every row to tap has one.
  final bool? arrow;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget row(bool down) => Container(
      constraints: const BoxConstraints(minHeight: 57),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: down ? look.raised : null,
        border: Border(
          top: first ? BorderSide(color: look.line) : BorderSide.none,
          bottom: BorderSide(color: look.line),
        ),
      ),
      child: Opacity(
        opacity: faint ? .5 : 1,
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text(label, style: type(16, 24, color: look.text)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (value.isNotEmpty) Flexible(child: Text(value, style: type(16, 24, color: look.text2))),
                      if (value.isNotEmpty && child != null) const SizedBox(width: 8),
                      ?child,
                    ],
                  ),
                ],
              ),
            ),
            if (arrow ?? onTap != null) ...[const SizedBox(width: 8), IconView(LineIcon.next, size: 20, color: look.text2)],
          ],
        ),
      ),
    );
    return onTap == null ? row(false) : Tap(onTap: onTap, corner: 4, builder: (context, down) => row(down));
  }
}

/// A slider with a minus and a plus, for a value between [min] and [max].
class Dial extends StatelessWidget {
  const Dial({super.key, required this.label, required this.say, required this.value, required this.min, required this.max, required this.onChange});
  final String label;

  /// The value in words.
  final String say;
  final int value, min, max;

  /// While the slider moves, `done` is false.
  final void Function(int value, {required bool done}) onChange;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget step(LineIcon icon, String word, int by) {
      final to = value + by;
      return IconTap(icon, '$word, $label', to < min || to > max ? null : () => onChange(to, done: true));
    }

    return Row(
      children: [
        step(LineIcon.minus, 'Less', -1),
        const SizedBox(width: 2),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: look.text,
              inactiveTrackColor: look.track,
              thumbShape: _Thumb(look),
              trackShape: const RoundedRectSliderTrackShape(),
              tickMarkShape: SliderTickMarkShape.noTickMark,
              overlayShape: SliderComponentShape.noOverlay,
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: Semantics(
              label: label,
              child: Slider(
                value: value.toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max - min,
                semanticFormatterCallback: (_) => say,
                onChanged: (v) => onChange(v.round(), done: false),
                onChangeEnd: (v) => onChange(v.round(), done: true),
              ),
            ),
          ),
        ),
        const SizedBox(width: 2),
        step(LineIcon.plus, 'More', 1),
      ],
    );
  }
}

class _Thumb extends SliderComponentShape {
  const _Thumb(this.look);
  final Look look;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size.square(31);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    for (final (radius, color) in [(15.5, look.text), (14.0, look.background), (10.0, look.text)]) {
      context.canvas.drawCircle(center, radius, Paint()..color = color);
    }
  }
}
