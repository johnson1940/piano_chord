import 'package:flutter_test/flutter_test.dart';
import 'package:piano_chord/piano_chord.dart';

List<String> names(String chord) => [
  for (final n in chordInfo(chord)!.notes) n.name,
];

void main() {
  test('notes of everyday chords, spelled as musicians write them', () {
    expect(names('C'), ['C', 'E', 'G']);
    expect(names('Am'), ['A', 'C', 'E']);
    expect(names('Cm'), ['C', 'Eb', 'G']); // not D#
    expect(names('F#m'), ['F#', 'A', 'C#']);
    expect(names('Bb'), ['Bb', 'D', 'F']);
    expect(names('G7'), ['G', 'B', 'D', 'F']);
    expect(names('Cmaj7'), ['C', 'E', 'G', 'B']);
    expect(names('Dm7'), ['D', 'F', 'A', 'C']);
    expect(names('D9'), ['D', 'F#', 'A', 'C', 'E']);
    expect(names('Dsus2'), ['D', 'E', 'A']);
    expect(names('Asus4'), ['A', 'D', 'E']);
    expect(names('Caug'), ['C', 'E', 'G#']);
    expect(names('Bdim'), ['B', 'D', 'F']);
    expect(names('Cdim7'), ['C', 'Eb', 'Gb', 'Bbb']);
    expect(names('Ebmaj7'), ['Eb', 'G', 'Bb', 'D']);
    expect(names('C#'), ['C#', 'E#', 'G#']); // E#, not F
  });

  test('every chord type works on every root', () {
    const roots = [
      'C', 'C#', 'Db', 'D', 'D#', 'Eb', 'E', 'F', //
      'F#', 'Gb', 'G', 'G#', 'Ab', 'A', 'A#', 'Bb', 'B',
    ];
    expect(supportedChordTypes, containsAll(['', 'm', '7', 'maj7', 'sus4']));
    for (final root in roots) {
      for (final type in supportedChordTypes) {
        final info = chordInfo('$root$type');
        expect(info, isNotNull, reason: '$root$type');
        expect(info!.notes.first.isRoot, isTrue, reason: '$root$type');
      }
    }
  });

  test('other ways of writing chords', () {
    expect(names('CM7'), names('Cmaj7'));
    expect(names('CΔ'), names('Cmaj7'));
    expect(names('C-7'), names('Cm7'));
    expect(names('Cmin'), names('Cm'));
    expect(names('Csus'), names('Csus4'));
    expect(names('C+'), names('Caug'));
    expect(names('C°'), names('Cdim'));
    expect(names('Bø'), names('Bm7b5'));
    expect(names('B♭'), names('Bb'));
    expect(names('F♯m'), names('F#m'));
  });

  test('roles, keys and MIDI notes', () {
    final am7 = chordInfo('Am7')!;
    expect(am7.name, 'A minor 7th');
    expect(
      [for (final n in am7.notes) n.role],
      [
        ChordRole.root,
        ChordRole.flatThird,
        ChordRole.fifth,
        ChordRole.flatSeventh,
      ],
    );
    // A is key 9 from C; the 7th is above the next C.
    expect(am7.keys, [9, 12, 16, 19]);
    expect(am7.midiNotes, [57, 60, 64, 67]); // A3, middle C, E4, G4
    expect(am7.firstKey, 0);
    expect(am7.lastKey, 23); // two octaves
    expect(am7.bass, isNull);
    expect(chordInfo('C')!.notes.first.midi, 48); // the C below middle C
  });

  test('slash chords: the bass note below the chord', () {
    final c = chordInfo('D/F#')!;
    expect(c.name, 'D major, F# in the bass');
    expect(
      [for (final n in c.notes) (n.name, n.isBass)],
      [('F#', true), ('D', false), ('F#', false), ('A', false)],
    );
    expect(c.bass!.name, 'F#');
    expect(c.bass!.role, ChordRole.bass);
    final bass = c.notes.first.key;
    expect(bass, lessThan(c.notes[1].key));
    expect(bass, greaterThanOrEqualTo(0));

    final cm7g = chordInfo('Cm7/G')!;
    expect(cm7g.notes.map((n) => n.name), ['G', 'C', 'Eb', 'G', 'Bb']);
  });

  test('wide chords get a third octave; or ask for more', () {
    final b13 = chordInfo('B13')!;
    expect(b13.lastKey, 35);
    expect(b13.notes.last.key, lessThanOrEqualTo(35));
    expect(chordInfo('C', minOctaves: 1)!.lastKey, 11);
    expect(chordInfo('C', minOctaves: 3)!.lastKey, 35);
  });

  test('not chords', () {
    expect(chordInfo('x2'), isNull);
    expect(chordInfo('N.C.'), isNull);
    expect(chordInfo('Cweird'), isNull);
    expect(chordInfo('H'), isNull);
    expect(chordInfo(''), isNull);
  });

  test('♯ and ♭ anywhere in a chord, as # and b', () {
    expect(names('C7♯9'), names('C7#9'));
    expect(names('Cm7♭5'), names('Cm7b5'));
    expect(names('B♭7♭9'), names('Bb7b9'));
    expect(names('F♯m7♭5/C'), names('F#m7b5/C'));
  });

  test('octaves stay within MIDI 0 to 127, or say why not', () {
    expect(chordInfo('C', octave: 3)!.midiNotes, [84, 88, 91]);
    expect(chordInfo('C', octave: -4)!.midiNotes, [0, 4, 7]);
    expect(() => chordInfo('C', octave: 5), throwsRangeError);
    expect(() => chordInfo('C', octave: -5), throwsRangeError);
    for (var octave = -4; octave <= 3; octave++) {
      final c = chordInfo('C', octave: octave)!;
      expect(firstKeyMidi + c.firstKey, greaterThanOrEqualTo(0));
      expect(firstKeyMidi + c.lastKey, lessThanOrEqualTo(127));
    }
  });
}
