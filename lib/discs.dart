import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'model.dart';

/// Its area follows the count, so half the limit also looks like half.
double dotRadius(int count, int limit, double radius) => radius * min(1.06, sqrt(count / limit));

/// Two circles that touch corner to corner, for Reels and Shorts. A bigger limit is a bigger circle.
/// They take [width] by [height], or less height when they would get too big.
({double height, Map<Feed, Rect> discs}) pairLayout(int reels, int shorts, double width, double height) {
  const gap = 8.0;
  // The biggest circles for which both still fit. Follows from the distance between the middles of the two.
  final a = height + gap + width;
  final both = min(2 * (a - sqrt(a * a - height * height + gap * gap - width * width)), width * 1.29);
  final share = (sqrt(reels) / (sqrt(reels) + sqrt(shorts))).clamp(.36, .64);
  final d1 = both * share, d2 = both - d1;
  final aside = width - both / 2, apart = both / 2 + gap;
  final down = sqrt(max(0, apart * apart - aside * aside));
  return (
    height: both / 2 + down,
    discs: {
      Feed.reels: Rect.fromLTWH(0, 0, d1, d1),
      Feed.shorts: Rect.fromLTWH(width - d2, d1 / 2 + down - d2 / 2, d2, d2),
    },
  );
}

/// A dark circle with a number. The yellow [dot] grows in it, and where it is, the number is black.
class Disc extends StatelessWidget {
  const Disc(this.number, {super.key, this.dot = 0, this.over = false});
  final int number;

  /// The radius of the yellow part.
  final double dot;

  /// Then the yellow covers everything and the edge is black.
  final bool over;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DiscPainter(number, dot, over, Look.of(context)));
}

class _DiscPainter extends CustomPainter {
  _DiscPainter(this.number, this.dot, this.over, this.look);
  final int number;
  final double dot;
  final bool over;
  final Look look;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final radius = size.width / 2;
    void write(Color color) {
      final letters = size.width * (number < 100 ? .43 : number < 1000 ? .33 : .25);
      final painter = TextPainter(
        text: TextSpan(text: '$number', style: type(letters, letters, weight: medium, spacing: -.05, color: color)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, middle - Offset(painter.width / 2 - letters * .005, painter.height / 2 + letters * .025));
      painter.dispose();
    }

    canvas.drawCircle(middle, radius, Paint()..color = look.well);
    write(Look.light);
    if (dot > 0) {
      canvas.drawCircle(middle, dot, Paint()..color = Look.dot);
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: middle, radius: dot)));
      write(Look.black);
      canvas.restore();
    }
    canvas.drawCircle(
      middle,
      radius - 1,
      Paint()
        ..color = over ? Look.black : look.ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_DiscPainter old) =>
      old.number != number || old.dot != dot || old.over != over || old.look != look;
}
