import 'dart:io';

import 'package:cuedot/main.dart';
import 'package:cuedot/model.dart';
import 'package:cuedot/store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the part of the app that is written in Kotlin.
class FakeStore implements Store {
  FakeStore(this.state);
  Snapshot state;
  final List<String> calls = [];
  late VoidCallback switched;

  @override
  Future<Snapshot> load() async => state;
  @override
  Future<void> set(Setting setting, int value) async => calls.add('${setting.name} $value');
  @override
  Future<void> ready() async {
    calls.add('ready');
    state = snapshot(ready: true, overlay: state.overlay, usage: state.usage);
  }

  @override
  Future<void> shown() async => calls.add('shown');
  @override
  Future<void> openOverlay() async => calls.add('openOverlay');
  @override
  Future<void> openUsage() async => calls.add('openUsage');

  @override
  Future<void> openAppInfo() async => calls.add('openAppInfo');
  @override
  void whenSwitched(VoidCallback then) => switched = then;
}

const defaults = Settings({
  Setting.reels: 50,
  Setting.shorts: 30,
  Setting.seconds: 3,
  Setting.gap: 5,
  Setting.breakMinutes: 30,
});

Snapshot snapshot({
  Settings settings = defaults,
  List<Day> days = const [],
  bool on = true,
  bool? overlay,
  bool? usage,
  bool ready = true,
  int warnings = 0,
  Duration breakLeft = Duration.zero,
  Map<Feed, int> shown = const {Feed.reels: 0, Feed.shorts: 0},
  bool fromFile = false,
  bool samsung = false,
}) => Snapshot(
  settings: settings,
  days: days,
  overlay: overlay ?? on,
  usage: usage ?? on,
  ready: ready,
  warnings: warnings,
  breakLeft: breakLeft,
  shown: shown,
  fromFile: fromFile,
  samsung: samsung,
);

/// Sixty days of made up numbers, today included.
List<Day> someDays({int reels = 34, int shorts = 12}) {
  final today = dayOf(DateTime.now());
  return [
    for (var back = 60; back > 0; back--)
      Day(
        today.subtract(Duration(days: back)),
        reels: 38 + back * 37 % 41,
        shorts: 12 + back * 23 % 29,
        reelsMs: (38 + back * 37 % 41) * 34000,
        shortsMs: (12 + back * 23 % 29) * 31000,
        breaks: back % 6 == 0 ? 1 : 0,
      ),
    Day(today, reels: reels, shorts: shorts, reelsMs: reels * 34000, shortsMs: shorts * 31000),
  ];
}

/// Real letters, because the ones of the test tool have other sizes.
Future<void> loadLetters() async {
  final loader = FontLoader('Lexend');
  for (final name in ['Regular', 'Medium', 'SemiBold']) {
    loader.addFont(File('fonts/Lexend-$name.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await loader.load();
}

Future<FakeStore> start(WidgetTester tester, Snapshot state, {Size size = const Size(390, 844)}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = const FakeViewPadding(top: 36, bottom: 24)
    ..viewPadding = const FakeViewPadding(top: 36, bottom: 24);
  addTearDown(tester.view.reset);
  final store = FakeStore(state);
  await tester.pumpWidget(App(store));
  await tester.pump();
  return store;
}
