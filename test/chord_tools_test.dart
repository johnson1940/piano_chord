import 'package:flutter_test/flutter_test.dart';
import 'package:piano_chord/piano_chord.dart';

void main() {
  group('transposeChord', () {
    test('moves the root, keeping the chord type as written', () {
      expect(transposeChord('C', 2), 'D');
      expect(transposeChord('Am7', 3), 'Cm7');
      expect(transposeChord('G7', -2), 'F7');
      expect(transposeChord('CΔ', 5), 'FΔ');
      expect(transposeChord('Bb', 2), 'C');
      expect(transposeChord('C', 12), 'C');
      expect(transposeChord('C', -13), 'B');
    });

    test('names roots as musicians usually write them', () {
      // Majors in flats, minors in sharps, where that has fewer.
      expect(transposeChord('C', 1), 'Db');
      expect(transposeChord('C', 8), 'Ab');
      expect(transposeChord('Cm', 1), 'C#m');
      expect(transposeChord('Cm', 8), 'G#m');
      expect(transposeChord('Am', 4), 'C#m');
      expect(transposeChord('C', 6), 'F#');
      expect(transposeChord('Cdim', 1), 'C#dim');
      expect(transposeChord('Cmaj7', 1), 'Dbmaj7');
    });

    test('always sharps, or always flats', () {
      expect(transposeChord('C', 1, sharps: true), 'C#');
      expect(transposeChord('Cm', 1, sharps: false), 'Dbm');
      expect(transposeChord('C', 6, sharps: false), 'Gb');
    });

    test('slash chords: the bass keeps its place above the root', () {
      expect(transposeChord('D/F#', 2), 'E/G#');
      expect(transposeChord('Cm7/G', 2), 'Dm7/A');
      expect(transposeChord('C/E', 1), 'Db/F');
      expect(transposeChord('C/Bb', 2), 'D/C');
      expect(transposeChord('G/B', -7), 'C/E');
    });

    test('every transposed chord is one chordInfo knows', () {
      for (final type in supportedChordTypes) {
        for (var s = -12; s <= 12; s++) {
          for (final chord in ['C$type', 'F#$type/A#', 'Eb$type/G']) {
            final moved = transposeChord(chord, s);
            expect(moved, isNotNull, reason: '$chord by $s');
            final before = chordInfo(chord)!, after = chordInfo(moved!)!;
            // Every note, the bass too, moved by s semitones.
            expect(
              [for (final n in after.notes) n.key % 12],
              [for (final n in before.notes) (n.key + s) % 12],
              reason: '$chord by $s: $moved',
            );
            expect(
              [for (final n in after.notes) n.role],
              [for (final n in before.notes) n.role],
            );
          }
        }
      }
    });

    test('♯ and ♭ in the chord type, kept as written', () {
      expect(transposeChord('C7♯9', 2), 'D7♯9');
      expect(chordInfo(transposeChord('Cm7♭5', 1)!), isNotNull);
    });

    test('not chords', () {
      expect(transposeChord('Hello', 2), isNull);
      expect(transposeChord('Cweird', 2), isNull);
      expect(transposeChord('', 2), isNull);
    });
  });

  group('chordsForKeys', () {
    test('names chords in root position', () {
      expect(chordsForKeys([0, 4, 7]).first, 'C');
      expect(chordsForKeys([9, 12, 16]).first, 'Am');
      expect(chordsForKeys([7, 11, 14, 17]).first, 'G7');
      expect(chordsForKeys([2, 6, 9, 13]).first, 'Dmaj7');
      expect(chordsForKeys([1, 4, 8]).first, 'C#m');
      expect(chordsForKeys([1, 5, 8]).first, 'Db');
      expect(chordsForKeys([0, 7]).first, 'C5');
    });

    test('any octave, any order; MIDI notes too', () {
      expect(chordsForKeys([67, 60, 76]).first, 'C');
      expect(chordsForKeys([0, 7, 16, 24]).first, 'C');
    });

    test('inversions are slash chords over the lowest note', () {
      expect(chordsForKeys([4, 7, 12]).first, 'C/E');
      expect(chordsForKeys([6, 9, 14]).first, 'D/F#');
      expect(chordsForKeys([7, 12, 15, 22]).first, 'Cm7/G');
      expect(chordsForKeys([4, 9, 13]).first, 'A/E');
    });

    test('the lowest note decides between chords with the same notes', () {
      expect(chordsForKeys([60, 64, 67, 69]), ['C6', 'Am7/C']);
      expect(chordsForKeys([57, 60, 64, 67]).take(2), ['Am7', 'C6/A']);
    });

    test('a chord over a bass note of its own', () {
      expect(chordsForKeys([2, 12, 16, 19]), contains('C/D'));
    });

    test('every chord found is one chordInfo knows, with those notes', () {
      for (final type in supportedChordTypes) {
        for (final root in ['C', 'F#', 'Bb', 'E']) {
          final info = chordInfo('$root$type')!;
          final found = chordsForKeys(info.keys);
          expect(found, isNotEmpty, reason: '$root$type');
          for (final chord in found) {
            final other = chordInfo(chord);
            expect(other, isNotNull, reason: '$root$type: $chord');
            // The same notes, or those and the chord's 5th, left out.
            final played = {for (final k in info.keys) k % 12};
            final notes = {for (final k in other!.keys) k % 12};
            final fifth =
                (other.notes.firstWhere((n) => n.isRoot).key + 7) % 12;
            expect(
              notes.difference(played),
              anyOf(isEmpty, equals({fifth})),
              reason: '$root$type: $chord',
            );
            expect(played.difference(notes), isEmpty);
          }
        }
      }
    });

    test('its own chord comes first, or one with the same notes', () {
      expect(chordsForKeys(chordInfo('Bbm7')!.keys).first, 'Bbm7');
      expect(chordsForKeys(chordInfo('F#m7b5')!.keys).first, 'F#m7b5');
      expect(chordsForKeys(chordInfo('E7#9')!.keys).first, 'E7#9');
      expect(chordsForKeys(chordInfo('Cdim7')!.keys).first, 'Cdim7');
    });

    test('the same order, whatever order the keys come in', () {
      const dim7 = ['Cdim7', 'Ebdim7/C', 'F#dim7/C', 'Adim7/C'];
      for (final keys in [
        [0, 3, 6, 9],
        [0, 9, 6, 3],
        [9, 6, 3, 0],
        [3, 0, 9, 6],
      ]) {
        expect(chordsForKeys(keys).take(4), dim7, reason: '$keys');
      }
      expect(chordsForKeys([0, 8, 4]), chordsForKeys([0, 4, 8]));
    });

    test('no chord', () {
      expect(chordsForKeys([]), isEmpty);
      expect(chordsForKeys([0]), isEmpty);
      expect(chordsForKeys([0, 12]), isEmpty);
      expect(chordsForKeys([0, 1, 2]), isEmpty);
    });
  });
}
