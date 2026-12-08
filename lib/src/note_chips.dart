import 'package:material_ui/material_ui.dart';

import 'chord_notes.dart';
import 'style.dart';

/// One note of a chord, as a key to the keyboard's colours: a dot in the
/// colour its key is lit in, its name, and its part in the chord ("Eb
/// b3rd", "B bass", "C root").
class ChordNoteChip extends StatelessWidget {
  final ChordNote note;

  /// The keyboard's style, for the same colours.
  final PianoKeyboardStyle style;

  /// The chip was tapped: to play its note, say. Null: it can't be tapped.
  final VoidCallback? onTap;

  /// The words for its part in the chord, for another language.
  final PianoChordLabels labels;

  const ChordNoteChip(
    this.note, {
    super.key,
    this.style = const PianoKeyboardStyle(),
    this.onTap,
    this.labels = const PianoChordLabels(),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shape = BorderRadius.circular(12);
    final chip = Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: noteColor(style.resolve(context), note),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            note.name,
            style: TextStyle(
              fontFamily: style.labelFontFamily,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            labels.role(note.role),
            style: theme.textTheme.bodySmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: shape,
        child: onTap == null
            ? chip
            : InkWell(borderRadius: shape, onTap: onTap, child: chip),
      ),
    );
  }
}

/// Every note of [info] as a [ChordNoteChip], wrapping onto more lines as
/// needed.
class ChordNoteChips extends StatelessWidget {
  final ChordInfo info;
  final PianoKeyboardStyle style;

  /// A chip was tapped, with its note: play [ChordNote.midi], say. Null:
  /// the chips can't be tapped.
  final ValueChanged<ChordNote>? onNoteTap;

  /// The words for the notes' parts in the chord, for another language.
  final PianoChordLabels labels;

  const ChordNoteChips(
    this.info, {
    super.key,
    this.style = const PianoKeyboardStyle(),
    this.onNoteTap,
    this.labels = const PianoChordLabels(),
  });

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final n in info.notes)
        ChordNoteChip(
          n,
          style: style,
          labels: labels,
          onTap: onNoteTap == null ? null : () => onNoteTap!(n),
        ),
    ],
  );
}
