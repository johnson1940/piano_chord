import 'package:flutter_test/flutter_test.dart';
import 'package:piano_chord/piano_chord.dart';

List<String> names(String chord) => [
  for (final n in chordInfo(chord)!.notes) n.name,
];

List<String> roles(String chord) => [
  for (final n in chordInfo(chord)!.notes) n.role.label,
];

void main() {
  group('more chord types', () {
    test('their notes and parts', () {
      expect(names('C6/9'), ['C', 'E', 'G', 'A', 'D']);
      expect(names('Cm6/9'), ['C', 'Eb', 'G', 'A', 'D']);
      expect(names('Cm11'), ['C', 'Eb', 'G', 'Bb', 'D', 'F']);
      expect(names('Cm13'), ['C', 'Eb', 'G', 'Bb', 'D', 'A']);
      expect(names('Cmaj13'), ['C', 'E', 'G', 'B', 'D', 'A']);
      expect(names('Cmmaj9'), ['C', 'Eb', 'G', 'B', 'D']);
      expect(names('C9sus4'), ['C', 'F', 'G', 'Bb', 'D']);
      expect(names('C13sus4'), ['C', 'F', 'G', 'Bb', 'D', 'A']);
      expect(names('C7b5'), ['C', 'E', 'Gb', 'Bb']);
      expect(names('C7#11'), ['C', 'E', 'G', 'Bb', 'F#']);
      expect(names('Cmaj7#11'), ['C', 'E', 'G', 'B', 'F#']);
      expect(names('Cadd11'), ['C', 'E', 'G', 'F']);
      expect(roles('C7#11').last, '#11th');
      expect(roles('C7b5')[2], 'b5th');
      expect(chordInfo('Cm11')!.name, 'C minor 11th');
      expect(chordInfo('C6/9')!.name, 'C 6/9');
    });

    test('spelled for the chord on other roots', () {
      expect(names('Eb6/9'), ['Eb', 'G', 'Bb', 'C', 'F']);
      expect(names('F#m11'), ['F#', 'A', 'C#', 'E', 'G#', 'B']);
      expect(names('Bbmaj7#11'), ['Bb', 'D', 'F', 'A', 'E']);
      expect(names('Ab7b5'), ['Ab', 'C', 'Ebb', 'Gb']);
    });

    test('6/9 is a chord, not a 6th over a bass note', () {
      expect(chordInfo('C6/9')!.bass, isNull);
      final overE = chordInfo('C6/9/E')!;
      expect(overE.bass!.name, 'E');
      expect(overE.name, 'C 6/9, E in the bass');
    });

    test('other ways of writing them', () {
      expect(names('C69'), names('C6/9'));
      expect(names('C6add9'), names('C6/9'));
      expect(names('Cm69'), names('Cm6/9'));
      expect(names('Cmin11'), names('Cm11'));
      expect(names('C-11'), names('Cm11'));
      expect(names('C-13'), names('Cm13'));
      expect(names('CΔ13'), names('Cmaj13'));
      expect(names('CM13'), names('Cmaj13'));
      expect(names('CΔ9'), names('Cmaj9'));
      expect(names('C9sus'), names('C9sus4'));
      expect(names('C13sus'), names('C13sus4'));
      expect(names('C7-5'), names('C7b5'));
      expect(names('C7+11'), names('C7#11'));
      expect(names('CΔ7#11'), names('Cmaj7#11'));
      expect(names('CmM9'), names('Cmmaj9'));
    });

    test('every new type, on every root, works everywhere', () {
      const types = [
        '6/9', 'm6/9', 'm11', 'm13', 'maj13', 'mmaj9', //
        '9sus4', '13sus4', '7b5', '7#11', 'maj7#11', 'add11',
      ];
      expect(supportedChordTypes, containsAll(types));
      for (final type in types) {
        for (final root in ['C', 'Db', 'E', 'F#', 'Ab', 'B']) {
          final chord = '$root$type';
          final info = chordInfo(chord)!;
          expect(info.notes.first.isRoot, isTrue, reason: chord);
          expect(chordVoicings(chord), isNotEmpty, reason: chord);
          expect(chordInfo(transposeChord(chord, 5)!), isNotNull);
          final found = chordsForKeys(info.keys);
          expect(found, isNotEmpty, reason: chord);
        }
      }
    });
  });

  group('ways of writing chords', () {
    test('lowercase roots, and basses', () {
      expect(names('cm'), names('Cm'));
      expect(names('am7'), names('Am7'));
      expect(names('f#'), names('F#'));
      expect(names('bb'), names('Bb')); // B flat, not B and something
      expect(names('bbm7'), names('Bbm7'));
      expect(names('c/e'), names('C/E'));
      expect(chordInfo('cm')!.name, 'C minor');
    });

    test('spaces and brackets', () {
      expect(names('C m7'), names('Cm7'));
      expect(names('Am 7'), names('Am7'));
      expect(names(' G7 '), names('G7'));
      expect(names('C7(b9)'), names('C7b9'));
      expect(names('C(add9)'), names('Cadd9'));
      expect(names('Cm(add9)'), names('Cmadd9'));
      expect(names('Cm(maj7)'), names('Cmmaj7'));
      expect(names('Cmaj7(#11)'), names('Cmaj7#11'));
    });

    test('words in any case; M and m as written', () {
      expect(names('CMaj'), names('C'));
      expect(names('CMAJ7'), names('Cmaj7'));
      expect(names('CMin'), names('Cm'));
      expect(names('CMIN7'), names('Cm7'));
      expect(names('CSUS4'), names('Csus4'));
      expect(names('CDim7'), names('Cdim7'));
      expect(names('CAug'), names('Caug'));
      expect(names('CAdd9'), names('Cadd9'));
      expect(names('Cmi7'), names('Cm7'));
      expect(names('CMA7'), names('Cmaj7'));
      // M is major, m minor.
      expect(names('CM7'), names('Cmaj7'));
      expect(names('Cm7'), ['C', 'Eb', 'G', 'Bb']);
    });

    test('transposing keeps the type, without spaces or brackets', () {
      expect(transposeChord('c m7', 2), 'Dm7');
      expect(transposeChord('C7(b9)', 2), 'D7b9');
      expect(transposeChord('C6/9', 2), 'D6/9');
      expect(transposeChord('C6/9/E', 2), 'D6/9/F#');
    });

    test('still not chords', () {
      expect(chordInfo('Add9'), isNull);
      expect(chordInfo('Hello'), isNull);
      expect(chordInfo('C6/'), isNull);
      expect(chordInfo('()'), isNull);
      expect(chordInfo('  '), isNull);
    });
  });

  group('naming what is played', () {
    test('a 7th chord without its 5th is still itself', () {
      expect(chordsForKeys([0, 4, 10]), ['C7']);
      expect(chordsForKeys([0, 4, 11]), ['Cmaj7']);
      expect(chordsForKeys([0, 3, 10]), ['Cm7']);
      expect(chordsForKeys([0, 4, 10, 14]), ['C9']);
      expect(chordsForKeys([4, 10, 12]), ['C7/E']);
      expect(chordsForKeys([7, 11, 17]).first, 'G7');
    });

    test('a complete chord comes before one missing its 5th', () {
      // C E Gb Bb is C7b5 itself, before C7#11 without its G.
      expect(chordsForKeys([0, 4, 6, 10]).first, 'C7b5');
      expect(chordsForKeys([0, 4, 6, 10]), contains('C7#11'));
    });

    test('a triad or 6th chord without its 5th is another chord', () {
      // C E A is A minor over C, not C6 without its G.
      expect(chordsForKeys([0, 4, 9]), ['Am/C']);
      expect(chordsForKeys([0, 4]), isEmpty);
    });

    test('no power chord over a bass note of its own', () {
      expect(chordsForKeys([0, 4, 11]), isNot(contains('E5/C')));
    });

    test('new chords named from their keys', () {
      expect(chordsForKeys(chordInfo('C6/9')!.keys).first, 'C6/9');
      expect(chordsForKeys(chordInfo('Cm11')!.keys).first, 'Cm11');
      expect(chordsForKeys(chordInfo('Cmaj13')!.keys).first, 'Cmaj13');
      expect(chordsForKeys(chordInfo('C7#11')!.keys).first, 'C7#11');
      expect(chordsForKeys(chordInfo('Cadd11')!.keys).first, 'Cadd11');
      // The same notes: C11 as this has it is C9sus4.
      expect(chordsForKeys(chordInfo('C9sus4')!.keys).take(2), [
        'C11',
        'C9sus4',
      ]);
    });

    test('a bass after a slash as most would write it', () {
      expect(chordsForKeys([0, 4, 8]), ['Caug', 'Eaug/C', 'Abaug/C']);
      expect(chordsForKeys([0, 4, 8]), isNot(contains('Eaug/B#')));
      expect(chordsForKeys([1, 4, 8]).first, 'C#m'); // C#m, E as written
      expect(chordsForKeys([4, 8, 13]).first, 'C#m/E');
    });
  });

  test('dominant chords say so', () {
    expect(chordInfo('C7')!.name, 'C dominant 7th');
    expect(chordInfo('C9')!.name, 'C dominant 9th');
    expect(chordInfo('C11')!.name, 'C dominant 11th');
    expect(chordInfo('C13')!.name, 'C dominant 13th');
    expect(chordInfo('Cmaj7')!.name, 'C major 7th');
    expect(chordInfo('Cm7')!.name, 'C minor 7th');
  });
}
