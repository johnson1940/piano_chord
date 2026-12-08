import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piano_chord/piano_chord.dart';

Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

/// What a screen reader is told about the one node labelled [label].
SemanticsData data(String label) =>
    find.semantics.byLabel(label).evaluate().single.getSemanticsData();

class _French extends PianoChordLabels {
  const _French();

  @override
  String role(ChordRole role) => switch (role) {
    ChordRole.root => 'fondamentale',
    ChordRole.bass => 'basse',
    _ => super.role(role),
  };

  @override
  String typeName(String type) => type == 'm7' ? 'mineur 7' : type;

  @override
  String chordName(ChordInfo chord) =>
      '${chord.root.name} ${typeName(chord.type)}';

  @override
  String keyboard(ChordInfo? chord) => 'Clavier : ${chord?.chord}';

  @override
  String key(int key, ChordNote? note) => 'touche $key';
}

void main() {
  group('typed roles', () {
    test('every note of every chord has one, in order of its step', () {
      for (final type in supportedChordTypes) {
        final info = chordInfo('C$type/D')!;
        expect(info.notes.first.role, ChordRole.bass);
        final steps = [
          for (final n in info.notes)
            if (!n.isBass) n.role.step,
        ];
        expect(steps.first, 1, reason: type);
        expect(steps, orderedEquals([...steps]..sort()), reason: type);
      }
    });

    test('a step and how it is altered', () {
      expect(ChordRole.flatThird.step, 3);
      expect(ChordRole.flatThird.alter, -1);
      expect(ChordRole.sharpEleventh.step, 11);
      expect(ChordRole.sharpEleventh.alter, 1);
      expect(ChordRole.doubleFlatSeventh.alter, -2);
      expect(ChordRole.bass.step, 0);
    });

    test('short labels, all lowercase', () {
      expect(ChordRole.root.label, 'root');
      expect(ChordRole.bass.label, 'bass');
      expect(ChordRole.flatThird.label, 'b3rd');
      expect(ChordRole.sharpEleventh.label, '#11th');
      for (final role in ChordRole.values) {
        expect(role.label, role.label.toLowerCase());
      }
    });

    test('the roles of a chord', () {
      expect(
        [for (final n in chordInfo('Cdim7')!.notes) n.role],
        [
          ChordRole.root,
          ChordRole.flatThird,
          ChordRole.flatFifth,
          ChordRole.doubleFlatSeventh,
        ],
      );
      expect(chordInfo('C')!.root.isRoot, isTrue);
      expect(chordInfo('D/F#')!.bass!.isBass, isTrue);
    });

    test('each chord knows its type, however written', () {
      expect(chordInfo('A-7')!.type, 'm7');
      expect(chordInfo('Amin7')!.type, 'm7');
      expect(chordInfo('CΔ')!.type, 'maj7');
      expect(chordInfo('C69')!.type, '6/9');
      expect(chordInfo('G')!.type, '');
      expect(chordInfo('Bb7/D')!.root.name, 'Bb');
    });
  });

  group('labels', () {
    const english = PianoChordLabels();

    test('names, voicings and roles in English', () {
      final info = chordInfo('Cm7/G', inversion: 1)!;
      expect(english.chordName(info), 'C minor 7th, G in the bass');
      expect(info.name, english.chordName(info));
      expect(english.voicing(info), '1st inversion');
      expect(info.voicing, english.voicing(info));
      expect(english.typeName('maj7'), 'major 7th');
      expect(english.role(ChordRole.flatThird), 'b3rd');
    });

    test('words for screen readers', () {
      expect(english.spokenRole(ChordRole.root), 'root');
      expect(english.spokenRole(ChordRole.flatThird), 'flat 3rd');
      expect(english.spokenRole(ChordRole.sharpEleventh), 'sharp 11th');
      expect(
        english.spokenRole(ChordRole.doubleFlatSeventh),
        'double flat 7th',
      );
      expect(english.spokenRole(ChordRole.second), '2nd');
      expect(english.spokenRole(ChordRole.bass), 'bass');
      expect(english.spokenNote('Eb', 4), 'E flat 4');
      expect(english.spokenNote('F#', 3), 'F sharp 3');
      expect(english.spokenNote('Bbb', 3), 'B double flat 3');
      expect(english.spokenNote('C', 4), 'C 4');
      final cm = chordInfo('Cm')!;
      expect(english.key(3, cm.notes[1]), 'E flat 3, flat 3rd');
      expect(english.key(1, null), 'C sharp 3');
      expect(english.key(12, null), 'C 4');
      expect(english.key(-1, null), 'B 2');
    });

    test('another language, in the chips and names', (/* */) {
      const french = _French();
      expect(french.chordName(chordInfo('Am7')!), 'A mineur 7');
    });

    testWidgets('another language on the chips', (tester) async {
      await pump(
        tester,
        ChordNoteChips(chordInfo('C/G')!, labels: const _French()),
      );
      expect(find.text('fondamentale'), findsOneWidget);
      expect(find.text('basse'), findsOneWidget);
      expect(find.text('3rd'), findsOneWidget);
    });

    testWidgets('chips say roles in lowercase', (tester) async {
      await pump(tester, ChordNoteChips(chordInfo('Cm/G')!));
      expect(find.text('root'), findsOneWidget);
      expect(find.text('bass'), findsOneWidget);
      expect(find.text('b3rd'), findsOneWidget);
      expect(find.text('Root'), findsNothing);
    });
  });

  group('screen readers', () {
    testWidgets('each key is named, in order of pitch', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, PianoKeyboard(chord: 'Cm7/G'));
      expect(
        find.semantics.byLabel('Cm7/G on the piano: G, C, Eb, G, Bb'),
        findsOne,
      );
      expect(find.semantics.byLabel('G 3, bass'), findsOne);
      expect(find.semantics.byLabel('C 4, root'), findsOne);
      expect(find.semantics.byLabel('E flat 4, flat 3rd'), findsOne);
      expect(find.semantics.byLabel('B flat 4, flat 7th'), findsOne);
      expect(find.semantics.byLabel('C sharp 3'), findsOne);
      expect(find.semantics.byLabel('C 3'), findsOne);
      // Not played: the keys can't be tapped.
      expect(data('C 4, root').hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('a key can be played with a tap, and is let go after', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final events = <String>[];
      await pump(
        tester,
        PianoKeyboard(
          chord: 'C',
          onKeyTap: (k) => events.add('down $k'),
          onKeyRelease: (k) => events.add('up $k'),
        ),
      );
      final e = find.semantics.byLabel('E 3, 3rd');
      expect(data('E 3, 3rd').hasAction(SemanticsAction.tap), isTrue);
      tester.semantics.tap(e);
      expect(events, ['down 4']);
      await tester.pump(const Duration(milliseconds: 500));
      expect(events, ['down 4', 'up 4']);
      handle.dispose();
    });

    testWidgets('a key played by a tap is let go if the keyboard goes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final events = <String>[];
      await pump(
        tester,
        PianoKeyboard(
          chord: 'C',
          onKeyTap: (k) => events.add('down $k'),
          onKeyRelease: (k) => events.add('up $k'),
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('G 3, 5th'));
      await pump(tester, const SizedBox());
      expect(events, ['down 7', 'up 7']);
      await tester.pump(const Duration(milliseconds: 500));
      expect(events, ['down 7', 'up 7']); // Not let go twice.
      handle.dispose();
    });

    testWidgets('pressed keys are marked so', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, PianoKeyboard(chord: 'C', pressedKeys: const {4}));
      expect(data('E 3, 3rd').flagsCollection.isSelected, Tristate.isTrue);
      expect(data('G 3, 5th').flagsCollection.isSelected, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('in another language', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, PianoKeyboard(chord: 'C', labels: const _French()));
      expect(find.semantics.byLabel('Clavier : C'), findsOne);
      expect(find.semantics.byLabel('touche 4'), findsOne);
      handle.dispose();
    });
  });

  group('equality', () {
    test('the same chord is equal', () {
      expect(chordInfo('Am7'), chordInfo('Am7'));
      expect(chordInfo('Am7').hashCode, chordInfo('Am7').hashCode);
      expect(chordInfo('Am7/G'), chordInfo('Am7/G'));
      expect(chordVoicings('C'), chordVoicings('C'));
    });

    test('a different one is not', () {
      expect(chordInfo('Am7'), isNot(chordInfo('Am7', inversion: 1)));
      expect(chordInfo('Am7'), isNot(chordInfo('Am7', octave: 1)));
      expect(chordInfo('Am7'), isNot(chordInfo('Am7', open: true)));
      expect(chordInfo('Am7'), isNot(chordInfo('Am')));
      // Written another way: the same notes, but not the same chord as written.
      expect(chordInfo('Am7'), isNot(chordInfo('A-7')));
      expect(chordInfo('Am7')!.notes, chordInfo('A-7')!.notes);
    });

    test('styles', () {
      const a = PianoKeyboardStyle(rootColor: Color(0xFF112233));
      const b = PianoKeyboardStyle(rootColor: Color(0xFF112233));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(const PianoKeyboardStyle()));
      expect(a.copyWith(feltColor: const Color(0xFF000000)), isNot(a));
      expect(const PianoKeyboardStyle(), const PianoKeyboardStyle());
    });
  });
}
