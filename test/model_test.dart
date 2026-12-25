import 'package:cuedot/model.dart';
import 'package:flutter_test/flutter_test.dart';

Day day(int year, int month, int date, {int reels = 0, int shorts = 0, int minutes = 0, int breaks = 0}) =>
    Day(DateTime.utc(year, month, date), reels: reels, shorts: shorts, reelsMs: minutes * 60000, breaks: breaks);

void main() {
  // A Wednesday.
  final today = DateTime.utc(2026, 12, 16);

  test('a week goes from Monday to Sunday', () {
    final report = Report.week([day(2026, 12, 14, reels: 10), day(2026, 12, 16, reels: 30, shorts: 4)], today, 0);
    expect(report.title, '14 to 20 December');
    expect(report.bars.map((b) => b.short), ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']);
    expect(report.bars.map((b) => b.value(Feed.reels)), [10, 0, 30, 0, 0, 0, 0]);
    expect(report.total(Feed.reels), 40);
    expect(report.total(Feed.shorts), 4);
  });

  test('days in the future and before the first use have nothing to show', () {
    final report = Report.week([day(2026, 12, 15, reels: 10)], today, 0);
    expect(report.bars.map((b) => b.days), [0, 1, 1, 0, 0, 0, 0]);
  });

  test('earlier weeks', () {
    final days = [day(2026, 12, 6, reels: 7), day(2026, 12, 16, reels: 1)];
    expect(Report.week(days, today, 0).hasEarlier, isTrue);
    expect(Report.week(days, today, 1).total(Feed.reels), 0);
    final last = Report.week(days, today, 2);
    expect(last.title, '30 November to 6 December');
    expect(last.total(Feed.reels), 7);
    expect(last.hasEarlier, isFalse);
  });

  test('a week in another year says so', () {
    expect(Report.week([], DateTime.utc(2027, 1, 13), 1).title, '4 to 10 January');
    expect(Report.week([], DateTime.utc(2027, 1, 13), 2).title, '28 December to 3 January');
    expect(Report.week([], DateTime.utc(2027, 1, 13), 3).title, '21 to 27 December 2026');
  });

  test('a month is an average day, from the first use until today', () {
    final report = Report.year([
      day(2026, 11, 21, reels: 40),
      day(2026, 11, 30, reels: 60, breaks: 2),
      day(2026, 12, 1, reels: 32, shorts: 16, minutes: 90, breaks: 1),
    ], today, 0);
    final november = report.bars[10], december = report.bars[11];
    expect(november.days, 10);
    expect(november.value(Feed.reels), 10);
    expect(december.days, 16);
    expect(december.value(Feed.reels), 2);
    expect(december.value(Feed.shorts), 1);
    expect(december.total(Feed.reels, minutes: true), closeTo(90, .001));
    expect(report.total(Feed.reels), closeTo(132, .001));
    expect(report.minutes, closeTo(90, .001));
    expect(report.breaks, 3);
    expect(report.bars.first.days, 0);
    expect(report.hasEarlier, isFalse);
  });

  test('years go back too', () {
    final days = [day(2025, 12, 31, reels: 5), day(2026, 12, 16, reels: 1)];
    expect(Report.year(days, today, 0).hasEarlier, isTrue);
    final before = Report.year(days, today, 1);
    expect(before.title, '2025');
    expect(before.total(Feed.reels), 5);
    expect(Report.year(days, today, 0).bars.first.days, 31);
  });

  test('nothing watched yet', () {
    final report = Report.year([], today, 0);
    expect(report.minutes, 0);
    expect(report.hasEarlier, isFalse);
  });

  test('numbers in words', () {
    expect(number(1234567), '1,234,567');
    expect(number(999), '999');
    expect(span(45), '45 min');
    expect(span(65), '1 h 5 min');
    expect(span(120), '2 h');
    expect(span(74000), '1,233 h');
    expect(some(1, 'video'), '1 video');
    expect(some(5, 'video'), '5 videos');
    expect(breakWords(30), (30, 'minutes'));
    expect(breakWords(60), (1, 'hour'));
    expect(breakWords(1440), (24, 'hours'));
  });
}
