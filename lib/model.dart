/// The numbers behind the screens. Nothing in here knows about Flutter or the phone.
library;

import 'dart:math';

/// Everything that can be set, with its smallest and biggest value. The Kotlin side uses the same names.
enum Setting {
  reels(1, 200),
  shorts(1, 200),
  seconds(1, 15),
  gap(1, 20),
  breakMinutes(1, 1440);

  const Setting(this.min, this.max);
  final int min;
  final int max;
}

class Settings {
  const Settings(this._values);
  final Map<Setting, int> _values;

  int operator [](Setting setting) => _values[setting]!;
  Settings change(Setting setting, int value) => Settings({..._values, setting: value});
}

/// The two kinds of video that count, the app each one plays in, and its limit.
enum Feed {
  reels('Reels', 'Instagram', Setting.reels),
  shorts('Shorts', 'YouTube', Setting.shorts);

  const Feed(this.label, this.host, this.limit);
  final String label;
  final String host;
  final Setting limit;
}

/// Midnight in UTC stands for a day. In local time some days have 23 or 25 hours, and then adding days goes wrong.
DateTime dayOf(DateTime time) => DateTime.utc(time.year, time.month, time.day);

class Day {
  const Day(this.date, {this.reels = 0, this.shorts = 0, this.reelsMs = 0, this.shortsMs = 0, this.breaks = 0});
  final DateTime date;
  final int reels, shorts, reelsMs, shortsMs, breaks;

  int count(Feed feed) => feed == Feed.reels ? reels : shorts;
  double minutes(Feed feed) => (feed == Feed.reels ? reelsMs : shortsMs) / 60000;
}

/// One bar in the report: a day, or an average day of a month.
class Bar {
  Bar(this.short, this.long, this.days, Iterable<Day> inside)
    : _videos = {for (final f in Feed.values) f: inside.fold(0.0, (n, d) => n + d.count(f)) / max(days, 1)},
      _minutes = {for (final f in Feed.values) f: inside.fold(0.0, (n, d) => n + d.minutes(f)) / max(days, 1)};

  final String short, long;

  /// How many days it stands for. Days in the future and before the first use do not count, so it can be 0.
  final int days;
  final Map<Feed, double> _videos, _minutes;

  /// For one day.
  double value(Feed feed, {bool minutes = false}) => (minutes ? _minutes : _videos)[feed]!;

  /// For all its days together.
  double total(Feed feed, {bool minutes = false}) => value(feed, minutes: minutes) * days;
}

class Report {
  Report._(List<Day> all, DateTime today, this.title, this.isWeek, List<(String, String, DateTime)> starts, DateTime end) {
    final first = all.isEmpty ? today : all.first.date;
    final tomorrow = today.add(const Duration(days: 1));
    List<Day> between(DateTime from, DateTime to) => [
      for (final d in all)
        if (!d.date.isBefore(from) && d.date.isBefore(to)) d,
    ];
    for (var i = 0; i < starts.length; i++) {
      final (short, long, from) = starts[i];
      final to = i + 1 < starts.length ? starts[i + 1].$3 : end;
      final days = (to.isBefore(tomorrow) ? to : tomorrow).difference(from.isAfter(first) ? from : first).inDays;
      bars.add(Bar(short, long, max(0, days), between(from, to)));
    }
    breaks = between(starts.first.$3, end).fold(0, (n, d) => n + d.breaks);
    hasEarlier = first.isBefore(starts.first.$3);
  }

  /// Monday to Sunday. [back] is how many weeks ago.
  factory Report.week(List<Day> all, DateTime today, int back) {
    final monday = today.subtract(Duration(days: today.weekday - 1 + 7 * back));
    final sunday = monday.add(const Duration(days: 6));
    final from = monday.month == sunday.month ? '${monday.day}' : '${monday.day} ${months[monday.month - 1]}';
    final year = sunday.year == today.year ? '' : ' ${sunday.year}';
    return Report._(all, today, '$from to ${sunday.day} ${months[sunday.month - 1]}$year', true, [
      for (var i = 0; i < 7; i++) (weekdays[i].substring(0, 3), weekdays[i], monday.add(Duration(days: i))),
    ], monday.add(const Duration(days: 7)));
  }

  /// January to December. [back] is how many years ago.
  factory Report.year(List<Day> all, DateTime today, int back) {
    final year = today.year - back;
    return Report._(all, today, '$year', false, [
      for (var i = 0; i < 12; i++) (months[i][0], months[i], DateTime.utc(year, i + 1)),
    ], DateTime.utc(year + 1));
  }

  final String title;
  final bool isWeek;
  final List<Bar> bars = [];
  late final int breaks;

  /// Whether there is anything before this week or year.
  late final bool hasEarlier;

  double total(Feed feed, {bool minutes = false}) => bars.fold(0, (n, b) => n + b.total(feed, minutes: minutes));
  double get minutes => total(Feed.reels, minutes: true) + total(Feed.shorts, minutes: true);
}

const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// 1234 becomes 1,234
String number(num n) => n.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// 45 min, 1 h 5 min, 120 h
String span(double minutes) {
  final all = minutes.round();
  final hours = all ~/ 60;
  if (hours == 0) return '$all min';
  if (hours > 99 || all % 60 == 0) return '${number(hours)} h';
  return '$hours h ${all % 60} min';
}

/// 1 video, 5 videos
String some(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

/// The lengths a break can have, in minutes.
const breakLengths = [5, 10, 15, 20, 25, 30, 40, 50, 60, 120, 180, 240, 360, 480, 720, 1440];

/// 30 minutes is (30, minutes) and 60 minutes is (1, hour).
(int, String) breakWords(int minutes) =>
    minutes < 60 ? (minutes, 'minutes') : (minutes ~/ 60, minutes == 60 ? 'hour' : 'hours');
