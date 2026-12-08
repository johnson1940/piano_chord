import 'package:material_ui/material_ui.dart';

import 'chord_notes.dart';

/// Colours and font of a [PianoKeyboard] (and of [ChordNoteChip]'s dots).
/// Anything left null has a default, from the app's [Theme] for the chord's
/// notes: its colours' hues, made bright enough to stand out on white and
/// black keys in a light or a dark theme.
@immutable
class PianoKeyboardStyle {
  /// The chord's root. Null: [ColorScheme.primary], made vivid.
  final Color? rootColor;

  /// The chord's other notes. Null: a light tint of [rootColor].
  final Color? toneColor;

  /// A slash chord's bass note. Null: [ColorScheme.tertiary], made vivid
  /// (another hue, if it is close to [rootColor]'s).
  final Color? bassColor;

  /// Null: white.
  final Color? whiteKeyColor;

  /// Null: a near-black.
  final Color? blackKeyColor;

  /// The front edge of the white keys. Null: a soft grey.
  final Color? borderColor;

  /// Note names on light keys. Names on dark ones are white. Null: a
  /// near-black.
  final Color? labelColor;

  /// The note names' font. Null: the font of the text around the keyboard.
  final String? labelFontFamily;

  /// The mark on a pressed key (see [PianoKeyboard.pressedKeys]) that is a
  /// note of the chord, or on any pressed key when no chord is shown. Null:
  /// a green.
  final Color? pressedColor;

  /// The mark on a pressed key that isn't a note of the chord. Null:
  /// [ColorScheme.error], made vivid.
  final Color? wrongColor;

  /// The case around the keys. Null: a near-black.
  final Color? frameColor;

  /// The strip of felt along the top of the keys. Null: a deep shade of
  /// [rootColor].
  final Color? feltColor;

  const PianoKeyboardStyle({
    this.rootColor,
    this.toneColor,
    this.bassColor,
    this.whiteKeyColor,
    this.blackKeyColor,
    this.borderColor,
    this.labelColor,
    this.labelFontFamily,
    this.pressedColor,
    this.wrongColor,
    this.frameColor,
    this.feltColor,
  });

  /// This style with the colours (or font) given changed. A colour left
  /// out stays as it is: to go back to the theme's, make a new style
  /// without it.
  PianoKeyboardStyle copyWith({
    Color? rootColor,
    Color? toneColor,
    Color? bassColor,
    Color? whiteKeyColor,
    Color? blackKeyColor,
    Color? borderColor,
    Color? labelColor,
    String? labelFontFamily,
    Color? pressedColor,
    Color? wrongColor,
    Color? frameColor,
    Color? feltColor,
  }) => PianoKeyboardStyle(
    rootColor: rootColor ?? this.rootColor,
    toneColor: toneColor ?? this.toneColor,
    bassColor: bassColor ?? this.bassColor,
    whiteKeyColor: whiteKeyColor ?? this.whiteKeyColor,
    blackKeyColor: blackKeyColor ?? this.blackKeyColor,
    borderColor: borderColor ?? this.borderColor,
    labelColor: labelColor ?? this.labelColor,
    labelFontFamily: labelFontFamily ?? this.labelFontFamily,
    pressedColor: pressedColor ?? this.pressedColor,
    wrongColor: wrongColor ?? this.wrongColor,
    frameColor: frameColor ?? this.frameColor,
    feltColor: feltColor ?? this.feltColor,
  );

  @override
  bool operator ==(Object other) =>
      other is PianoKeyboardStyle &&
      other.rootColor == rootColor &&
      other.toneColor == toneColor &&
      other.bassColor == bassColor &&
      other.whiteKeyColor == whiteKeyColor &&
      other.blackKeyColor == blackKeyColor &&
      other.borderColor == borderColor &&
      other.labelColor == labelColor &&
      other.labelFontFamily == labelFontFamily &&
      other.pressedColor == pressedColor &&
      other.wrongColor == wrongColor &&
      other.frameColor == frameColor &&
      other.feltColor == feltColor;

  @override
  int get hashCode => Object.hash(
    rootColor,
    toneColor,
    bassColor,
    whiteKeyColor,
    blackKeyColor,
    borderColor,
    labelColor,
    labelFontFamily,
    pressedColor,
    wrongColor,
    frameColor,
    feltColor,
  );

  /// Every colour worked out, with the theme for what this leaves out.
  KeyColors resolve(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final root = rootColor ?? _vivid(scheme.primary, 0.5);
    return (
      root: root,
      tone: toneColor ?? Color.lerp(root, const Color(0xFFFFFFFF), 0.58)!,
      bass: bassColor ?? _vivid(_apart(scheme.tertiary, root), 0.42),
      white: whiteKeyColor ?? const Color(0xFFFFFFFF),
      black: blackKeyColor ?? const Color(0xFF26222E),
      border: borderColor ?? const Color(0xFFBDB5A6),
      label: labelColor ?? const Color(0xFF26222E),
      pressed: pressedColor ?? const Color(0xFF1E9E5A),
      wrong: wrongColor ?? _vivid(scheme.error, 0.48),
      frame: frameColor ?? const Color(0xFF16141A),
      felt: feltColor ?? Color.lerp(root, const Color(0xFF000000), 0.35)!,
    );
  }
}

/// [c]'s hue, bright and at [lightness]: theme colours can be pale (in a
/// dark theme) or grey, and keys are white and black in any theme.
Color _vivid(Color c, double lightness) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withSaturation(hsl.saturation.clamp(0.6, 0.75))
      .withLightness(lightness)
      .toColor();
}

/// [c], or a hue well away from [other]'s if [c]'s is close to it.
Color _apart(Color c, Color other) {
  final a = HSLColor.fromColor(c), b = HSLColor.fromColor(other);
  final d = (a.hue - b.hue).abs() % 360;
  if ((d > 180 ? 360 - d : d) >= 45) return c;
  return a.withHue((b.hue + 150) % 360).toColor();
}

/// Whether names on [background] should be dark.
bool _isLight(Color background) => background.computeLuminance() > 0.3;

/// The colour of a note's name on a key of [background]: [KeyColors.label]
/// on light keys, white on dark ones.
Color labelOn(KeyColors colors, Color background) =>
    _isLight(background) ? colors.label : const Color(0xFFFFFFFF);

/// The colours a keyboard is drawn in.
typedef KeyColors = ({
  Color root,
  Color tone,
  Color bass,
  Color white,
  Color black,
  Color border,
  Color label,
  Color pressed,
  Color wrong,
  Color frame,
  Color felt,
});

/// The colour [note] is lit in.
Color noteColor(KeyColors colors, ChordNote note) => note.isBass
    ? colors.bass
    : note.isRoot
    ? colors.root
    : colors.tone;
