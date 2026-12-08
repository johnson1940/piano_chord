/// Chords on a piano keyboard.
///
/// * [chordInfo] gives a chord's notes: which keys, each note's name as
///   musicians spell it, and its part in the chord.
/// * [transposeChord] moves a chord up or down; [chordsForKeys] names the
///   chord some keys make.
/// * [PianoKeyboard] draws the keyboard with the chord's keys lit and named,
///   and can be played.
/// * [ChordNoteChips] lists the notes, as a key to the colours.
library;

export 'src/chord_notes.dart';
export 'src/note_chips.dart';
export 'src/piano_keyboard.dart' hide keyLabel;
export 'src/style.dart' show PianoKeyboardStyle, KeyColors;
