import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'screens/report.dart';
import 'screens/settings.dart';
import 'screens/setup.dart';
import 'screens/today.dart';
import 'store.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([ownLicences[0]], await rootBundle.loadString('LICENSE'));
    yield LicenseEntryWithLineBreaks([ownLicences[1]], await rootBundle.loadString('fonts/OFL.txt'));
  });
  runApp(App(AndroidStore()));
}

class App extends StatefulWidget {
  const App(this.store, {super.key});
  final Store store;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final _cuedot = Cuedot(widget.store);

  @override
  void dispose() {
    _cuedot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CuedotScope(
    cuedot: _cuedot,
    child: MaterialApp(
      title: 'Cuedot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Lexend'),
      home: const _Home(),
      builder: (context, child) {
        final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        final icons = dark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion(
          value: SystemUiOverlayStyle(
            statusBarColor: const Color(0x00000000),
            statusBarIconBrightness: icons,
            systemNavigationBarColor: const Color(0x00000000),
            systemNavigationBarIconBrightness: icons,
            systemNavigationBarContrastEnforced: false,
          ),
          // The layout can take letters that are up to a third bigger.
          child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child!),
        );
      },
    ),
  );
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    final now = Cuedot.of(context).maybeNow;
    if (now == null) return ColoredBox(color: Look.of(context).background);
    return now.ready ? const Tabs() : const WelcomeScreen();
  }
}

/// The three main screens with the bar at the bottom.
class Tabs extends StatefulWidget {
  const Tabs({super.key});

  @override
  State<Tabs> createState() => _TabsState();
}

class _TabsState extends State<Tabs> {
  static const _tabs = [
    (LineIcon.today, 'Today', TodayScreen()),
    (LineIcon.report, 'Report', ReportScreen()),
    (LineIcon.settings, 'Settings', SettingsScreen()),
  ];
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return PopScope(
      canPop: _at == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _at = 0);
      },
      child: Material(
        color: look.background,
        child: Column(
          children: [
            Expanded(
              // The bar covers the space at the bottom, so the screens do not have to.
              child: MediaQuery.removePadding(context: context, removeBottom: true, child: _tabs[_at].$3),
            ),
            Container(
              alignment: Alignment.topCenter,
              height: 61 + MediaQuery.paddingOf(context).bottom.clamp(8, 100),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: look.line))),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Row(
                  children: [
                    for (final (i, (icon, name, _)) in _tabs.indexed)
                      Expanded(
                        child: Tap(
                          onTap: () => setState(() => _at = i),
                          selected: i == _at,
                          builder: (context, _) {
                            final color = i == _at ? look.text : look.text3;
                            return SizedBox(
                              height: 52,
                              child: Column(
                                children: [
                                  const SizedBox(height: 3),
                                  IconView(icon, color: color),
                                  const SizedBox(height: 3),
                                  Text(name, maxLines: 1, style: type(12, 16, weight: medium, color: color)),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
