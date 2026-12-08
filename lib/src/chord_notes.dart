// The notes in a chord, for showing it on a piano: which keys, what each
// note is called (spelled as musicians write it: Cm has Eb, not D#), and its
// part in the chord (root, 3rd, 5th...).

part 'chord_tools.dart';
part 'labels.dart';

/// The MIDI note number of key 0, the C at the left of the keyboard: the C
/// below middle C (C3).
const firstKeyMidi = 48;

/// A note's part in a chord: its root, its 3rd (or flat 3rd), 5th, 7th...,
/// or a slash chord's bass note.
///
/// [label] is short, as in chord charts: root, b3rd, 5th, #11th, bass. To
/// show roles in another language, switch on the role (or see
/// [PianoChordLabels]).
enum ChordRole {
  root(1, 0, 'root'),
  second(2, 0, '2nd'),
  flatThird(3, -1, 'b3rd'),
  third(3, 0, '3rd'),
  fourth(4, 0, '4th'),
  flatFifth(5, -1, 'b5th'),
  fifth(5, 0, '5th'),
  sharpFifth(5, 1, '#5th'),
  sixth(6, 0, '6th'),
  doubleFlatSeventh(7, -2, 'bb7th'),
  flatSeventh(7, -1, 'b7th'),
  seventh(7, 0, '7th'),
  flatNinth(9, -1, 'b9th'),
  ninth(9, 0, '9th'),
  sharpNinth(9, 1, '#9th'),
  eleventh(11, 0, '11th'),
  sharpEleventh(11, 1, '#11th'),
  thirteenth(13, 0, '13th'),

  /// A slash chord's bass note (B in G/B), played below the chord.
  bass(0, 0, 'bass');

  const ChordRole(this.step, this.alter, this.label);

  /// The step of the scale above the root: 1 for the root, 3 for a 3rd,
  /// 9 for a 9th. 0 for [bass].
  final int step;

  /// Semitones from that step in the root's major scale: -1 for a flat 3rd,
  /// 1 for a sharp 11th, 0 for most.
  final int alter;

  /// Short, as in chord charts: root, b3rd, 5th, bass.
  final String label;

  static ChordRole _of(int step, int alter) =>
      values.firstWhere((r) => r.step == step && r.alter == alter);
}

/// One note of a chord.
class ChordNote {
  /// Piano key, in semitones from the C below middle C (key 0, MIDI
  /// [firstKeyMidi]). Chords are placed so that no key is below 0, unless
  /// moved down an octave (see [chordInfo]).
  final int key;

  /// The note's name, spelled for the chord: C, Eb, F#, Bbb...
  final String name;

  /// Its part in the chord: [ChordRole.root], [ChordRole.flatThird],
  /// [ChordRole.fifth]... or [ChordRole.bass] for a slash chord's bass note.
  /// `role.label` is short text for it: root, b3rd, 5th, bass.
  final ChordRole role;

  const ChordNote(this.key, this.name, this.role);

  bool get isRoot => role == ChordRole.root;

  /// The bass note of a slash chord (G/B: B), played below the chord.
  bool get isBass => role == ChordRole.bass;

  /// Its octave, as musicians number them: middle C is C4, key 0 is C3.
  /// It goes by the note's letter: B#3 sounds the same as middle C.
  int get octave {
    var alter = 0;
    for (final c in name.substring(1).split('')) {
      alter += c == '#' ? 1 : (c == 'b' ? -1 : 0);
    }
    return ((midi - alter) / 12).floor() - 1;
  }

  /// The MIDI note number, to play it with a sound package: middle C is 60.
  int get midi => firstKeyMidi + key;

  @override
  bool operator ==(Object other) =>
      other is ChordNote &&
      other.key == key &&
      other.name == name &&
      other.role == role;

  @override
  int get hashCode => Object.hash(key, name, role);

  @override
  String toString() => 'ChordNote($name, ${role.label}, key $key)';
}

/// A chord's notes, and the stretch of keyboard to show them on.
class ChordInfo {
  /// The chord as written: "Am7", "D/F#".
  final String chord;

  /// Its type, as in [supportedChordTypes], whichever way it was written:
  /// "m7" for Am7, A-7 and Amin7; "" for a major chord.
  final String type;

  /// Low to high: a slash chord's bass note first, then the chord's notes.
  final List<ChordNote> notes;

