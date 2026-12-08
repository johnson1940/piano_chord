// Moving a chord to another root, and naming the chord a set of keys makes.

part of 'chord_notes.dart';

/// Roots as named in the key with fewer sharps or flats: the majors Db, Eb,
/// Ab and Bb; the minors C#, Eb, G# and Bb. F# for both, as most often
/// written.
const _majorRoots = [
  'C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B', //
];
const _minorRoots = [
  'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'G#', 'A', 'Bb', 'B', //
];
const _sharpNames = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
];
const _flatNames = [
  'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B', //
];

/// Whether a chord type (as in [_types]) is minor-sounding: m, m7, dim...
bool _isMinorType(String type) =>
    (type.startsWith('m') && !type.startsWith('maj')) || type.startsWith('dim');

/// The name of the note [pitch] (0 = C ... 11 = B) as the root of a [type]
/// chord: sharps if [sharps] is true, flats if false, else as usually
/// written.
String _rootName(int pitch, String type, {bool? sharps}) => switch (sharps) {
  true => _sharpNames[pitch],
  false => _flatNames[pitch],
  null => (_isMinorType(type) ? _minorRoots : _majorRoots)[pitch],
};

/// Whether [name] uses sharps (true), flats (false), or neither (null).
bool? _sharpness(String name) => name.contains('#')
    ? true
    : name.length > 1 && name.contains('b')
    ? false
    : null;

/// [chord] moved up [semitones] (down if negative), or null if it isn't a
/// chord [chordInfo] knows.
///
/// ```dart
/// transposeChord('Cm7/G', 2);  // 'Dm7/A'
/// transposeChord('D/F#', 2);   // 'E/G#'
/// transposeChord('C', 1);      // 'Db'
/// transposeChord('Am', 4);     // 'C#m'
/// transposeChord('C', 1, sharps: true); // 'C#'
/// ```
///
/// The chord type is kept as written (CΔ stays Δ), but for spaces and
/// brackets, which go: C7(b9) up a tone is D7b9. The new root is named as
/// musicians usually write it: Db and Ab for major chords, C# and G# for
/// minor ones. Pass [sharps] true or false to always use sharps or flats.
/// A slash chord's bass note keeps its place above the root: D/F# up a tone
/// is E/G#.
String? transposeChord(String chord, int semitones, {bool? sharps}) {
  final m = _chordPattern.firstMatch(_normalise(chord));
  if (m == null) return null;
  final written = m.group(3)!;
  final type = _typeKey(written);
  if (!_types.containsKey(type)) return null;

  final letter = _letters.indexOf(m.group(1)!);
  final root = _naturals[letter] + _alter(m.group(2)!);
  final newRoot = (root + semitones) % 12;
  final rootName = _rootName(newRoot, type, sharps: sharps);
  final result = '$rootName$written';
  if (m.group(4) == null) return result;

  // The bass note: the same number of letters and semitones above the root.
  final bassLetter = _letters.indexOf(m.group(4)!);
  final bass = _naturals[bassLetter] + _alter(m.group(5)!);
  final steps = (bassLetter - letter) % 7;
  final newLetter = (_letters.indexOf(rootName[0]) + steps) % 7;
  final target = (newRoot + bass - root) % 12;
  final alter = ((target - _naturals[newLetter] + 18) % 12) - 6;
  final bassName = alter.abs() <= 1
      ? '${_letters[newLetter]}${_accidental(alter)}'
      // A double sharp or flat: name it plainly instead.
      : _rootName(target, '', sharps: sharps ?? _sharpness(rootName));
  return '$result/$bassName';
}

