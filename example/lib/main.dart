import 'package:material_ui/material_ui.dart';
import 'package:piano_chord/piano_chord.dart';

import 'chord_playback.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'piano_chord',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.deepPurple,
      brightness: Brightness.dark,
    ),
    home: const ChordPage(),
  );
}

class ChordPage extends StatefulWidget {
  const ChordPage({super.key});

  @override
  State<ChordPage> createState() => _ChordPageState();
}

class _ChordPageState extends State<ChordPage> {
  static const examples = [
    'C', 'Am', 'F', 'G7', 'Cm', 'F#m', 'Bb', 'Dsus4', //
    'Ebmaj7', 'D/F#', 'Cm7/G', 'Bdim', 'Caug', 'A9', 'B13',
  ];
  static const _names = [
    'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B', //
  ];

  /// Plays chords in time, lighting their keys. Silent until it is given a
  /// sound engine (see [NoteOutput]).
  final _playback = ChordPlayback();
  final _chord = TextEditingController(text: 'Cm7/G');

  /// How many fingers are holding each key.
  final _held = <int, int>{};

  /// The keys of the last thing played: every key pressed since no key was
  /// held.
  final _played = <int>{};

  /// The keys sounding as a chord or its notes are played.
  Set<int> _sounding = const {};

  /// Between one note and the next, playing them one by one.
  double _gapMs = 300;

  /// Octaves up (or down) from the usual place, and which way of playing
  /// the chord (see [chordVoicings]).
  int _octave = 0, _voicing = 0;

  void _onSounding(Set<int> midiNotes) {
    if (!mounted) return;
    setState(() => _sounding = {for (final m in midiNotes) m - firstKeyMidi});
  }

  void _playChord(ChordInfo info) =>
      _playback.playChord(info.midiNotes, onSounding: _onSounding);

  void _playNotes(ChordInfo info) => _playback.playNotes(
    info.midiNotes,
    gap: Duration(milliseconds: _gapMs.round()),
    onSounding: _onSounding,
  );

  void _playNote(ChordNote note) =>
      _playback.playNotes([note.midi], onSounding: _onSounding);

  @override
  void dispose() {
    _chord.dispose();
    super.dispose();
  }

  void _show(String chord) {
    _playback.stopAll();
    setState(() {
      _chord.text = chord;
      _sounding = const {};
    });
  }

  void _setOctave(int octave) {
    _playback.stopAll();
    setState(() {
      _octave = octave;
      _sounding = const {};
    });
  }

  void _setVoicing(int voicing) {
    _playback.stopAll();
    setState(() {
      _voicing = voicing;
      _sounding = const {};
    });
  }

  void _transpose(int semitones) {
    final moved = transposeChord(_chord.text, semitones);
    if (moved != null) _show(moved);
  }

  void _press(int key) {
    final fingers = _held[key] ?? 0;
    if (fingers > 0) {
      _held[key] = fingers + 1;
      return;
    }
    _playback.start(firstKeyMidi + key);
    setState(() {
      if (_held.isEmpty) _played.clear();
      _held[key] = 1;
      _played.add(key);
    });
  }