  /// The keys to draw: whole octaves, from a C ([firstKey]; 0, unless the
  /// chord is moved down an octave) to a B.
  final int firstKey, lastKey;

  /// Which of the chord's notes is lowest (a slash chord's bass aside): 0
  /// for the root, 1 for the next note up (the 1st inversion), and so on.
  final int inversion;

  /// Played spread out: the second note from the bottom an octave higher.
  final bool open;

  /// How many octaves up (or down, if negative) from where it is usually
  /// shown, with its root in the octave of key 0.
  final int octave;

  const ChordInfo(
    this.chord,
    this.notes,
    this.firstKey,
    this.lastKey, {
    required this.type,
    this.inversion = 0,
    this.open = false,
    this.octave = 0,
  });

  /// In words: "A minor 7th", "G major, B in the bass". In English: see
  /// [PianoChordLabels.chordName] for other languages.
  String get name => const PianoChordLabels().chordName(this);

  /// How it is played, in words: "Root position", "1st inversion",
  /// "2nd inversion, open"... In English: see [PianoChordLabels.voicing].
  String get voicing => const PianoChordLabels().voicing(this);

  /// Its root.
  ChordNote get root => notes.firstWhere((n) => n.isRoot);

  /// The same notes, drawn on keys [firstKey] to [lastKey].
  ChordInfo _withRange(int firstKey, int lastKey) => ChordInfo(
    chord,
    notes,
    firstKey,
    lastKey,
    type: type,
    inversion: inversion,
    open: open,
    octave: octave,
  );

  /// The keys to press, low to high.
  List<int> get keys => [for (final n in notes) n.key];

  /// Their MIDI note numbers.
  List<int> get midiNotes => [for (final n in notes) n.midi];

  /// The bass note of a slash chord, if it is one.
  ChordNote? get bass => notes.where((n) => n.isBass).firstOrNull;

  @override
  bool operator ==(Object other) =>
      other is ChordInfo &&
      other.chord == chord &&
      other.type == type &&
      other.firstKey == firstKey &&
      other.lastKey == lastKey &&
      other.inversion == inversion &&
      other.open == open &&
      other.octave == octave &&
      _sameNotes(other.notes, notes);

  @override
  int get hashCode => Object.hash(
    chord,
    type,
    Object.hashAll(notes),
    firstKey,
    lastKey,
    inversion,
    open,
    octave,
  );

  @override
  String toString() => 'ChordInfo($chord: ${notes.map((n) => n.name)})';
}

/// An interval above the root: how many semitones, and which scale step
/// (3 for a 3rd), which decides how the note is spelled.
typedef _Interval = (int semitones, int step);

const _r = (0, 1);
const _maj2 = (2, 2);
const _min3 = (3, 3);
const _maj3 = (4, 3);
const _p4 = (5, 4);
const _dim5 = (6, 5);
const _p5 = (7, 5);
const _aug5 = (8, 5);
const _maj6 = (9, 6);
const _dim7 = (9, 7);
const _min7 = (10, 7);
const _maj7 = (11, 7);
const _min9 = (13, 9);
const _maj9 = (14, 9);
const _aug9 = (15, 9);
const _p11 = (17, 11);
const _aug11 = (18, 11);
const _maj13 = (21, 13);

