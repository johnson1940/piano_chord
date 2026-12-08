import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piano_chord/piano_chord.dart';
import 'package:piano_chord/src/piano_keyboard.dart' show keyLabel;

Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

void main() {
  test('a tap finds the key under it: black keys sit on top', () {
    final keyboard = PianoKeyboard(chord: 'C');
    const size = Size(140, 100); // 14 white keys, 10 wide
    expect(keyboard.keyAt(const Offset(5, 90), size), 0); // C
    expect(keyboard.keyAt(const Offset(10, 30), size), 1); // C#, on top
    expect(keyboard.keyAt(const Offset(9, 90), size), 0); // below it: still C
    expect(keyboard.keyAt(const Offset(15, 90), size), 2); // D
    expect(keyboard.keyAt(const Offset(25, 30), size), 4); // E (no black key)
    expect(keyboard.keyAt(const Offset(40, 30), size), 6); // F#
    expect(keyboard.keyAt(const Offset(135, 90), size), 23); // the last B
  });

  test('white keys', () {
    expect(
      [for (var k = 0; k < 12; k++) isWhiteKey(k)],
      [
        true,
        false,
        true,
        false,
        true,
        true,
        false,
        true,
        false,
        true,
        false,
        true, //
      ],
    );
    expect(isWhiteKey(12), isTrue);
  });

  testWidgets('says the chord and its notes to screen readers', (tester) async {
    await pump(tester, PianoKeyboard(chord: 'Cm7/G'));
    expect(
      find.bySemanticsLabel('Cm7/G on the piano: G, C, Eb, G, Bb'),
      findsOneWidget,
    );
  });

  testWidgets('a chord it does not know: a plain keyboard', (tester) async {
    await pump(tester, PianoKeyboard(chord: 'N.C.'));
    expect(find.bySemanticsLabel('Piano keyboard'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a key gives its number', (tester) async {
    final tapped = <int>[];
    await pump(tester, PianoKeyboard(chord: 'Bb', onKeyTap: tapped.add));
    final box = find.byType(PianoKeyboard);
    final size = tester.getSize(box);
    final whites = [
      for (var k = 0; k <= 23; k++)
        if (isWhiteKey(k)) k,
    ];
    // The D above middle C (key 14), low on the key.
    final dX = (whites.indexOf(14) + 0.5) * size.width / whites.length;
    await tester.tapAt(tester.getTopLeft(box) + Offset(dX, size.height * 0.9));
    expect(tapped, [14]);
  });

  testWidgets('taller keys, or compact ones', (tester) async {
    await pump(tester, PianoKeyboard(chord: 'C'));
    final tall = tester.getSize(find.byType(PianoKeyboard)).height;
    await pump(tester, PianoKeyboard(chord: 'C', compact: true));
    final short = tester.getSize(find.byType(PianoKeyboard)).height;
    expect(short, lessThan(tall));
    expect(short, inInclusiveRange(48, 90));
    expect(tall, inInclusiveRange(110, 200));
  });

  testWidgets('from a ChordInfo, with a style', (tester) async {
    await pump(
      tester,
      PianoKeyboard.info(
        chordInfo('B13')!,
        showNoteNames: false,
        style: const PianoKeyboardStyle(rootColor: Colors.red),
      ),
    );
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('note chips: name, part, and the key colour', (tester) async {
    await pump(
      tester,
      ChordNoteChips(
        chordInfo('Cm/G')!,
        style: const PianoKeyboardStyle(
          rootColor: Colors.red,
          toneColor: Colors.amber,
          bassColor: Colors.blue,
        ),
      ),
    );
    expect(find.byType(ChordNoteChip), findsNWidgets(4));
    expect(find.text('Eb'), findsOneWidget);
    expect(find.text('b3rd'), findsOneWidget);
    expect(find.text('bass'), findsOneWidget);
    Color dot(int i) {
      final chip = find.byType(ChordNoteChip).at(i);
      final circle = tester
          .widgetList<Container>(
            find.descendant(of: chip, matching: find.byType(Container)),
          )
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.shape == BoxShape.circle);
      return circle.color!;
    }

    expect(dot(0), Colors.blue); // G, the bass
    expect(dot(1), Colors.red); // C, the root
    expect(dot(2), Colors.amber); // Eb
  });

  /// Where key [key] is on a two-octave keyboard, low on white keys and
  /// high on black ones.
  Offset at(WidgetTester tester, int key) {
    final box = find.byType(PianoKeyboard);
    final size = tester.getSize(box);
    final whites = [
      for (var k = 0; k <= 23; k++)
        if (isWhiteKey(k)) k,
    ];
    final w = size.width / whites.length;
    final x = isWhiteKey(key)
        ? (whites.indexOf(key) + 0.5) * w
        : (whites.indexOf(key - 1) + 1) * w;
    final y = size.height * (isWhiteKey(key) ? 0.9 : 0.3);
    return tester.getTopLeft(box) + Offset(x, y);
  }

  testWidgets('several fingers at once; each let go in turn', (tester) async {
    final events = <String>[];
    await pump(
      tester,
      PianoKeyboard(
        chord: 'C',
        onKeyTap: (k) => events.add('down $k'),
        onKeyRelease: (k) => events.add('up $k'),
      ),
    );
    final c = await tester.startGesture(at(tester, 0), pointer: 1);
    final e = await tester.startGesture(at(tester, 4), pointer: 2);
    final g = await tester.startGesture(at(tester, 7), pointer: 3);
    expect(events, ['down 0', 'down 4', 'down 7']);
    await e.up();
    await c.up();
    await g.cancel();
    expect(events.skip(3), ['up 4', 'up 0', 'up 7']);
  });

  testWidgets('a finger slides from key to key', (tester) async {
    final events = <String>[];
    await pump(
      tester,
      ListView(
        children: [
          PianoKeyboard(
            chord: 'C',
            onKeyTap: (k) => events.add('down $k'),
            onKeyRelease: (k) => events.add('up $k'),
          ),
        ],
      ),
    );
    final finger = await tester.startGesture(at(tester, 0));
    await finger.moveTo(at(tester, 2));
    await finger.moveTo(at(tester, 4));
    await finger.up();
    expect(events, ['down 0', 'up 0', 'down 2', 'up 2', 'down 4', 'up 4']);
  });

  testWidgets('marks pressed keys: right notes, and wrong ones', (
    tester,
  ) async {
    const right = Color(0xFF00AA00), wrong = Color(0xFFDD0000);
    const ring = Color(0xFFFFFFFF);
    const style = PianoKeyboardStyle(pressedColor: right, wrongColor: wrong);
    // E (key 4) is in C major; C# (key 1) isn't. G an octave up (19) is.
    await pump(
      tester,
      PianoKeyboard(chord: 'C', pressedKeys: const {1, 4, 19}, style: style),
    );
    expect(
      find.byType(PianoKeyboard),
      paints
        // White keys first, then black ones; each mark on a white ring.
        ..circle(color: ring)
        ..circle(color: right)
        ..circle(color: ring)
        ..circle(color: right)
        ..circle(color: ring)
        ..circle(color: wrong),
    );

    // No chord: nothing is wrong.
    await pump(
      tester,
      PianoKeyboard(chord: 'N.C.', pressedKeys: const {1}, style: style),
    );
    expect(
      find.byType(PianoKeyboard),
      paints
        ..circle(color: ring)
        ..circle(color: right),
    );
  });

  testWidgets('fades to a new chord, unless told not to', (tester) async {
    await pump(tester, PianoKeyboard(chord: 'C'));
    await pump(tester, PianoKeyboard(chord: 'G'));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    await pump(
      tester,
      PianoKeyboard(chord: 'Am', animationDuration: Duration.zero),
    );
    expect(tester.hasRunningAnimations, isFalse);

    // The same chord again: nothing to fade.
    await pump(
      tester,
      PianoKeyboard(chord: 'Am', animationDuration: Duration.zero),
    );
    await pump(tester, PianoKeyboard(chord: 'Am'));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('note chips can be tapped, to play a note', (tester) async {
    final tapped = <ChordNote>[];
    await pump(tester, ChordNoteChips(chordInfo('Am')!, onNoteTap: tapped.add));
    await tester.tap(find.text('C'));
    expect(tapped.single.name, 'C');
    expect(tapped.single.midi, 60);
    expect(tapped.single.role, ChordRole.flatThird);

    // Without onNoteTap, chips aren't buttons.
    await pump(tester, ChordNoteChips(chordInfo('Am')!));
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('an octave down: keys below 0', (tester) async {
    final tapped = <int>[];
    await pump(
      tester,
      PianoKeyboard(chord: 'Am', octave: -1, onKeyTap: tapped.add),
    );
    // The first key is now the C an octave below key 0.
    final box = find.byType(PianoKeyboard);
    final size = tester.getSize(box);
    await tester.tapAt(
      tester.getTopLeft(box) + Offset(size.width / 28, size.height * 0.9),
    );
    expect(tapped, [-12]);
    expect(firstKeyMidi + tapped.single, 36); // C2
  });

  test('names fit their keys in large text, never cut short', () {
    for (final scale in [1.0, 2.0, 3.0]) {
      for (final name in ['C', 'Db', 'F#', 'Bbb', 'C##']) {
        final p = keyLabel(
          name,
          const TextStyle(fontSize: 12),
          TextScaler.linear(scale),
          20,
        );
        expect(p.width, lessThanOrEqualTo(20), reason: '$name at $scale');
        expect(p.didExceedMaxLines, isFalse, reason: '$name at $scale');
        expect(p.plainText, name);
        p.dispose();
      }
    }
    // Room enough: as large as the text settings ask.
    final big = keyLabel(
      'C',
      const TextStyle(fontSize: 12),
      const TextScaler.linear(2),
      200,
    );
    expect(big.height, greaterThan(20));
    big.dispose();
  });

  testWidgets('keys held are let go if the keyboard stops being played', (
    tester,
  ) async {
    final events = <String>[];
    Widget keyboard({required bool playable}) => PianoKeyboard(
      chord: 'C',
      onKeyTap: playable ? (k) => events.add('down $k') : null,
      onKeyRelease: playable ? (k) => events.add('up $k') : null,
    );
    await pump(tester, keyboard(playable: true));
    final finger = await tester.startGesture(at(tester, 4));
    await pump(tester, keyboard(playable: false));
    expect(events, ['down 4', 'up 4']);
    await finger.up();
    expect(events, ['down 4', 'up 4']); // Not let go twice.
  });

  testWidgets('keys held are let go if the keyboard goes away', (tester) async {
    final events = <String>[];
    await pump(
      tester,
      PianoKeyboard(
        chord: 'C',
        onKeyTap: (k) => events.add('down $k'),
        onKeyRelease: (k) => events.add('up $k'),
      ),
    );
    final finger = await tester.startGesture(at(tester, 7));
    await pump(tester, const SizedBox());
    expect(events, ['down 7', 'up 7']);
    await finger.up();
    expect(events, ['down 7', 'up 7']);
  });

  testWidgets('a finger sliding off the keys lets go; back on, plays', (
    tester,
  ) async {
    final events = <String>[];
    await pump(
      tester,
      Column(
        children: [
          PianoKeyboard(
            chord: 'C',
            onKeyTap: (k) => events.add('down $k'),
            onKeyRelease: (k) => events.add('up $k'),
          ),
        ],
      ),
    );
    final box = find.byType(PianoKeyboard);
    final finger = await tester.startGesture(at(tester, 4));
    await finger.moveTo(tester.getBottomLeft(box) + const Offset(40, 200));
    expect(events, ['down 4', 'up 4']);
    await finger.moveTo(at(tester, 7));
    expect(events, ['down 4', 'up 4', 'down 7']);
    await finger.up();
    expect(events, ['down 4', 'up 4', 'down 7', 'up 7']);
  });

  testWidgets('a chord it does not know, an octave up', (tester) async {
    final tapped = <int>[];
    await pump(
      tester,
      PianoKeyboard(chord: 'N.C.', octave: 1, onKeyTap: tapped.add),
    );
    final box = find.byType(PianoKeyboard);
    final size = tester.getSize(box);
    await tester.tapAt(
      tester.getTopLeft(box) + Offset(size.width / 28, size.height * 0.9),
    );
    expect(tapped, [12]); // The C an octave up from key 0: middle C.
    expect(() => PianoKeyboard(chord: 'N.C.', octave: 6), throwsRangeError);
  });
}
