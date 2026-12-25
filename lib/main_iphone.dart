/// The iPhone app. For now it is a small trial: it opens Instagram and YouTube inside Cuedot and counts.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'discs.dart';
import 'iphone/page.dart';
import 'iphone/pretend.dart';
import 'iphone/trial.dart';
import 'look.dart';
import 'model.dart';
import 'widgets.dart';

void main() => runApp(const TrialApp());

class TrialApp extends StatefulWidget {
  const TrialApp({super.key});

  @override
  State<TrialApp> createState() => _TrialAppState();
}

class _TrialAppState extends State<TrialApp> {
  final _trial = Trial();

  @override
  void dispose() {
    _trial.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cuedot',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Lexend'),
    home: StartScreen(_trial),
    builder: (context, child) => AnnotatedRegion(
      value: SystemUiOverlayStyle(statusBarBrightness: MediaQuery.platformBrightnessOf(context)),
      child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child!),
    ),
  );
}

class StartScreen extends StatelessWidget {
  const StartScreen(this.trial, {super.key});
  final Trial trial;

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return ListenableBuilder(
      listenable: trial,
      builder: (context, _) => Frame(
        content: (room) => [
          const Head('Cuedot', side: 'iPhone trial'),
          const SizedBox(height: 24),
          Row(
            children: [
              for (final feed in Feed.values) ...[
                if (feed != Feed.values.first) const SizedBox(width: 12),
                Expanded(child: _count(feed, look)),
              ],
            ],
          ),
          const SizedBox(height: 28),
          Text(
            'Open Instagram or YouTube here, not the real app. Log in there once, then watch a few Reels and Shorts. '
            'Each one counts after 3 seconds.',
            style: type(16, 24, color: look.text2),
          ),
          const SizedBox(height: 12),
          Text(
            'On Instagram, tap the small “Log in”. The big blue button wants the real app, so it does nothing here.',
            style: type(16, 24, color: look.text2),
          ),
          const SizedBox(height: 20),
          BigButton(
            'Open Instagram',
            () => _open(context, PageScreen('Instagram', 'https://www.instagram.com/', trial)),
          ),
          const SizedBox(height: 12),
          BigButton('Open YouTube', () => _open(context, PageScreen('YouTube', 'https://m.youtube.com/', trial))),
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            BigButton(
              'Open pretend Reels',
              () => _open(context, PageScreen('Pretend', pretendAddress, trial, html: pretendReels)),
              quiet: true,
            ),
          ],
        ],
        foot: BigButton('What Cuedot saw', () => _open(context, NotesScreen(trial.notes)), quiet: true),
      ),
    );
  }

  Widget _count(Feed feed, Look look) {
    final count = trial.counts[feed]!, limit = trial.limits[feed]!;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (_, box) => Semantics(
              label: '$count ${feed.label} today',
              child: Disc(count, dot: dotRadius(count, limit, box.maxWidth / 2), over: count > limit),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Text(feed.label, style: type(17, 24, weight: medium, color: look.text)),
        ),
      ],
    );
  }
}

/// The notes help me find out why something did not count. The user sends them, the app cannot.
class NotesScreen extends StatelessWidget {
  const NotesScreen(this.notes, {super.key});
  final Notes notes;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Frame(
      back: true,
      content: (_) => [
        const Head('What Cuedot saw'),
        const SizedBox(height: 12),
        Text(
          'If something did not count, copy this and send it. It has no names and no video titles.',
          style: type(16, 24, color: look.text2),
        ),
        const SizedBox(height: 16),
        BigButton('Copy', () => Clipboard.setData(ClipboardData(text: notes.lines.join('\n')))),
        const SizedBox(height: 20),
        for (final line in notes.lines.reversed.take(60)) Text(line, style: type(12, 18, color: look.text2)),
      ],
    );
  }
}