/// Chord types: what is written after the root, its name, and its notes.
const Map<String, (String, List<_Interval>)> _types = {
  '': ('major', [_r, _maj3, _p5]),
  'm': ('minor', [_r, _min3, _p5]),
  '5': ('power chord', [_r, _p5]),
  '6': ('6th', [_r, _maj3, _p5, _maj6]),
  'm6': ('minor 6th', [_r, _min3, _p5, _maj6]),
  '7': ('dominant 7th', [_r, _maj3, _p5, _min7]),
  'maj7': ('major 7th', [_r, _maj3, _p5, _maj7]),
  'm7': ('minor 7th', [_r, _min3, _p5, _min7]),
  'mmaj7': ('minor major 7th', [_r, _min3, _p5, _maj7]),
  '9': ('dominant 9th', [_r, _maj3, _p5, _min7, _maj9]),
  'maj9': ('major 9th', [_r, _maj3, _p5, _maj7, _maj9]),
  'm9': ('minor 9th', [_r, _min3, _p5, _min7, _maj9]),
  'add9': ('add 9', [_r, _maj3, _p5, _maj9]),
  'add2': ('add 2', [_r, _maj2, _maj3, _p5]),
  'madd9': ('minor add 9', [_r, _min3, _p5, _maj9]),
  'sus2': ('suspended 2nd', [_r, _maj2, _p5]),
  'sus4': ('suspended 4th', [_r, _p4, _p5]),
  '7sus4': ('7th suspended 4th', [_r, _p4, _p5, _min7]),
  '7sus2': ('7th suspended 2nd', [_r, _maj2, _p5, _min7]),
  'aug': ('augmented', [_r, _maj3, _aug5]),
  'aug7': ('augmented 7th', [_r, _maj3, _aug5, _min7]),
  'dim': ('diminished', [_r, _min3, _dim5]),
  'dim7': ('diminished 7th', [_r, _min3, _dim5, _dim7]),
  'm7b5': ('half-diminished', [_r, _min3, _dim5, _min7]),
  '7b9': ('7th flat 9', [_r, _maj3, _p5, _min7, _min9]),
  '7#9': ('7th sharp 9', [_r, _maj3, _p5, _min7, _aug9]),
  '11': ('dominant 11th', [_r, _p5, _min7, _maj9, _p11]),
  '13': ('dominant 13th', [_r, _maj3, _p5, _min7, _maj9, _maj13]),
  '6/9': ('6/9', [_r, _maj3, _p5, _maj6, _maj9]),
  'm6/9': ('minor 6/9', [_r, _min3, _p5, _maj6, _maj9]),
  'm11': ('minor 11th', [_r, _min3, _p5, _min7, _maj9, _p11]),
  'm13': ('minor 13th', [_r, _min3, _p5, _min7, _maj9, _maj13]),
  'maj13': ('major 13th', [_r, _maj3, _p5, _maj7, _maj9, _maj13]),
  'mmaj9': ('minor major 9th', [_r, _min3, _p5, _maj7, _maj9]),
  '9sus4': ('9th suspended 4th', [_r, _p4, _p5, _min7, _maj9]),
  '13sus4': ('13th suspended 4th', [_r, _p4, _p5, _min7, _maj9, _maj13]),
  '7b5': ('7th flat 5', [_r, _maj3, _dim5, _min7]),
  '7#11': ('7th sharp 11', [_r, _maj3, _p5, _min7, _aug11]),
  'maj7#11': ('major 7th sharp 11', [_r, _maj3, _p5, _maj7, _aug11]),
  'add11': ('add 11', [_r, _maj3, _p5, _p11]),
};

/// Other ways of writing the same chord type.
const _aliases = {
  'maj': '',
  'M': '',
  'min': 'm',
  '-': 'm',
  'M7': 'maj7',
  'ma7': 'maj7',
  'Δ': 'maj7',
  'Δ7': 'maj7',
  'min7': 'm7',
  'mi7': 'm7',
  'mi': 'm',
  '-7': 'm7',
  'mM7': 'mmaj7',
  'mM9': 'mmaj9',
  'M9': 'maj9',
  'ma9': 'maj9',
  'Δ9': 'maj9',
  'min9': 'm9',
  'mi9': 'm9',
  'min6': 'm6',
  'mi6': 'm6',
  '69': '6/9',
  '6add9': '6/9',
  'm69': 'm6/9',
  'min11': 'm11',
  'mi11': 'm11',
  '-11': 'm11',
  'min13': 'm13',
  'mi13': 'm13',
  '-13': 'm13',
  'M13': 'maj13',
  'ma13': 'maj13',
  'Δ13': 'maj13',
  '9sus': '9sus4',
  '13sus': '13sus4',
  '7-5': '7b5',
  '7+11': '7#11',
  'M7#11': 'maj7#11',
  'Δ7#11': 'maj7#11',
  'Δ#11': 'maj7#11',
  'sus': 'sus4',
  '7sus': '7sus4',
  '+': 'aug',
  '+7': 'aug7',
  '7#5': 'aug7',
  '7+5': 'aug7',
  '°': 'dim',
  'o': 'dim',
  '°7': 'dim7',
  'o7': 'dim7',
  'ø': 'm7b5',
  'ø7': 'm7b5',
  'm7-5': 'm7b5',
  'min7b5': 'm7b5',
  '2': 'add2',
};

