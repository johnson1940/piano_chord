## 0.2.1

* Show the example screenshots near the top of the README using absolute
  image URLs, so they can render on pub.dev.
* Add direct GitHub repository and issue tracker links to the README.

## 0.2.0

* Octaves and inversions: `chordInfo(chord, inversion:, open:, octave:)`,
  and on `PianoKeyboard(chord:)` too. `chordVoicings` lists every way to
  play a chord, all on the same keys. `ChordInfo.voicing` says which, in
  words. `ChordNote.octave`: middle C is C4. Keys can now be below 0, an
  octave down.
* A new look: ivory keys, raised black keys casting shadows, pressed keys
  going down, a case with a strip of felt, and octave labels on the Cs
  (`showOctaves`). `PianoKeyboardStyle`: `frameColor` and `feltColor`.
* Colours: the root now takes `primary`'s hue and the bass `tertiary`'s,
  made vivid so they stand out in light and dark themes; note names are
  dark or white, whichever reads better. Names use the surrounding text's
  font unless `labelFontFamily` is set.
* `transposeChord`: a chord moved up or down, with its new root named as
  musicians usually write it, and a slash chord's bass kept in its place.
* `chordsForKeys`: the chords some keys or MIDI notes make, most likely
  first, inversions and chords over a bass note included.
* `PianoKeyboard`:
  * `onKeyRelease`, and several fingers at once: each is followed, and a
    finger can slide along the keys. A finger on the keyboard no longer
    scrolls the list it is in, and `onKeyTap` is called as soon as it
    touches.
  * `pressedKeys`: marks the keys being played, right notes and wrong ones.
  * The keys fade from one chord's colours to the next
    (`animationDuration`).
* `PianoKeyboardStyle`: `pressedColor` (a green) and `wrongColor`.
  `KeyColors` has `pressed`, `wrong`, `frame` and `felt`.
* `ChordNoteChips(onNoteTap:)` and `ChordNoteChip(onTap:)`: tap a note, to
  play it.
* The example lights a chord's notes in time, all at once or one by one,
  ready for a sound engine.

* 12 more chord types: 6/9, m6/9, m11, m13, maj13, mmaj9, 9sus4, 13sus4,
  7b5, 7#11, maj7#11 and add11, with their usual other spellings (C69,
  Cmin11, CΔ13, C9sus...). 40 in all.
* Chords as people write them: lowercase roots (`cm`, `bb` is B flat),
  spaces (`C m7`), brackets (`C7(b9)`, `C(add9)`) and the words maj, min,
  sus, add, dim, aug, ma and mi in any case (`CMaj7`, `Cmi7`).
* `chordsForKeys` knows a 7th chord (or 9th, 11th, 13th) without its 5th:
  C, E and Bb are C7. Power chords aren't offered over a bass note of
  their own (no E5/C), and a bass after a slash is written as most would
  (Eaug/C, not Eaug/B#).
* Dominant chords are named so: "C dominant 7th", not "C 7th".
* `PianoChordLabels`: every word the package shows or says, in English,
  to be put in another language: extend it and pass it as `labels:` to
  `PianoKeyboard`, `ChordNoteChips` and `ChordNoteChip`.
* Screen readers read each key on its own, low to high ("E flat 4, flat
  3rd"), pressed keys as selected, and can play a key with a double tap.
  The keyboard as a whole is read as the chord and its notes.
* `ChordInfo.type` (`'m7'` for Cm7, Cmin7 or C-7) and `ChordInfo.root`.
* `ChordInfo` and `PianoKeyboardStyle` are equal (`==`) when they hold the
  same.

### Breaking changes

* `ChordNote.role` is a `ChordRole`, not a string: `ChordRole.flatThird`,
  with its `step` (3), `alter` (-1) and short `label` ('b3rd'). Compare
  with `ChordRole` values, or show `role.label`.
* Labels are all lowercase: 'root' and 'bass', not 'Root' and 'Bass'.
* `ChordNote(key, name, role)` takes the role and no longer `isRoot` or
  `isBass`; they are worked out from it.
* `ChordInfo`'s constructor has no `name` (it is worked out, by
  `PianoChordLabels`) and needs `type`. `chordInfo` is still the way to
  make one.

### Fixes

* Extended chord inversions put the selected chord tone at the bottom,
  including when it starts more than an octave above the root.
* The example keeps a key pressed until the last finger on it lifts.

* Note names on keys are never cut short in large text (Db showed as D):
  they shrink to fit.
* Keys held down are let go (`onKeyRelease`) when the keyboard stops being
  played or goes away, so no note is left sounding.
* A finger sliding off the keyboard lets go of its key, and plays again
  when it slides back on.
* ♯ and ♭ work in chord types too: C7♯9, Cm7♭5.
* `octave` can't put keys outside MIDI 0 to 127: it throws a `RangeError`
  saying so.
* A chord `PianoKeyboard` doesn't know is shown in the `octave` asked for.
* `chordsForKeys` lists chords in the same order, whatever order the keys
  come in.

## 0.1.0

* First release.
* `chordInfo`: a chord's notes, spelled for the chord, with their parts in
  it, piano keys and MIDI notes. Slash chords and 28 chord types, with
  common other spellings.
* `PianoKeyboard`: the chord's keys lit and named, with key taps.
* `ChordNoteChips` / `ChordNoteChip`: the notes, as a key to the colours.
* `PianoKeyboardStyle`: colours and font.