  void _release(int key) {
    final fingers = _held[key];
    if (fingers == null) return;
    if (fingers > 1) {
      _held[key] = fingers - 1;
      return;
    }
    _playback.stop(firstKeyMidi + key);
    if (mounted) {
      setState(() => _held.remove(key));
    } else {
      _held.remove(key);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final voicings = chordVoicings(_chord.text, octave: _octave);
    final voicing = voicings.isEmpty
        ? 0
        : _voicing.clamp(0, voicings.length - 1);
    final info = voicings.isEmpty ? null : voicings[voicing];
    return Scaffold(
      appBar: AppBar(title: const Text('piano_chord')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            controller: _chord,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.music_note),
              labelText: 'Chord',
              hintText: 'G, Am7, D/F#...',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() => _voicing = 0),
          ),
          const SizedBox(height: 16),
          _ChordHeader(
            chord: _chord.text,
            info: info,
            onTranspose: info == null ? null : _transpose,
          ),
          const SizedBox(height: 16),
          Card.outlined(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('Octave', style: theme.textTheme.labelLarge),
                      const Spacer(),
                      IconButton.outlined(
                        tooltip: 'Octave down',
                        icon: const Icon(Icons.keyboard_arrow_down),
                        onPressed: _octave > -2
                            ? () => _setOctave(_octave - 1)
                            : null,
                      ),
                      SizedBox(
                        width: 56,
                        child: Text(
                          // Where the keyboard starts: C3, with no change.
                          'C${3 + _octave}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: 'Octave up',
                        icon: const Icon(Icons.keyboard_arrow_up),
                        onPressed: _octave < 2
                            ? () => _setOctave(_octave + 1)
                            : null,
                      ),
                    ],
                  ),
                  if (voicings.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Play it as', style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (i, v) in voicings.indexed)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(v.voicing),
                                selected: i == voicing,
                                onSelected: (_) => _setVoicing(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  info == null
                      ? PianoKeyboard(
                          chord: _chord.text,
                          octave: _octave,
                          pressedKeys: _held.keys.toSet(),
                          onKeyTap: _press,
                          onKeyRelease: _release,
                        )
                      : PianoKeyboard.info(
                          info,
                          pressedKeys: {..._held.keys, ..._sounding},
                          onKeyTap: _press,
                          onKeyRelease: _release,
                        ),
                  const SizedBox(height: 10),
                  _Played(keys: _played, names: _names, onPick: _show),
                  if (info != null) ...[
                    const SizedBox(height: 12),
                    ChordNoteChips(info, onNoteTap: _playNote),
                  ],
                ],
              ),
            ),
          ),
          if (info != null) ...[
            const SizedBox(height: 16),
            _Playback(
              gapMs: _gapMs,
              onGap: (v) => setState(() => _gapMs = v),
              onChord: () => _playChord(info),
              onNotes: () => _playNotes(info),
            ),
          ],
          const SizedBox(height: 24),
          Text('Try', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in examples)
                ChoiceChip(
                  label: Text(c),
                  selected: c == _chord.text,
                  onSelected: (_) => _show(c),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The chord, large, with its name and how it is played, and buttons to
/// move it up or down a semitone.
class _ChordHeader extends StatelessWidget {
  final String chord;
  final ChordInfo? info;
  final ValueChanged<int>? onTranspose;

  const _ChordHeader({
    required this.chord,
    required this.info,
    required this.onTranspose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = this.info;
    return Card.filled(
      margin: EdgeInsets.zero,
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info == null ? (chord.isEmpty ? '–' : chord) : info.chord,
                    style: theme.textTheme.displaySmall!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info?.name ?? 'Not a chord this knows',
                    style: theme.textTheme.titleMedium!.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  if (info != null)
                    Text(
                      info.voicing,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: scheme.onPrimaryContainer.withValues(
                          alpha: 0.75,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Up a semitone',
                  color: scheme.onPrimaryContainer,
                  icon: const Icon(Icons.add),
                  onPressed: onTranspose == null ? null : () => onTranspose!(1),
                ),
                Text(
                  'Transpose',
                  style: theme.textTheme.labelSmall!.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                IconButton(
                  tooltip: 'Down a semitone',
                  color: scheme.onPrimaryContainer,
                  icon: const Icon(Icons.remove),
                  onPressed: onTranspose == null
                      ? null
                      : () => onTranspose!(-1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The keys last played, and the chords they make: tap one to show it.
class _Played extends StatelessWidget {
  final Set<int> keys;
  final List<String> names;
  final ValueChanged<String> onPick;

  const _Played({
    required this.keys,
    required this.names,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (keys.isEmpty) {
      return Text(
        'Play some keys, a chord at once, and see what it is called',
        style: theme.textTheme.bodySmall,
      );
    }
    final sorted = keys.toList()..sort();
    final chords = chordsForKeys(sorted);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'You played ${sorted.map((k) => names[k % 12]).join(' ')}'
          '${chords.isEmpty ? ': not a chord this knows' : ':'}',
          style: theme.textTheme.bodySmall,
        ),
        for (final c in chords.take(3))
          ActionChip(
            label: Text(c),
            tooltip: chordInfo(c)!.name,
            onPressed: () => onPick(c),
          ),
      ],
    );
  }
}

/// Playing the chord: all at once, or its notes one by one, and how.
class _Playback extends StatelessWidget {
  final double gapMs;
  final ValueChanged<double> onGap;
  final VoidCallback onChord, onNotes;

  const _Playback({
    required this.gapMs,
    required this.onGap,
    required this.onChord,
    required this.onNotes,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onChord,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Chord'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onNotes,
                    icon: const Icon(Icons.music_note),
                    label: const Text('Notes'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Chord lights every note at once; Notes lights them one by '
              'one, low to high. Tap a note above to light it alone. No '
              'sound yet: a sound engine is still to come.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(
              'Notes ${gapMs.round()} ms apart',
              style: theme.textTheme.labelLarge,
            ),
            Slider(
              value: gapMs,
              min: 60,
              max: 800,
              label: '${gapMs.round()} ms',
              onChanged: onGap,
            ),
          ],
        ),
      ),
    );
  }
}