/// The chords that [keys] make, most likely first: chord symbols that
/// [chordInfo] and [PianoKeyboard] take. Empty if they make no chord this
/// knows.
///
/// [keys] can be keys (as in [ChordNote.key]) or MIDI notes: only which
/// notes they are counts, in any octave, and which is lowest, which is the
/// bass.
///
/// ```dart
/// chordsForKeys([0, 4, 7]);      // ['C']
/// chordsForKeys([4, 7, 12]);     // ['C/E']
/// chordsForKeys([60, 64, 67, 69]); // ['C6', 'Am7/C']
/// chordsForKeys([57, 60, 64, 67]); // ['Am7', 'C6/A']
/// ```
///
/// Every note pressed must be in the chord, and every note of the chord
/// pressed, but for two things pianists do: the bass may be a note outside
/// the chord (C/D), and a 7th chord (or 9th, 11th, 13th) may leave out its
/// 5th: C, E and Bb make C7.
///
/// Chords with the lowest note as their root come first, then their
/// inversions, then chords missing their 5th, then chords over a bass note
/// of their own; common chords before rarer ones.
List<String> chordsForKeys(Iterable<int> keys) {
  final list = keys.toList();
  final pitches = {for (final k in list) k % 12};
  if (pitches.length < 2) return const [];
  final bass = list.reduce((a, b) => a < b ? a : b) % 12;

  final found = <(int, int, String)>[];
  for (final (index, MapEntry(key: type, value: (_, intervals)))
      in _types.entries.indexed) {
    for (final root in pitches) {
      final tones = {
        for (final (semitones, _) in intervals) (root + semitones) % 12,
      };
      final exact =
          tones.length == pitches.length && pitches.containsAll(tones);
      // Every note but the bass in the chord: a chord over a bass note.
      // Not a power chord: E5/C is no one's name for C, E and B.
      final overBass =
          !exact &&
          type != '5' &&
          !tones.contains(bass) &&
          tones.length == pitches.length - 1 &&
          pitches.containsAll(tones);
      // Every note of the chord but its 5th, which pianists often leave out.
      final fifth = (root + 7) % 12;
      final noFifth =
          !exact &&
          !overBass &&
          _canLoseFifth(intervals) &&
          !pitches.contains(fifth) &&
          tones.length - 1 == pitches.length &&
          tones.containsAll(pitches);
      if (!exact && !overBass && !noFifth) continue;

      final symbol = '${_rootName(root, type)}$type';
      final rank =
          (noFifth
              ? (bass == root ? 1500 : 3000)
              : (bass == root ? 0 : (exact ? 1000 : 2000))) +
          (_lessLikely.contains(type) ? 100 : 0) +
          index;
      found.add((
        rank,
        // Ties: by how far the root is above the bass (Cdim7/C, Ebdim7/C,
        // F#dim7/C...), whatever order the keys came in.
        (root - bass) % 12,
        bass == root ? symbol : '$symbol/${_bassName(symbol, bass)}',
      ));
    }
  }
  found.sort(
    (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
  );
  return [for (final (_, _, symbol) in found) symbol];
}

/// Whether a chord with [intervals] is still itself without its 5th: a
/// chord with a 3rd, a perfect 5th and a 7th (C7, Cmaj9, Cm13...). Without
/// the 5th, a triad or a 6th chord is another chord.
bool _canLoseFifth(List<_Interval> intervals) =>
    intervals.contains(_p5) &&
    intervals.any((i) => i.$2 == 3) &&
    intervals.any((i) => i.$2 == 7);

/// Note names few write after a slash: double sharps and flats (Bbb in
/// Cdim7), and B#, E#, Cb and Fb, which are white keys of other names.
final _oddBass = RegExp(r'bb|##|^(B#|E#|Cb|Fb)$');

/// Chord types with the same notes as a more common one, so ranked after
/// it when the bass doesn't decide: Eb6/G is more often Cm7/G, and Ebm6/Gb
/// is Cm7b5/Gb.
const _lessLikely = {'6', 'm6'};

/// The name of [pitch] as the bass of [symbol]: spelled as in the chord if
/// it is one of its notes (C#m/E, not C#m/Fb), else plainly. Plainly, too,
/// where the chord's spelling is one few would write after a slash: Eaug/C,
/// not Eaug/B#.
String _bassName(String symbol, int pitch) {
  final info = chordInfo(symbol)!;
  for (final n in info.notes) {
    if (n.key % 12 == pitch && !_oddBass.hasMatch(n.name)) return n.name;
  }
  return _rootName(pitch, '', sharps: _sharpness(info.notes.first.name));
}
