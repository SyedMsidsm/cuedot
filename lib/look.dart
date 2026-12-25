import 'package:material_ui/material_ui.dart';

/// Colours, type and movement. The numbers come from design/design.md.
class Look {
  const Look._({
    required this.background,
    required this.raised,
    required this.track,
    required this.line,
    required this.text,
    required this.onText,
    required this.text2,
    required this.text3,
    required this.well,
    required this.ring,
    required this.panel,
  });

  final Color background, raised, track, line, text, text2, text3, well, ring, panel;

  /// Letters on something that has the colour of [text], like the main button.
  final Color onText;

  /// Only for "watched", "over your limit" and "break". Always with black on it.
  static const dot = Color(0xFFFFC21A);
  static const black = Color(0xFF000000);

  /// On the chart and in the circles, which are dark in both themes.
  static const light = Color(0xFFF4F4F2);
  static const light2 = Color(0xFFBCBEC1);
  static const bar = Color(0xFF8D9095);

  static const _dark = Look._(
    background: Color(0xFF212325),
    raised: Color(0xFF2C2F32),
    track: Color(0xFF3A3D41),
    line: Color(0x1AF4F4F2),
    text: Color(0xFFF4F4F2),
    onText: Color(0xFF1B1C1E),
    text2: Color(0xFFBCBEC1),
    text3: Color(0xFF999CA0),
    well: Color(0xFF0E0F10),
    ring: Color(0xFF63676C),
    panel: Color(0xFF151618),
  );
  static const _light = Look._(
    background: Color(0xFFE9EAEC),
    raised: Color(0xFFFFFFFF),
    track: Color(0xFFD6D8DB),
    line: Color(0x211B1C1E),
    text: Color(0xFF1B1C1E),
    onText: Color(0xFFF4F4F2),
    text2: Color(0xFF4A4D51),
    text3: Color(0xFF5F6266),
    well: Color(0xFF1B1C1E),
    ring: Color(0xFF1B1C1E),
    panel: Color(0xFF1B1C1E),
  );

  /// Follows the phone.
  static Look of(BuildContext context) =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark ? _dark : _light;
}

const quick = Duration(milliseconds: 140);
const normal = Duration(milliseconds: 240);
const slow = Duration(milliseconds: 480);
const easeOut = Cubic(.23, 1, .32, 1);
const easeInOut = Cubic(.77, 0, .175, 1);

/// No time at all when the phone is set to less motion.
Duration motion(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

const medium = FontWeight.w500;

/// Lexend, with the size and the line height the design gives. [spacing] is a part of the size.
TextStyle type(double size, double line, {FontWeight weight = FontWeight.w400, double spacing = 0, Color? color}) => TextStyle(
  fontFamily: 'Lexend',
  fontSize: size,
  height: line / size,
  leadingDistribution: TextLeadingDistribution.even,
  fontWeight: weight,
  letterSpacing: spacing * size,
  color: color,
);