const _letters = 'CDEFGAB';
const _naturals = [0, 2, 4, 5, 7, 9, 11];
const _majorScale = {
  1: 0,
  2: 2,
  3: 4,
  4: 5,
  5: 7,
  6: 9,
  7: 11,
  9: 14,
  11: 17,
  13: 21,
};

final _chordPattern = RegExp(r'^([A-G])([#b♯♭]?)(.*?)(?:/([A-G])([#b♯♭]?))?$');

/// [chord] as this reads it: spaces and brackets gone, a lowercase root
/// (or bass) letter made a capital, and the words maj, min, sus, add, dim,
/// aug, ma and mi in any case made lowercase. `c Maj7(#11)` is `Cmaj7#11`.
/// M and m stay as written: CM7 is a major 7th, Cm7 a minor one.
String _normalise(String chord) {
  var s = chord.replaceAll(RegExp(r'[\s()]'), '');
  if (s.isEmpty) return s;
  // A root letter: cm is Cm, bb is Bb.
  s = s.replaceFirstMapped(RegExp('^[a-g]'), (m) => m[0]!.toUpperCase());
  // After the root, so a root letter isn't read as part of a word.
  final rest = s
      .substring(1)
      .replaceAllMapped(
        RegExp('maj|min|sus|add|dim|aug|ma|mi', caseSensitive: false),
        (m) => m[0]!.toLowerCase(),
      )
      // A bass letter after a slash: C/e is C/E (but 6/9 stays).
      .replaceAllMapped(RegExp('/([a-g])'), (m) => '/${m[1]!.toUpperCase()}');
  return '${s[0]}$rest';
}

/// The key in [_types] of a chord type as written: an alias resolved, and
/// ♯ and ♭ read as # and b (C7♯9 is C7#9).
String _typeKey(String written) {
  final plain = written.replaceAll('♯', '#').replaceAll('♭', 'b');
  return _aliases[plain] ?? plain;
}

int _alter(String accidental) => switch (accidental) {
  '#' || '♯' => 1,
  'b' || '♭' => -1,
  _ => 0,
};

String _accidental(int alter) => switch (alter) {
  -2 => 'bb',
  -1 => 'b',
  1 => '#',
  2 => '##',
  _ => '',
};

/// What can be written after a chord's root (and before a slash): "" for
/// major, "m", "7", "maj7", "sus4"... Other spellings of these work too
/// (see [chordInfo]).
final List<String> supportedChordTypes = List.unmodifiable(_types.keys);

