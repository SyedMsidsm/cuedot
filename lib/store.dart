import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'model.dart';

/// Everything the phone's side knows, at one moment.
class Snapshot {
  const Snapshot({
    required this.settings,
    this.days = const [],
    this.overlay = false,
    this.usage = false,
    this.ready = false,
    this.warnings = 0,
    this.breakLeft = Duration.zero,
    this.shown = const {Feed.reels: 0, Feed.shorts: 0},
    this.samsung = false,
    this.fromFile = false,
  });

  final Settings settings;

  /// Oldest first. Days on which nothing was watched are not in it.
  final List<Day> days;

  /// Whether Cuedot may draw on top of other apps, and whether it may ask which app is in front.
  final bool overlay, usage;

  /// Whether Cuedot is counting. It needs both.
  bool get on => overlay && usage;

  /// Whether the setup is done.
  final bool ready;
  final int warnings;
  final Duration breakLeft;

  /// The counts the Today screen showed last.
  final Map<Feed, int> shown;

  /// Samsung phones call the two permissions something else.
  final bool samsung;

  /// Whether Cuedot was installed from a file. Then Android wants one more tap before it gives the permissions.
  final bool fromFile;

  Snapshot withSettings(Settings settings) => Snapshot(
    settings: settings,
    days: days,
    overlay: overlay,
    usage: usage,
    ready: ready,
    warnings: warnings,
    breakLeft: breakLeft,
    shown: shown,
    samsung: samsung,
    fromFile: fromFile,
  );
}

/// The way to the part of the app that counts.
abstract interface class Store {
  Future<Snapshot> load();

  /// Does nothing while a break is running.
  Future<void> set(Setting setting, int value);

  /// Marks the setup as done.
  Future<void> ready();

  /// Tells that the Today screen has shown the counts of now.
  Future<void> shown();
  Future<void> openOverlay();
  Future<void> openUsage();
  Future<void> openAppInfo();

  /// Calls [then] whenever the counting is switched on or off.
  void whenSwitched(VoidCallback then);
}

/// On Android the counting is done in Kotlin. See MainActivity.kt.
class AndroidStore implements Store {
  static const _phone = MethodChannel('cuedot');

  @override
  Future<Snapshot> load() async {
    final map = (await _phone.invokeMapMethod<String, Object?>('load'))!;
    final settings = map['settings']! as Map;
    final shown = map['shown']! as List;
    return Snapshot(
      settings: Settings({for (final s in Setting.values) s: settings[s.name] as int}),
      days: [
        for (final [String date, int reels, int shorts, int reelsMs, int shortsMs, int breaks] in map['days']! as List)
          Day(DateTime.parse('${date}T00:00Z'), reels: reels, shorts: shorts, reelsMs: reelsMs, shortsMs: shortsMs, breaks: breaks),
      ],
      overlay: map['overlay']! as bool,
      usage: map['usage']! as bool,
      ready: map['ready']! as bool,
      warnings: map['warnings']! as int,
      breakLeft: Duration(milliseconds: map['breakLeft']! as int),
      shown: {Feed.reels: shown[0] as int, Feed.shorts: shown[1] as int},
      samsung: map['maker'] == 'samsung',
      fromFile: map['fromFile']! as bool,
    );
  }

  @override
  Future<void> set(Setting setting, int value) => _phone.invokeMethod('set', {'name': setting.name, 'value': value});
  @override
  Future<void> ready() => _phone.invokeMethod('ready');
  @override
  Future<void> shown() => _phone.invokeMethod('shown');
  @override
  Future<void> openOverlay() => _phone.invokeMethod('openOverlay');
  @override
  Future<void> openUsage() => _phone.invokeMethod('openUsage');
  @override
  Future<void> openAppInfo() => _phone.invokeMethod('openAppInfo');
  @override
  void whenSwitched(VoidCallback then) => _phone.setMethodCallHandler((_) async => then());
}

/// Keeps the screens up to date. It asks the phone again when the app comes to the front, when the counting is switched
/// on or off, when a break ends, and at midnight.
class Cuedot extends ChangeNotifier with WidgetsBindingObserver {
  Cuedot(this.store) {
    WidgetsBinding.instance.addObserver(this);
    store.whenSwitched(load);
    load();
  }

  final Store store;
  Timer? _timer;
  Snapshot? _now;

  /// Null only until the first answer is there.
  Snapshot? get maybeNow => _now;
  Snapshot get now => _now!;
  Settings get settings => now.settings;
  DateTime? breakEnds;

  DateTime get date => dayOf(DateTime.now());

  /// Mostly the last day in the list. On a long flight west there can be a later one.
  Day get today => now.days.lastWhere((day) => day.date == date, orElse: () => Day(date));

  Future<void> load() async {
    final now = _now = await store.load();
    final time = DateTime.now();
    final midnight = DateTime(time.year, time.month, time.day + 1).difference(time);
    final onBreak = now.breakLeft > Duration.zero;
    breakEnds = onBreak ? time.add(now.breakLeft) : null;
    _timer?.cancel();
    _timer = Timer((onBreak && now.breakLeft < midnight ? now.breakLeft : midnight) + const Duration(milliseconds: 200), load);
    notifyListeners();
  }

  /// Shows a new value. While somebody drags a slider, only the last one is kept ([keep]).
  void set(Setting setting, int value, {bool keep = true}) {
    final fits = value.clamp(setting.min, setting.max);
    _now = now.withSettings(settings.change(setting, fits));
    notifyListeners();
    if (keep) store.set(setting, fits);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  static Cuedot of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CuedotScope>()!.notifier!;
}

class CuedotScope extends InheritedNotifier<Cuedot> {
  const CuedotScope({super.key, required Cuedot cuedot, required super.child}) : super(notifier: cuedot);
}
