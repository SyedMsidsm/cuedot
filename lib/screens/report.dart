import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../look.dart';
import '../model.dart';
import '../store.dart';
import '../widgets.dart';

/// A week by day, or a year by month. Reels go up, Shorts go down.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool _year = false;
  bool _minutes = false;

  /// How many weeks or years ago.
  int _back = 0;

  /// The bar that was tapped.
  int? _picked;

  Report _report(Cuedot cuedot, int back) =>
      _year ? Report.year(cuedot.now.days, cuedot.date, back) : Report.week(cuedot.now.days, cuedot.date, back);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final cuedot = Cuedot.of(context);
    final report = _report(cuedot, _back);
    return Frame(
      content: (room) => [
        const Head('Report'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Choice('Week', 'Year', _year, (year) => setState(() {
                _year = year;
                _back = 0;
                _picked = null;
              })),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Choice('Videos', 'Minutes', _minutes, (minutes) => setState(() => _minutes = minutes)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _panel(look, cuedot.settings, report, room.width),
        const SizedBox(height: 20),
        _facts(look, report, !_year && report.hasEarlier ? _report(cuedot, _back + 1) : null),
        const SizedBox(height: 20),
        _table(look, report),
      ],
    );
  }

  Widget _panel(Look look, Settings settings, Report report, double width) {
    final picked = _picked == null ? null : report.bars[_picked!];
    String say(num n) => _minutes ? span(n.toDouble()) : number(n);
    double of(Feed feed) => (picked?.value(feed, minutes: _minutes) ?? report.total(feed, minutes: _minutes)).roundToDouble();
    final reels = of(Feed.reels), shorts = of(Feed.shorts);
    final aDay = picked != null && _year ? ' a day' : '';
    void turn(int by) => setState(() {
      _back += by;
      _picked = null;
    });
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      decoration: BoxDecoration(color: look.panel, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(picked?.long ?? report.title, maxLines: 1, style: type(14, 20, color: Look.light2)),
              ),
              IconTap(LineIcon.back, 'Earlier', report.hasEarlier ? () => turn(1) : null, size: 20, plain: true, color: Look.light),
              Transform.translate(
                offset: const Offset(8, 0),
                child: IconTap(LineIcon.next, 'Later', _back > 0 ? () => turn(-1) : null, size: 20, plain: true, color: Look.light),
              ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: say(reels + shorts),
              style: type(34, 40, weight: medium, spacing: -.02, color: Look.light),
              children: [TextSpan(text: _minutes ? aDay : ' videos$aDay', style: type(17, 40, color: Look.light))],
            ),
          ),
          Text(
            _minutes ? '${say(reels)} of Reels, ${say(shorts)} of Shorts' : '${say(reels)} Reels, ${say(shorts)} Shorts',
            style: type(14, 20, color: Look.light2),
          ),
          const SizedBox(height: 14),
          _Chart(
            key: ValueKey(_year),
            report: report,
            settings: settings,
            minutes: _minutes,
            picked: _picked,
            width: width - 32,
            onPick: (i) => setState(() => _picked = _picked == i ? null : i),
          ),
        ],
      ),
    );
  }

  Widget _facts(Look look, Report report, Report? before) {
    Widget fact(String name, String value, String note) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: type(14, 20, color: look.text2)),
        Text(value, style: type(24, 32, weight: medium, spacing: -.01, color: look.text)),
        if (note.isNotEmpty) Text(note, style: type(13, 20, color: look.text3)),
      ],
    );
    final fullDays = report.minutes ~/ 1440;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 27,
            child: fact(
              'Time watched',
              span(report.minutes),
              before != null
                  ? '${span(before.minutes)} the week before'
                  : _year && fullDays > 0
                  ? some(fullDays, 'full day')
                  : '',
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 20,
            child: fact('Forced breaks', '${report.breaks}', before == null ? '' : '${before.breaks} the week before'),
          ),
        ],
      ),
    );
  }

  Widget _table(Look look, Report report) {
    TableRow row(List<String> cells, {bool head = false}) => TableRow(
      decoration: head ? null : BoxDecoration(border: Border(top: BorderSide(color: look.line))),
      children: [
        for (final (i, words) in cells.indexed)
          Padding(
            padding: head ? const EdgeInsets.only(bottom: 8) : const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              words,
              textAlign: i == 0 ? TextAlign.start : TextAlign.end,
              style: head ? type(13, 20, color: look.text3) : type(14, 20, color: look.text),
            ),
          ),
      ],
    );
    return Table(
      columnWidths: const {0: FlexColumnWidth(1.5), 1: FlexColumnWidth(), 2: FlexColumnWidth(), 3: FlexColumnWidth(1.3)},
      defaultVerticalAlignment: TableCellVerticalAlignment.bottom,
      children: [
        row(_year ? ['Average a day', 'Reels', 'Shorts', 'Time, total'] : ['Day', 'Reels', 'Shorts', 'Time'], head: true),
        for (final bar in report.bars.reversed)
          if (bar.days > 0)
            row([
              bar.long,
              number(bar.value(Feed.reels)),
              number(bar.value(Feed.shorts)),
              span(bar.total(Feed.reels, minutes: true) + bar.total(Feed.shorts, minutes: true)),
            ]),
      ],
    );
  }
}

