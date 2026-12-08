import 'package:flutter_test/flutter_test.dart';
import 'package:piano_chord/piano_chord.dart';

List<String> names(ChordInfo info) => [for (final n in info.notes) n.name];

void main() {
  test('inversions: which note is lowest', () {
    expect(chordInfo('C')!.keys, [0, 4, 7]);
    final first = chordInfo('C', inversion: 1)!;
    expect(first.keys, [4, 7, 12]);
    expect(names(first), ['E', 'G', 'C']);
    expect(first.voicing, '1st inversion');
    final second = chordInfo('C', inversion: 2)!;
    expect(second.keys, [7, 12, 16]);
    expect(second.voicing, '2nd inversion');
    expect(
      chordInfo('G7', inversion: 3)!.notes.first.role,
      ChordRole.flatSeventh,
    );
    expect(chordInfo('G7', inversion: 3)!.voicing, '3rd inversion');
    expect(() => chordInfo('C', inversion: 3), throwsRangeError);
    expect(() => chordInfo('C', inversion: -1), throwsRangeError);
  });

  test('extended chord inversions put the selected tone lowest', () {
    for (final symbol in ['Cadd9', 'Cmaj9', 'C13']) {
      final rootPosition = chordInfo(symbol)!;
      for (final (inversion, bass) in rootPosition.notes.indexed) {
        for (final open in [false, true]) {
          final voicing = chordInfo(symbol, inversion: inversion, open: open)!;
          expect(voicing.notes.first, bass, reason: voicing.voicing);
          expect(
            voicing.notes.map((note) => note.role),
            unorderedEquals(rootPosition.notes.map((note) => note.role)),
          );
        }
      }
    }
  });

  test('open: the second note from the bottom an octave up', () {
    final open = chordInfo('C', open: true)!;
    expect(open.keys, [0, 7, 16]);
    expect(names(open), ['C', 'G', 'E']);
    expect(open.voicing, 'Root position, open');
    expect(chordInfo('Cmaj7', open: true)!.keys, [0, 7, 11, 16]);
    expect(chordInfo('C', inversion: 1, open: true)!.keys, [4, 12, 19]);
  });

  test('slash chords: the bass stays below every voicing', () {
    for (var i = 0; i < 4; i++) {
      final v = chordInfo('Cm7/G', inversion: i)!;
      expect(v.notes.first.isBass, isTrue);
      expect(v.notes.first.name, 'G');
      expect(v.notes.first.key, lessThan(v.notes[1].key));
      expect(v.notes.first.key, greaterThanOrEqualTo(0));
    }
    expect(chordInfo('D/F#', inversion: 1)!.keys, [6, 18, 21, 26]);
  });

  test('octaves up and down', () {
    final up = chordInfo('C', octave: 1)!;
    expect(up.keys, [12, 16, 19]);
    expect(up.midiNotes, [60, 64, 67]); // from middle C
    expect(up.firstKey, 12);
    expect(up.lastKey, 35);
    expect(up.octave, 1);

    final down = chordInfo('Am', octave: -1)!;
    expect(down.keys, [-3, 0, 4]);
    expect(down.firstKey, -12);
    expect(down.lastKey, 11);
    expect(down.midiNotes, [45, 48, 52]);
  });

  test('note octaves, as musicians number them', () {
    final c = chordInfo('C')!;
    expect(
      [for (final n in c.notes) '${n.name}${n.octave}'],
      ['C3', 'E3', 'G3'],
    );
    expect(chordInfo('C', octave: 1)!.notes.first.octave, 4); // middle C
    // Spelled by its letter: the 3rd of G# is B#, a B in the octave below
    // the C it sounds as.
    final gs = chordInfo('G#', inversion: 1)!;
    expect(gs.notes.first.name, 'B#');
    expect(gs.notes.first.midi, 60);
    expect(gs.notes.first.octave, 3);
  });

  test('chordVoicings: every way to play it, on the same keys', () {
    final c = chordVoicings('C');
    expect(
      [for (final v in c) v.voicing],
      [
        'Root position',
        '1st inversion',
        '2nd inversion',
        'Root position, open',
      ],
    );
    expect(
      [for (final v in c) v.keys],
      [
        [0, 4, 7],
        [4, 7, 12],
        [7, 12, 16],
        [0, 7, 16],
      ],
    );
    expect({for (final v in c) (v.firstKey, v.lastKey)}, {(0, 23)});

    // A 13th chord's later inversions need more keys: all of them get them.
    final b13 = chordVoicings('B13');
    expect(b13, hasLength(7));
    expect({for (final v in b13) v.firstKey}, hasLength(1));
    expect({for (final v in b13) v.lastKey}, hasLength(1));
    for (final v in b13) {
      expect(v.keys.last, lessThanOrEqualTo(v.lastKey));
    }

    expect(chordVoicings('Cm7/G'), hasLength(5));
    expect(chordVoicings('C', octave: 1).first.keys, [12, 16, 19]);
    expect(chordVoicings('Hello'), isEmpty);
  });
}
