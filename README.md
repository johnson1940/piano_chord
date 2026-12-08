# piano_chord

Show any chord on a piano keyboard in Flutter, with every note spelled
the way musicians write it.

| Cm7/G in root position | Cm7/G in 3rd inversion |
| --- | --- |
| ![Cm7/G in root position with the highlighted keys and note names](https://raw.githubusercontent.com/johnson1940/piano_chord/main/doc/screenshots/root_position.jpg) | ![Cm7/G in 3rd inversion with B flat above the G bass](https://raw.githubusercontent.com/johnson1940/piano_chord/main/doc/screenshots/third_inversion.jpg) |

[GitHub repository](https://github.com/johnson1940/piano_chord) · [Report an issue](https://github.com/johnson1940/piano_chord/issues)

## The problem

Apps that teach or show chords need to answer one question: *which keys do
I press for this chord?* Answering it well is harder than it looks.

- **Spelling.** The simple way, picking note names from a fixed list of
  sharps, turns Cm into C, D#, G. A musician writes C, Eb, G, and sheet music
  does too. C# major needs an E#, and Cdim7 a Bbb, which a fixed list can't
  give at all.
- **The many ways chords are written.** The same chord appears as Cmaj7,
  CM7, CΔ or Cma7, and a minor 7th as Cm7, C-7 or Cmin7. Slash chords
  (D/F#) add a separate bass note.
- **More than one shape.** A chord can be played in root position, in
  several inversions, spread open, and in any octave.
- **Drawing a piano.** Drawing a keyboard that looks right, scales to any
  width, takes several fingers at once and works with screen readers takes
  a lot of custom code.
- **The other way round.** A learner presses some keys and wants to know
  what chord that is.

Without a package for it, every app has to solve all of this itself.

## Our solution

`piano_chord` solves all of them in one package. Give it a chord symbol
and it works out every note from music theory, then draws it on a
keyboard:

```dart
PianoKeyboard(chord: 'Cm7/G')
```

For Cm7/G, the keyboard lights G in the bass, then C, Eb, G and Bb. The
root is in a deeper colour, the bass in a colour of its own, and each note
is named with its part in the chord.

- **Right spelling, every time.** Notes come from the chord's theory, not
  from a list: Cm has Eb, C# has E#, Cdim7 has Bbb.
- **Understands chords as people write them.** 40 chord types, with their
  common spellings, slash chords, ♯ and ♭.
- **Every shape.** Inversions, open voicings and octaves from one call.
- **A real keyboard.** It looks like a piano, follows your theme, can be
  played with several fingers, and screen readers can use it.
- **Works both ways.** `chordsForKeys` names the chord a set of keys makes.
- **Light.** No dependencies besides Flutter and `material_ui`, and no
  platform code.

**Who it's for:**

- chord-learning and piano-practice apps
- songbook, lyrics and chord-sheet apps that show how to play each chord
- music theory, ear-training and teaching tools
- MIDI apps that show or name what is being played

## Features

- **Correct spelling.** Cm has `Eb`, not `D#`. C# has `E#`, and Cdim7 has
  `Bbb`.
- **40 chord types**, written however people write them: `CM7`, `CΔ`,
  `C-7`, `Cmin7`, `C°`, `Bø`, `C7(b9)`, `C♯m7♭5`, `cm`.
- **Slash chords** such as `D/F#`, with the bass note in its own colour.
- **Inversions, open voicings and octaves**, all from one call.
- **Playable.** Multi-touch, sliding between keys, key-down and key-up
  callbacks, and marks for right and wrong notes.
- **Chord recognition.** `chordsForKeys` names the chord that a set of keys
  makes.
- **Transposition** that keeps the spelling right: `D/F#` up a tone is
  `E/G#`.
- **Themed and animated.** Colours come from your `Theme`, and keys fade
  from one chord to the next.
- **Accessible.** Screen readers announce every key, and a double tap plays
  it.
- **Translatable.** Every label can be replaced.
- **Lightweight.** Depends only on Flutter and `material_ui`, with no
  platform code.

## Installation

```yaml
dependencies:
  piano_chord: ^0.2.1
```

```dart
import 'package:piano_chord/piano_chord.dart';
```

## Usage

### Show a chord

```dart
PianoKeyboard(chord: 'Am7')
```

The keyboard fills the width it is given, and its height follows from the
key width. It is two octaves wide, or three when the chord needs it. If
the chord isn't recognised, the keyboard is shown with no keys lit.

| Parameter           | Default  | Description                                       |
| ------------------- | -------- | ------------------------------------------------- |
| `chord`             | required | The chord symbol, e.g. `'Cm7/G'`.                 |
| `inversion`         | `0`      | Which chord note is lowest: 0 is root position.   |
| `open`              | `false`  | Raises the second-lowest note an octave.          |
| `octave`            | `0`      | Moves the chord up or down whole octaves.         |
| `showNoteNames`     | `true`   | Writes note names on the lit keys.                |
| `showOctaves`       | `true`   | Labels each C with its octave (C3, C4).           |
| `compact`           | `false`  | Shorter keys, for small previews.                 |
| `onKeyTap`          | `null`   | Called with the key number when a key goes down.  |
| `onKeyRelease`      | `null`   | Called when the key comes up.                     |
| `pressedKeys`       | `{}`     | Keys to mark as being played.                     |
| `animationDuration` | 250 ms   | Fade between chords. `Duration.zero` turns it off. |
| `style`             | theme    | Colours and font, see [Styling](#styling).        |
| `labels`            | English  | Words shown and spoken, see [Localization](#localization). |

To show a chord you have already worked out, use
`PianoKeyboard.info(chordInfo('Am7')!)`.

### Get the notes of a chord

```dart
final info = chordInfo('Cm7/G')!;

info.name;      // 'C minor 7th, G in the bass'
info.type;      // 'm7'
info.root.name; // 'C'
info.keys;      // [7, 12, 15, 19, 22]
info.midiNotes; // [55, 60, 63, 67, 70]

for (final note in info.notes) {
  note.name;       // 'G', 'C', 'Eb', 'G', 'Bb'
  note.role.label; // 'bass', 'root', 'b3rd', '5th', 'b7th'
}

chordInfo('Hello'); // null
```

- **Keys** count semitones from the left-hand C. Key 0 is the C below
  middle C (MIDI 48, `firstKeyMidi`), so `firstKeyMidi + key` is the MIDI
  note.
- **`note.role`** is a `ChordRole` such as `ChordRole.flatThird`. It has a
  `step` (3), an `alter` (−1) and a short `label` ('b3rd'). Use `isRoot`
  and `isBass` for the common checks.
- **`note.octave`** follows scientific pitch notation, in which middle C is
  C4.
- **Equality.** `ChordInfo` values compare equal (`==`) when they hold the
  same chord.

### Inversions, voicings and octaves

```dart
chordInfo('C', inversion: 1)!.keys;    // [4, 7, 12]  E G C
chordInfo('C', open: true)!.keys;      // [0, 7, 16]  C G E
chordInfo('C', octave: 1)!.midiNotes;  // [60, 64, 67]
chordInfo('C', inversion: 1)!.voicing; // '1st inversion'

// Every inversion, then the open root position, drawn on the same keys.
for (final v in chordVoicings('C')) {
  PianoKeyboard.info(v);
}
```

A slash chord's bass always stays at the bottom. An octave that would go
outside MIDI 0–127 throws a `RangeError`.

### Transpose

```dart
transposeChord('Cm7/G', 2);           // 'Dm7/A'
transposeChord('D/F#', 2);            // 'E/G#'
transposeChord('C', 1);               // 'Db'
transposeChord('Am', 4);              // 'C#m'
transposeChord('C', 1, sharps: true); // 'C#'
```

New roots are named the usual way: D♭ and A♭ for major chords, C♯ and G♯
for minor ones. Pass `sharps: true` or `sharps: false` to force sharps or
flats. The chord type is kept as written.

### Recognise a chord

```dart
chordsForKeys([0, 4, 7]);        // ['C']
chordsForKeys([4, 7, 12]);       // ['C/E', ...]
chordsForKeys([57, 60, 64, 67]); // ['Am7', 'C6/A', ...]
chordsForKeys([0, 4, 10]);       // ['C7']  (5th left out)
```

Pass key numbers or MIDI notes; the order doesn't matter. The most likely
chord comes first:

1. root position
2. inversions
3. 7th chords without their 5th
4. chords over a separate bass note

### Play it

```dart
final held = <int>{};

PianoKeyboard(
  chord: 'C',
  pressedKeys: held,
  onKeyTap: (key) {
    setState(() => held.add(key));
    startNote(firstKeyMidi + key);
  },
  onKeyRelease: (key) {
    setState(() => held.remove(key));
    stopNote(firstKeyMidi + key);
  },
)
```

- **Multi-touch.** Each finger is tracked on its own, so a chord can be
  held down.
- **Sliding.** A finger sliding along the keys lets go of one key and
  presses the next.
- **No stuck notes.** Keys are always released when the finger leaves the
  keyboard or the widget is removed.
- **No scrolling.** A finger on the keyboard doesn't scroll the list the
  keyboard is in.
- **Marks.** Pressed keys that belong to the chord are marked in
  `pressedColor`; others are marked in `wrongColor`.

`pressedKeys` can come from anywhere, for example a MIDI keyboard. Pass the
same set to `chordsForKeys` to name what is being played.

### Note chips

`ChordNoteChips` shows a row of chips, one per note, as a legend for the
keyboard's colours.

```dart
ChordNoteChips(
  info,
  onNoteTap: (note) => play(note.midi),
)
// ● G bass   ● C root   ● Eb b3rd   ● G 5th   ● Bb b7th
```

## Styling

By default the colours come from your app's `Theme`:

| Notes       | Colour                         |
| ----------- | ------------------------------ |
| root        | the hue of `primary`           |
| bass        | the hue of `tertiary`          |
| other notes | a light tint of the root colour |

These colours are made bright enough to stand out on both white and black
keys, in light and dark themes. Note names switch between dark and white
so they stay readable.

```dart
PianoKeyboard(
  chord: 'G',
  style: const PianoKeyboardStyle(
    rootColor: Colors.deepOrange,
    toneColor: Colors.amber,
    bassColor: Colors.indigo,
    frameColor: Color(0xFF2B1D16),
    feltColor: Color(0xFF8E1B1B),
  ),
)
```

| Property          | What it colours                          |
| ----------------- | ---------------------------------------- |
| `rootColor`       | The root note                            |
| `toneColor`       | The other chord notes                    |
| `bassColor`       | The bass note of a slash chord           |
| `whiteKeyColor`   | Unlit white keys                         |
| `blackKeyColor`   | Unlit black keys                         |
| `borderColor`     | The front edge of the white keys         |
| `labelColor`      | Note names on light keys                 |
| `labelFontFamily` | The font of the note names               |
| `pressedColor`    | The mark on a correctly pressed key      |
| `wrongColor`      | The mark on a key that isn't in the chord |
| `frameColor`      | The case around the keys                 |
| `feltColor`       | The felt strip along the top             |

Pass the same style to `ChordNoteChips` so the dots match the keys.

## Accessibility

- **The whole keyboard.** TalkBack and VoiceOver read it as the chord and
  its notes: "Cm7/G on the piano: G, C, Eb, G, Bb".
- **Each key, low to high.** Keys in the chord are read with their part,
  e.g. "E flat 4, flat 3rd"; other keys by name, e.g. "C sharp 3".
- **Pressed keys** are announced as selected.
- **Playing.** When the keyboard is playable, a double tap plays a key:
  `onKeyTap` fires, then `onKeyRelease` a moment later.

## Localization

All text the package shows or speaks comes from `PianoChordLabels`. To
translate it, extend the class and override what you need:

```dart
class FrenchLabels extends PianoChordLabels {
  const FrenchLabels();

  @override
  String role(ChordRole role) => switch (role) {
    ChordRole.root => 'fondamentale',
    ChordRole.bass => 'basse',
    _ => super.role(role),
  };
}

PianoKeyboard(chord: 'Am7', labels: const FrenchLabels())
ChordNoteChips(info, labels: const FrenchLabels())
const FrenchLabels().chordName(info) // instead of info.name
```

| Method                                | Used for                       |
| ------------------------------------- | ------------------------------ |
| `chordName`, `typeName`               | Chord names: "A minor 7th"     |
| `voicing`                             | "Root position", "1st inversion" |
| `role`                                | Chip labels: "root", "b3rd"    |
| `spokenRole`, `spokenNote`, `key`, `keyboard` | Screen reader text     |

## Sound

> **Coming soon: our own piano sound engine.** It will play every chord
> and key with realistic piano sound, and will plug straight into
> `piano_chord`.

Until then, this package draws and recognises chords but doesn't make
sound. To play notes, connect it to any audio or MIDI package:

- play `info.midiNotes` for the whole chord
- start `firstKeyMidi + key` in `onKeyTap`
- stop it in `onKeyRelease`

The example app includes a small player in
[`example/lib/chord_playback.dart`](example/lib/chord_playback.dart). It
plays chords all at once or note by note, and sends the notes to any sound
engine through a `NoteOutput` interface.

## Supported chords

Any root from A to G, with ♯ or ♭ (`#` and `b` work too), followed by one of
these types. Add `/X` for a slash chord.

| Type      | Name               | Also written as        |
| --------- | ------------------ | ---------------------- |
| *(none)*  | major              | `maj`, `M`             |
| `m`       | minor              | `min`, `mi`, `-`       |
| `5`       | power chord        |                        |
| `6`       | 6th                |                        |
| `m6`      | minor 6th          | `min6`, `mi6`          |
| `6/9`     | 6/9                | `69`, `6add9`          |
| `m6/9`    | minor 6/9          | `m69`                  |
| `7`       | dominant 7th       |                        |
| `maj7`    | major 7th          | `M7`, `ma7`, `Δ`, `Δ7` |
| `m7`      | minor 7th          | `min7`, `mi7`, `-7`    |
| `mmaj7`   | minor major 7th    | `mM7`                  |
| `9`       | dominant 9th       |                        |
| `maj9`    | major 9th          | `M9`, `ma9`, `Δ9`      |
| `m9`      | minor 9th          | `min9`, `mi9`          |
| `mmaj9`   | minor major 9th    | `mM9`                  |
| `11`      | dominant 11th      |                        |
| `m11`     | minor 11th         | `min11`, `mi11`, `-11` |
| `13`      | dominant 13th      |                        |
| `m13`     | minor 13th         | `min13`, `mi13`, `-13` |
| `maj13`   | major 13th         | `M13`, `ma13`, `Δ13`   |
| `add9`    | add 9              |                        |
| `add2`    | add 2              | `2`                    |
| `add11`   | add 11             |                        |
| `madd9`   | minor add 9        |                        |
| `sus2`    | suspended 2nd      |                        |
| `sus4`    | suspended 4th      | `sus`                  |
| `7sus2`   | 7th suspended 2nd  |                        |
| `7sus4`   | 7th suspended 4th  | `7sus`                 |
| `9sus4`   | 9th suspended 4th  | `9sus`                 |
| `13sus4`  | 13th suspended 4th | `13sus`                |
| `aug`     | augmented          | `+`                    |
| `aug7`    | augmented 7th      | `+7`, `7#5`, `7+5`     |
| `dim`     | diminished         | `°`, `o`               |
| `dim7`    | diminished 7th     | `°7`, `o7`             |
| `m7b5`    | half-diminished    | `ø`, `ø7`, `m7-5`, `min7b5` |
| `7b5`     | 7th flat 5         | `7-5`                  |
| `7b9`     | 7th flat 9         |                        |
| `7#9`     | 7th sharp 9        |                        |
| `7#11`    | 7th sharp 11       | `7+11`                 |
| `maj7#11` | major 7th sharp 11 | `M7#11`, `Δ7#11`, `Δ#11` |

The parser also handles:

- spaces (`C m7`)
- brackets (`C7(b9)`)
- lowercase roots (`bb` is B♭)
- words in any case (`CMaj7`)

As usual in chord symbols, `M` means major and `m` means minor.

## Example

The [example app](example/) lets you:

- type or pick a chord
- choose its octave and voicing
- transpose it
- light its notes all at once or one by one
- play the keys to see which chord they make

To run it:

```sh
cd example
flutter run
```

## Contributing

Contributions are always welcome, from anyone. You can help by:

- reporting a bug, or a chord that is spelled or named wrongly
- suggesting a feature or a chord type that is missing
- improving the documentation or translating the labels
- sending a pull request with a fix or a new feature

Before sending a pull request, please check that these pass:

```sh
dart format .
flutter analyze
flutter test
```

Please add a test for any change in what the package does. Not sure where
to start? Open an issue and ask.

## License

See [LICENSE](LICENSE).