/// Two buttons next to each other. One of them is always chosen.
class _Choice extends StatelessWidget {
  const _Choice(this.first, this.second, this.isSecond, this.onChange);
  final String first, second;
  final bool isSecond;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget half(String words, bool value) {
      final chosen = value == isSecond;
      return Expanded(
        child: Tap(
          onTap: () => onChange(value),
          selected: chosen,
          builder: (context, _) => Container(
            height: 44,
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: AnimatedContainer(
              duration: motion(context, quick),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: chosen ? look.text : look.text.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                words,
                maxLines: 1,
                style: type(14, 20, weight: chosen ? medium : FontWeight.w400, color: chosen ? look.onText : look.text2),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(color: look.raised, borderRadius: BorderRadius.circular(13)),
      child: Row(children: [half(first, false), half(second, true)]),
    );
  }
}

/// The room for Reels, for Shorts and for the names between them, and for the words on the right.
const _up = 140.0, _down = 80.0, _axis = 26.0, _side = 56.0;

class _Chart extends StatelessWidget {
  const _Chart({
    super.key,
    required this.report,
    required this.settings,
    required this.minutes,
    required this.picked,
    required this.width,
    required this.onPick,
  });
  final Report report;
  final Settings settings;
  final bool minutes;
  final int? picked;
  final double width;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final bars = report.bars;
    double highest(Feed feed) =>
        bars.fold(minutes ? 1.0 : settings[feed.limit].toDouble(), (n, b) => max(n, b.value(feed, minutes: minutes)));
    // Both sides have the same scale, so a Reel and a Short are equally tall.
    final scale = min(_up / highest(Feed.reels), _down / highest(Feed.shorts));
    final heights = _Heights({
      for (final f in Feed.values) f: [for (final b in bars) b.value(f, minutes: minutes) * scale],
    }, {
      for (final f in Feed.values) f: settings[f.limit] * scale,
    });
    final slot = (width - _side) / bars.length;
    String say(double n) => minutes ? span(n) : number(n);
    return SizedBox(
      height: _up + _axis + _down,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: TweenAnimationBuilder(
                tween: _HeightsTween(end: heights),
                duration: motion(context, normal),
                curve: easeOut,
                builder: (_, heights, _) => CustomPaint(
                  painter: _ChartPainter(
                    heights,
                    [for (final b in bars) b.short],
                    minutes ? null : settings,
                    picked,
                    slot,
                    Look.of(context).panel,
                    MediaQuery.textScalerOf(context),
                  ),
                ),
              ),
            ),
          ),
          for (final (i, bar) in bars.indexed)
            Positioned(
              left: slot * i,
              width: slot,
              top: 0,
              bottom: 0,
              child: Tap(
                onTap: () => onPick(i),
                selected: picked == i,
                corner: 6,
                label:
                    '${bar.long}: ${say(bar.value(Feed.reels, minutes: minutes))} Reels, '
                    '${say(bar.value(Feed.shorts, minutes: minutes))} Shorts',
                builder: (_, _) => const SizedBox.expand(),
              ),
            ),
        ],
      ),
    );
  }
}

