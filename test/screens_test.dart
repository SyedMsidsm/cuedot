import 'package:cuedot/main.dart';
import 'package:cuedot/model.dart';
import 'package:cuedot/screens/report.dart';
import 'package:cuedot/screens/setup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake.dart';

Finder says(String words) => find.textContaining(words, findRichText: true);

void main() {
  setUpAll(loadLetters);

  testWidgets('the setup ends on Today once both permissions are there', (tester) async {
    final store = await start(tester, snapshot(ready: false, on: false));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Set my limits'));
    await tester.pumpAndSettle();
    expect(find.text('How many a day?'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('More, Reels a day'));
    await tester.pump();
    expect(find.text('51 a day'), findsOneWidget);
    expect(store.calls, ['reels 51']);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('More, Break length'));
    await tester.pump();
    expect(store.calls.last, 'breakMinutes 40');

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(store.calls.last, 'ready');
    await tester.tap(find.text('Open settings'));
    expect(store.calls.last, 'openOverlay');

    // One is not enough. The button goes to the other one now.
    store.state = snapshot(overlay: true, usage: false);
    store.switched();
    await tester.pumpAndSettle();
    expect(find.byType(PermissionScreen), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    expect(store.calls.last, 'openUsage');

    store.state = snapshot();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(PermissionScreen), findsNothing);
    expect(find.byType(Tabs), findsOneWidget);
  });

  testWidgets('dragging a slider keeps only the last value', (tester) async {
    final store = await start(tester, snapshot());
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Break length'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('24'), findsOneWidget);
    expect(find.text('hours'), findsOneWidget);
    expect(store.calls.where((c) => c.startsWith('breakMinutes')), ['breakMinutes 1440']);
  });

  testWidgets('Today shows what is left and what is over', (tester) async {
    final store = await start(tester, snapshot(days: someDays(reels: 61, shorts: 12), warnings: 3));
    await tester.pumpAndSettle();
    expect(find.text('11 over'), findsOneWidget);
    expect(find.text('18 left'), findsOneWidget);
    expect(find.text('3 of 3'), findsOneWidget);
    expect(store.calls, contains('shown'));
  });

  testWidgets('Today finds today, also after a flight back over midnight', (tester) async {
    final days = someDays(reels: 34);
    await start(tester, snapshot(days: [...days, Day(days.last.date.add(const Duration(days: 1)), reels: 1)]));
    expect(find.text('16 left'), findsOneWidget);
  });

  testWidgets('without a permission, Today has a way to it', (tester) async {
    final store = await start(tester, snapshot(overlay: true, usage: false));
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(find.text('Turn on counting'), findsOneWidget);
    expect(find.text('Open app info'), findsNothing);
    await tester.tap(find.text('Usage access'));
    expect(store.calls.last, 'openUsage');

    store.state = snapshot();
    store.switched();
    await tester.pumpAndSettle();
    expect(find.text('Turn on counting'), findsNothing);
    expect(find.text('Turn on'), findsNothing);
  });

  testWidgets('Samsung phones get their own names for the two', (tester) async {
    await start(tester, snapshot(on: false, samsung: true));
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(find.text('Appear on top'), findsOneWidget);
    expect(find.text('Usage data access'), findsOneWidget);
  });

  testWidgets('a break locks the settings', (tester) async {
    final store = await start(tester, snapshot(days: someDays(reels: 66), breakLeft: const Duration(minutes: 20)));
    expect(says('Apps open at'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(says('Locked until'), findsOneWidget);
    await tester.tap(find.text('Break length'));
    await tester.tap(find.bySemanticsLabel('Less, Warnings every'));
    await tester.pumpAndSettle();
    expect(find.byType(BreakLengthScreen), findsNothing);
    expect(store.calls.where((c) => c.startsWith('gap')), isEmpty);

    store.state = snapshot(days: someDays(reels: 66));
    await tester.pump(const Duration(minutes: 21));
    await tester.pump();
    expect(says('Locked until'), findsNothing);
  });

  testWidgets('the report turns, switches and picks', (tester) async {
    await start(tester, snapshot(days: someDays()));
    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();
    final now = dayOf(DateTime.now());
    expect(find.text(Report.week([], now, 0).title), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Earlier'));
    await tester.pumpAndSettle();
    expect(find.text(Report.week([], now, 1).title), findsOneWidget);
    expect(says('the week before'), findsNWidgets(2));

    await tester.tap(find.bySemanticsLabel(RegExp('^Tuesday: ')));
    await tester.pumpAndSettle();
    expect(find.text('Tuesday'), findsNWidgets(2));

    await tester.tap(find.text('Minutes'));
    await tester.pumpAndSettle();
    expect(says('of Reels'), findsOneWidget);

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('${now.year}'), findsOneWidget);
    expect(find.text('Average a day'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^${months[now.month - 1]}: ')));
    await tester.pumpAndSettle();
    expect(says('a day'), findsNWidgets(2));
  });

  testWidgets('the back button goes to Today first', (tester) async {
    await start(tester, snapshot());
    await tester.tap(find.text('Report'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(ReportScreen), findsNothing);
  });

  // Anything that does not fit makes these fail.
  for (final (name, size, letters) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('a small phone with big letters', const Size(360, 640), 2.0),
    ('a normal phone', const Size(412, 915), 1.0),
    ('a tablet', const Size(753, 1205), 1.0),
    ('a tablet on its side', const Size(1205, 753), 1.3),
  ]) {
    for (final light in [false, true]) {
      testWidgets('every screen fits on $name, ${light ? 'light' : 'dark'}', (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = light ? Brightness.light : Brightness.dark
          ..textScaleFactorTestValue = letters;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final big = snapshot(
          settings: defaults.change(Setting.reels, 200).change(Setting.shorts, 1).change(Setting.gap, 20),
          days: someDays(reels: 1234, shorts: 128),
          warnings: 2,
          on: false,
          fromFile: true,
          samsung: true,
        );
        for (final state in [
          big,
          snapshot(settings: defaults.change(Setting.seconds, 10)),
          snapshot(days: someDays(reels: 66), breakLeft: const Duration(hours: 23)),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await start(tester, state, size: size);
          for (final tab in ['Today', 'Report', 'Settings']) {
            await tester.tap(find.text(tab).last);
            await tester.pumpAndSettle();
          }
        }
        for (final screen in const [
          LimitsScreen(setup: true),
          BreakLengthScreen(setup: true),
          PermissionScreen(setup: true),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await start(tester, big, size: size);
          open(tester.element(find.byType(Tabs)), screen);
          await tester.pumpAndSettle();
          expect(find.byWidget(screen), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
        await start(tester, snapshot(ready: false), size: size);
        await tester.pumpAndSettle();
        expect(find.text('Set my limits'), findsOneWidget);
      });
    }
  }
}