/// The notes of [chord] (G, Am7, F#dim, Bbsus4, D/F#...), or null if it
/// isn't a chord this knows.
///
/// Sharps and flats can be written # and b, or ♯ and ♭. Common other ways
/// of writing chord types work too: CM7, CΔ, C-7, Cmin, Cmi7, C+, C°, Bø,
/// Csus, C69. So do lowercase roots (cm), spaces (C m7), brackets
/// (C7(b9), C(add9)) and words in any case (CMaj7, CMIN).
///
/// The keyboard shown is at least [minOctaves] octaves wide, more if the
/// chord needs it (B13 needs three).
///
/// The chord can be played in other ways ([chordVoicings] lists them):
///
/// * [inversion]: which of its notes is lowest. 0 (the root, the default),
///   1 (the next note up: C major from E), 2... up to one less than its
///   number of notes. A slash chord's bass stays below.
/// * [open]: spread out, the second note from the bottom an octave higher
///   (C G E for C major).
/// * [octave]: how many octaves higher (or lower, if negative).
///
/// Throws a [RangeError] if [inversion] isn't one of the chord's, or
/// [octave] puts the keyboard's keys outside MIDI's 0 to 127 (from about
/// -4 to +4 octaves, depending on the chord).
ChordInfo? chordInfo(
  String chord, {
  int minOctaves = 2,
  int inversion = 0,
  bool open = false,
  int octave = 0,
}) {
  final m = _chordPattern.firstMatch(_normalise(chord));
  if (m == null) return null;
  final letter = _letters.indexOf(m.group(1)!);
  final rootAlter = _alter(m.group(2)!);
  final written = m.group(3)!;
  final typeKey = _typeKey(written);
  final type = _types[typeKey];
  if (type == null) return null;
  final (_, intervals) = type;
  final root = (_naturals[letter] + rootAlter) % 12;

  String spell(int step, int semitones) {
    final l = (letter + step - 1) % 7;
    final target = (root + semitones) % 12;
    final alter = ((target - _naturals[l] + 18) % 12) - 6;
    return '${_letters[l]}${_accidental(alter)}';
  }

  var notes = [
    for (final (semitones, step) in intervals)
      ChordNote(
        root + semitones,
        spell(step, semitones),
        ChordRole._of(step, semitones - _majorScale[step]!),
      ),
  ];

  RangeError.checkValueInInterval(inversion, 0, notes.length - 1, 'inversion');
  int byKey(ChordNote a, ChordNote b) => a.key.compareTo(b.key);
  // Raise each preceding tone above the inversion bass, which may be
  // more than an octave above the root in an extended chord.
  final inversionBass = notes[inversion].key;
  notes = [
    for (final (i, n) in notes.indexed)
      i < inversion ? _moved(n, ((inversionBass - n.key) ~/ 12 + 1) * 12) : n,
  ]..sort(byKey);
  if (open) {
    notes = [for (final (i, n) in notes.indexed) i == 1 ? _moved(n, 12) : n]
      ..sort(byKey);
  }

  if (m.group(4) != null) {
    // Slash chord: the bass note, below the chord's lowest note.
    final bassLetter = _letters.indexOf(m.group(4)!);
    final bassAlter = _alter(m.group(5)!);
    final bass = (_naturals[bassLetter] + bassAlter) % 12;
    final lowest = notes.first.key;
    var key = lowest - (lowest - bass) % 12;
    if (key == lowest) key -= 12;
    final bassName = '${m.group(4)}${_accidental(bassAlter)}';
    notes = [ChordNote(key, bassName, ChordRole.bass), ...notes];
  }

  // No key below 0, then up or down the octaves asked for.
  final shift = (notes.first.key < 0 ? 12 : 0) + octave * 12;
  notes = [for (final n in notes) _moved(n, shift)];

  // Draw whole octaves from a C, at least [minOctaves].
  final first = (notes.first.key / 12).floor() * 12;
  var last = ((notes.last.key / 12).floor() + 1) * 12 - 1;
  if (last < first + minOctaves * 12 - 1) last = first + minOctaves * 12 - 1;
  // Every key drawn must be a MIDI note, so a tap on any can be played.
  if (firstKeyMidi + first < 0 || firstKeyMidi + last > 127) {
    throw RangeError(
      '$chord at octave $octave needs MIDI notes ${firstKeyMidi + first} '
      'to ${firstKeyMidi + last}, outside MIDI 0 to 127: try an octave '
      'nearer 0.',
    );
  }
  return ChordInfo(
    chord,
    notes,
    first,
    last,
    type: typeKey,
    inversion: inversion,
    open: open,
    octave: octave,
  );
}

bool _sameNotes(List<ChordNote> a, List<ChordNote> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

ChordNote _moved(ChordNote n, int semitones) =>
    ChordNote(n.key + semitones, n.name, n.role);

/// The ways to play [chord] on the piano: each inversion, from the root
/// position up, then spread out (open) from the root. Empty if it isn't a
/// chord [chordInfo] knows.
///
/// They are all drawn on the same keys, so a keyboard showing one and then
/// another stays the same width.
///
/// ```dart
/// for (final v in chordVoicings('C')) {
///   v.voicing;  // 'Root position', '1st inversion', '2nd inversion',
///               // 'Root position, open'
///   v.keys;     // [0, 4, 7], [4, 7, 12], [7, 12, 16], [0, 7, 16]
/// }
/// ```
List<ChordInfo> chordVoicings(
  String chord, {
  int octave = 0,
  int minOctaves = 2,
}) {
  final close = chordInfo(chord, octave: octave, minOctaves: minOctaves);
  if (close == null) return const [];
  final count = close.notes.where((n) => !n.isBass).length;
  final all = [
    for (var i = 0; i < count; i++)
      chordInfo(chord, inversion: i, octave: octave, minOctaves: minOctaves)!,
    chordInfo(chord, open: true, octave: octave, minOctaves: minOctaves)!,
  ];
  final first = all.map((v) => v.firstKey).reduce((a, b) => a < b ? a : b);
  final last = all.map((v) => v.lastKey).reduce((a, b) => a > b ? a : b);
  return [for (final v in all) v._withRange(first, last)];
}