/// How tall the bars and how far out the limits are, in pixels.
class _Heights {
  const _Heights(this.bars, this.limits);
  final Map<Feed, List<double>> bars;
  final Map<Feed, double> limits;
}

class _HeightsTween extends Tween<_Heights> {
  _HeightsTween({super.end});

  @override
  _Heights lerp(double t) => _Heights(
    {for (final f in Feed.values) f: [for (final (i, to) in end!.bars[f]!.indexed) lerpDouble(begin!.bars[f]![i], to, t)!]},
    {for (final f in Feed.values) f: lerpDouble(begin!.limits[f], end!.limits[f], t)!},
  );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.heights, this.names, this.limits, this.picked, this.slot, this.panel, this.scaler);
  final _Heights heights;
  final List<String> names;

  /// Null in minutes, because the limits are in videos.
  final Settings? limits;
  final int? picked;
  final double slot;
  final Color panel;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = slot * names.length;
    for (var i = 0; i < names.length; i++) {
      final faint = picked != null && picked != i;
      _bar(canvas, i, Feed.reels, faint);
      _bar(canvas, i, Feed.shorts, faint);
      final style = type(12, 16, weight: picked == i ? medium : FontWeight.w400, color: picked == i ? Look.light : Look.light2);
      _write(canvas, names[i], style, slot * (i + .5), _up + _axis / 2, center: true);
    }
    final name = type(13, 16, weight: medium, color: Look.light);
    _write(canvas, Feed.reels.label, name, plot + 6, _up - 7);
    _write(canvas, Feed.shorts.label, name, plot + 6, _up + _axis + 7);
    if (limits == null) return;
    for (final feed in Feed.values) {
      final up = feed == Feed.reels;
      final y = up ? _up - heights.limits[feed]! : _up + _axis + heights.limits[feed]!;
      final line = Paint()
        ..color = Look.light2
        ..strokeWidth = 1.5;
      for (var x = 0.0; x < plot; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(min(x + 4, plot), y), line);
      }
      // Clear of the names next to the axis, also when the limit is low.
      final words = up ? min(y, _up - 26) : max(y, _up + _axis + 26);
      _write(canvas, 'Limit ${limits![feed.limit]}', type(12, 16, color: Look.light2), plot + 6, words);
    }
  }

  void _write(Canvas canvas, String words, TextStyle style, double x, double y, {bool center = false}) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler.clamp(maxScaleFactor: 1.1),
    )..layout();
    painter.paint(canvas, Offset(center ? x - painter.width / 2 : x, y - painter.height / 2));
    painter.dispose();
  }

  /// Grey up to the limit, and yellow past it with a small gap in between.
  void _bar(Canvas canvas, int i, Feed feed, bool faint) {
    final up = feed == Feed.reels;
    final tall = heights.bars[feed]![i];
    if (tall <= 0) return;
    final edge = limits == null ? double.infinity : heights.limits[feed]!;
    final wide = names.length == 7 ? 20.0 : 12.0;
    void part(double from, double to, Color color, {required bool round}) {
      final corner = Radius.circular(round ? min(4, to - from) : 0);
      final box = up
          ? Rect.fromLTRB(-wide / 2, _up - to, wide / 2, _up - from)
          : Rect.fromLTRB(-wide / 2, _up + _axis + from, wide / 2, _up + _axis + to);
      canvas.drawRRect(
        up
            ? RRect.fromRectAndCorners(box, topLeft: corner, topRight: corner)
            : RRect.fromRectAndCorners(box, bottomLeft: corner, bottomRight: corner),
        Paint()..color = faint ? Color.lerp(panel, color, .38)! : color,
      );
    }

    canvas.save();
    canvas.translate(slot * (i + .5), 0);
    if (tall > edge) {
      part(0, edge, Look.bar, round: false);
      part(edge + 2, max(tall, edge + 5), Look.dot, round: true);
    } else {
      part(0, tall, Look.bar, round: true);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
