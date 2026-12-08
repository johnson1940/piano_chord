import 'package:flutter_test/flutter_test.dart';
import 'package:piano_chord/piano_chord.dart';

/// What the README says.
void main() {
  test('README examples', () {
    final info = chordInfo('Cm7/G')!;
    expect(info.name, 'C minor 7th, G in the bass');
    expect(info.keys, [7, 12, 15, 19, 22]);
    expect(info.midiNotes, [55, 60, 63, 67, 70]);
    expect(info.bass.toString(), 'ChordNote(G, bass, key 7)');
    expect(info.notes.map((n) => n.name), ['G', 'C', 'Eb', 'G', 'Bb']);
    expect(info.notes.map((n) => n.role.label), [
      'bass',
      'root',
      'b3rd',
      '5th',
      'b7th',
    ]);
    expect(info.notes[1].role, ChordRole.root);
    expect(info.type, 'm7');
    expect(info.root.name, 'C');
    expect(chordInfo('Hello'), isNull);
    expect(supportedChordTypes.take(6), ['', 'm', '5', '6', 'm6', '7']);
    expect(supportedChordTypes, hasLength(40));
    expect(firstKeyMidi, 48);
    expect(chordInfo('B13')!.lastKey, 35);

    expect(transposeChord('Cm7/G', 2), 'Dm7/A');
    expect(transposeChord('D/F#', 2), 'E/G#');
    expect(transposeChord('C', 1), 'Db');
    expect(transposeChord('Am', 4), 'C#m');
    expect(transposeChord('C', 1, sharps: true), 'C#');

    expect(chordsForKeys([0, 4, 7]), ['C']);
    expect(chordsForKeys([4, 7, 12]).first, 'C/E');
    expect(chordsForKeys([60, 64, 67, 69]).take(2), ['C6', 'Am7/C']);
    expect(chordsForKeys([57, 60, 64, 67]).take(2), ['Am7', 'C6/A']);
    expect(chordsForKeys([0, 4, 10]), ['C7']); // no 5th: still C7

    expect(chordInfo('C', inversion: 1)!.keys, [4, 7, 12]);
    expect(chordInfo('C', open: true)!.keys, [0, 7, 16]);
    expect(chordInfo('C', octave: 1)!.midiNotes, [60, 64, 67]);
    expect(chordInfo('C', inversion: 1)!.voicing, '1st inversion');
    expect(
      [for (final v in chordVoicings('C')) v.voicing],
      [
        'Root position',
        '1st inversion',
        '2nd inversion',
        'Root position, open',
      ],
    );
  });
}
