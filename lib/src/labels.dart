// Every word this package shows or says, in English, to be put in another
// language.

part of 'chord_notes.dart';

/// The words for chords, their notes and the keyboard: in English, as
/// [ChordInfo.name], [PianoKeyboard] and [ChordNoteChips] use them.
///
/// For another language, extend it, override what you need, and pass it to
/// the widgets (`labels:`) and call it for names:
///
/// ```dart
/// class FrenchLabels extends PianoChordLabels {
///   const FrenchLabels();
///
///   @override
///   String role(ChordRole role) => switch (role) {
///     ChordRole.root => 'fondamentale',
///     ChordRole.bass => 'basse',
///     _ => super.role(role),
///   };
/// }
///
/// PianoKeyboard(chord: 'Am7', labels: const FrenchLabels())
/// const FrenchLabels().chordName(chordInfo('Am7')!)
/// ```
class PianoChordLabels {
  const PianoChordLabels();

  /// A chord type, as in [supportedChordTypes], in words: "minor 7th" for
  /// "m7", "major" for "".
  String typeName(String type) => _types[type]?.$1 ?? type;

  /// [chord] in words: "A minor 7th", "G major, B in the bass".
  String chordName(ChordInfo chord) {
    final name = '${chord.root.name} ${typeName(chord.type)}';
    final bass = chord.bass;
    return bass == null ? name : '$name, ${bass.name} in the bass';
  }

  /// How [chord] is played: "Root position", "1st inversion",
  /// "2nd inversion, open"...
  String voicing(ChordInfo chord) {
    final which = switch (chord.inversion) {
      0 => 'Root position',
      1 => '1st inversion',
      2 => '2nd inversion',
      3 => '3rd inversion',
      final n => '${n}th inversion',
    };
    return chord.open ? '$which, open' : which;
  }

  /// A note's part in a chord, short, as on [ChordNoteChip]s: root, b3rd,
  /// 5th, bass.
  String role(ChordRole role) => role.label;

  /// A note's part in a chord, for screen readers: "root", "flat 3rd",
  /// "sharp 11th", "bass".
  String spokenRole(ChordRole role) {
    if (role == ChordRole.root) return 'root';
    if (role == ChordRole.bass) return 'bass';
    final step = switch (role.step) {
      2 => '2nd',
      3 => '3rd',
      final n => '${n}th',
    };
    return switch (role.alter) {
      -2 => 'double flat $step',
      -1 => 'flat $step',
      1 => 'sharp $step',
      _ => step,
    };
  }

  /// A note's name and octave, for screen readers: "E flat 4", "C sharp 3".
  String spokenNote(String name, int octave) {
    final accidental = switch (name.substring(1)) {
      'bb' => ' double flat',
      'b' => ' flat',
      '#' => ' sharp',
      '##' => ' double sharp',
      _ => '',
    };
    return '${name[0]}$accidental $octave';
  }

  /// What a screen reader says for the whole keyboard showing [chord] (or
  /// a chord it doesn't know, if null).
  String keyboard(ChordInfo? chord) => chord == null
      ? 'Piano keyboard'
      : '${chord.chord} on the piano: '
            '${chord.notes.map((n) => n.name).join(', ')}';

  /// What a screen reader says for key [key] (as in [ChordNote.key]):
  /// "E flat 4, flat 3rd" for a note of the chord, [note]; "C sharp 3" for
  /// a key that isn't.
  String key(int key, ChordNote? note) {
    if (note != null) {
      return '${spokenNote(note.name, note.octave)}, ${spokenRole(note.role)}';
    }
    final midi = firstKeyMidi + key;
    return spokenNote(_sharpNames[midi % 12], (midi / 12).floor() - 1);
  }
}
