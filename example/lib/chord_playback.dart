import 'package:flutter/foundation.dart';

/// Where played notes go to be heard: a sound engine.
///
/// The example has none yet, so its notes are silent ([SilentOutput]); the
/// keys still light up in time. Give [ChordPlayback] a sound engine here.
abstract interface class NoteOutput {
  /// Starts [midi] (middle C is 60), struck at [velocity] (1 to 127).
  void noteOn(int midi, int velocity);

  /// Lets [midi] go.
  void noteOff(int midi);
}

/// Plays nothing.
class SilentOutput implements NoteOutput {
  const SilentOutput();

  @override
  void noteOn(int midi, int velocity) {}

  @override
  void noteOff(int midi) {}
}

/// Plays chords, all their notes at once or one by one, in time: tells
/// [output] when each note starts and stops, and [onSounding] which notes
/// are sounding, to light their keys.
///
/// Starting a chord or its notes stops whatever this was playing.
class ChordPlayback {
  ChordPlayback({this.output = const SilentOutput()});

  NoteOutput output;

  final _sounding = <int>{};

  /// Counts what has been played, so a new chord or run of notes stops the
  /// one before.
  int _take = 0;

  /// Starts [midi], for a key held down, until [stop].
  void start(int midi, {int velocity = 96}) => output.noteOn(midi, velocity);

  /// Lets [midi] go, for a key let go.
  void stop(int midi) => output.noteOff(midi);

  /// Stops a chord or run of notes being played.
  void stopAll() {
    _take++;
    _sounding.forEach(output.noteOff);
    _sounding.clear();
  }

  /// Plays [midiNotes] all at once, struck at [velocity], held for [hold].
  /// [onSounding] is told the notes sounding: all of them, then none.
  Future<void> playChord(
    List<int> midiNotes, {
    int velocity = 96,
    Duration hold = const Duration(milliseconds: 1600),
    ValueChanged<Set<int>>? onSounding,
  }) async {
    stopAll();
    final take = _take;
    for (final midi in midiNotes) {
      _sounding.add(midi);
      output.noteOn(midi, velocity);
    }
    onSounding?.call({...midiNotes});
    await Future<void>.delayed(hold);
    if (take != _take) return;
    stopAll();
    onSounding?.call(const {});
  }

  /// Plays [midiNotes] one after another, [gap] apart, each struck at
  /// [velocity] and left to ring until the last has rung for [hold].
  /// [onSounding] is told the note just played, then none.
  Future<void> playNotes(
    List<int> midiNotes, {
    int velocity = 96,
    Duration gap = const Duration(milliseconds: 300),
    Duration hold = const Duration(milliseconds: 1000),
    ValueChanged<Set<int>>? onSounding,
  }) async {
    stopAll();
    final take = _take;
    for (final (i, midi) in midiNotes.indexed) {
      if (take != _take) return;
      _sounding.add(midi);
      output.noteOn(midi, velocity);
      onSounding?.call({midi});
      await Future<void>.delayed(i == midiNotes.length - 1 ? hold : gap);
    }
    if (take != _take) return;
    stopAll();
    onSounding?.call(const {});
  }
}
