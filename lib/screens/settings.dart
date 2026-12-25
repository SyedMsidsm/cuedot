import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../look.dart';
import '../model.dart';
import '../store.dart';
import '../widgets.dart';
import 'setup.dart';
import 'today.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final cuedot = Cuedot.of(context);
    final settings = cuedot.settings;
    final ends = cuedot.breakEnds;
    final locked = ends != null;
    final (n, unit) = breakWords(settings[Setting.breakMinutes]);

    Widget group(String name) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Semantics(header: true, child: Text(name, style: type(14, 20, color: look.text2))),
    );
    Widget link(String label, String value, Widget screen, {bool first = false}) => Line(
      label,
      value: value,
      first: first,
      faint: locked,
      onTap: locked ? null : () => open(context, screen),
    );
    Widget step(Setting setting, String label, String value, {bool first = false}) {
      Widget button(LineIcon icon, String word, int by) {
        final to = settings[setting] + by;
        final fits = to >= setting.min && to <= setting.max;
        return IconTap(icon, '$word, $label', locked || !fits ? null : () => cuedot.set(setting, to), size: 20);
      }

      return Line(
        label,
        first: first,
        faint: locked,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(LineIcon.minus, 'Less', -1),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 72),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(value, textAlign: TextAlign.center, style: type(16, 24, color: look.text)),
              ),
            ),
            button(LineIcon.plus, 'More', 1),
          ],
        ),
      );
    }

    return Frame(
      content: (_) => [
        const Head('Settings'),
        if (locked)
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: look.raised, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconView(LineIcon.lock, color: look.text),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Locked until ${clock(context, ends)}', style: type(15, 22, weight: medium, color: look.text)),
                      Text('You can change these after the break', style: type(15, 22, color: look.text2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        group('Limits'),
        link('Reels', '${settings[Setting.reels]} a day', const LimitsScreen(), first: true),
        link('Shorts', '${settings[Setting.shorts]} a day', const LimitsScreen()),
        link('Break length', '$n $unit', const BreakLengthScreen()),
        group('Counting'),
        step(Setting.seconds, 'Counts after', '${settings[Setting.seconds]} sec', first: true),
        step(Setting.gap, 'Warnings every', some(settings[Setting.gap], 'video')),
        Line('Android permission', value: cuedot.now.on ? 'On' : 'Off', onTap: () => open(context, const PermissionScreen())),
        group('About'),
        const Line('Your data', value: 'Stays on this phone', first: true),
        Line('Open source', value: 'MIT licence', onTap: () => open(context, const LicencesScreen())),
      ],
    );
  }
}

/// These come first in the list.
const ownLicences = ['Cuedot', 'Lexend (letters)'];

/// The licences of Cuedot, its letters and everything Flutter brings along.
class LicencesScreen extends StatefulWidget {
  const LicencesScreen({super.key});

  @override
  State<LicencesScreen> createState() => _LicencesScreenState();
}

class _LicencesScreenState extends State<LicencesScreen> {
  late final _all = () async {
    final own = <String, List<LicenseEntry>>{};
    final others = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final package in entry.packages) {
        ((ownLicences.contains(package) ? own : others)[package] ??= []).add(entry);
      }
    }
    return {...own, for (final name in others.keys.toList()..sort()) name: others[name]!};
  }();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _all,
    builder: (context, all) => Frame(
      back: true,
      content: (_) => [
        const Head('Licences'),
        const SizedBox(height: 16),
        for (final (i, MapEntry(key: name, value: texts)) in (all.data ?? {}).entries.indexed)
          Line(name, first: i == 0, onTap: () => open(context, _LicenceScreen(name, texts))),
      ],
    ),
  );
}

class _LicenceScreen extends StatelessWidget {
  const _LicenceScreen(this.name, this.texts);
  final String name;
  final List<LicenseEntry> texts;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Frame(
      back: true,
      content: (_) => [
        Head(name),
        for (final entry in texts) ...[
          const SizedBox(height: 16),
          for (final part in entry.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(part.text, style: type(14, 21, color: look.text2)),
            ),
        ],
      ],
    );
  }
}
