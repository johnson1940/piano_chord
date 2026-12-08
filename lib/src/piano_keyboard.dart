import 'dart:async';

import 'package:flutter/semantics.dart'
    show OrdinalSortKey, SemanticsProperties;
import 'package:material_ui/material_ui.dart';

import 'chord_notes.dart';
import 'style.dart';

/// A piano keyboard with a chord's keys lit and named: the root in a deeper
/// colour, the other notes in a lighter one, and a slash chord's bass note
/// in a third.
///
/// It is as wide as it is allowed to be; its height follows from the key
/// width. A chord this doesn't know shows an unlit keyboard. When the chord
/// changes, the keys fade from the old chord's colours to the new one's.
///
/// It can be played: [onKeyTap] and [onKeyRelease] follow each finger, so
/// several keys can be held at once and a finger can slide along the keys.
/// Show the keys being played with [pressedKeys].
///
/// ```dart
/// PianoKeyboard(chord: 'Cm7/G')
/// PianoKeyboard(
///   chord: 'F#m',
///   pressedKeys: held,
///   onKeyTap: (key) => start(firstKeyMidi + key),
///   onKeyRelease: (key) => stop(firstKeyMidi + key),
/// )
/// ```
class PianoKeyboard extends StatefulWidget {
  /// The chord shown, or null for one this doesn't know.
  final ChordInfo? info;

  /// The chord's note names on its keys.
  final bool showNoteNames;

  /// Shorter keys, for a small preview.
  final bool compact;

  /// "C3", "C4"... on the C keys that aren't lit, so the octaves can be
  /// told apart. Middle C is C4.
  final bool showOctaves;

  /// A key was pressed, lit or not: its number, in semitones from the C at
  /// the left (see [ChordNote.key]; its MIDI note is [firstKeyMidi] + key).
  /// Called as the finger goes down, so a sound can start at once, and
  /// again for each new key a finger slides onto.
  final ValueChanged<int>? onKeyTap;

  /// A key pressed (see [onKeyTap]) was let go, or a finger slid off it.
  final ValueChanged<int>? onKeyRelease;

  /// Keys to mark as being played: a dot on each, in
  /// [PianoKeyboardStyle.pressedColor] if it is a note of the chord (in any
  /// octave) and [PianoKeyboardStyle.wrongColor] if not.
  ///
  /// The keyboard doesn't mark keys by itself: keep the keys held from
  /// [onKeyTap] and [onKeyRelease], or from a MIDI keyboard, and pass them.
  final Set<int> pressedKeys;

  /// How long the keys take to fade to a new chord's colours. Zero for no
  /// fade. There is none either when the platform asks for less motion.
  final Duration animationDuration;

  final PianoKeyboardStyle style;

  /// The words a screen reader says for the keyboard and its keys, for
  /// another language.
  final PianoChordLabels labels;

  /// Shows [chord] (G, Am7, D/F#...), played as [chordInfo] gives it for
  /// [inversion], [open] and [octave]. [chordVoicings] lists the ways to
  /// play it, for [PianoKeyboard.info]. A chord this doesn't know shows two
  /// unlit octaves, [octave] octaves up from key 0.
  ///
  /// Throws a [RangeError] if [inversion] isn't one of the chord's, or
  /// [octave] puts keys outside MIDI's 0 to 127.
  PianoKeyboard({
    super.key,
    required String chord,
    int inversion = 0,
    bool open = false,
    int octave = 0,
    this.showNoteNames = true,
    this.showOctaves = true,
    this.compact = false,
    this.onKeyTap,
    this.onKeyRelease,
    this.pressedKeys = const {},
    this.animationDuration = const Duration(milliseconds: 250),
    this.style = const PianoKeyboardStyle(),
    this.labels = const PianoChordLabels(),
  }) : info = chordInfo(
         chord,
         inversion: inversion,
         open: open,
         octave: octave,
       ),
       _octave = octave {
    if (info == null) _checkMidi(firstKeyMidi + octave * 12, 24);
  }

  /// Shows a chord already worked out with [chordInfo].
  const PianoKeyboard.info(
    ChordInfo this.info, {
    super.key,
    this.showNoteNames = true,
    this.showOctaves = true,
    this.compact = false,
    this.onKeyTap,
    this.onKeyRelease,
    this.pressedKeys = const {},
    this.animationDuration = const Duration(milliseconds: 250),
    this.style = const PianoKeyboardStyle(),
    this.labels = const PianoChordLabels(),
  }) : _octave = 0;

  /// For a chord this doesn't know: which two octaves to show.
  final int _octave;

  int get _firstKey => info?.firstKey ?? _octave * 12;
  int get _lastKey => info?.lastKey ?? _octave * 12 + 23;

  int get _whiteCount => _whitesBetween(_firstKey, _lastKey).length;

  /// The key at [p] on a keyboard of [size]: black keys sit on top.
  int keyAt(Offset p, Size size) {
    final l = _Layout(_firstKey, _lastKey, size);
    final whites = l.whites;
    final white = (p.dx / l.w).floor().clamp(0, whites.length - 1);
    if (p.dy < l.rail + l.blackH) {
      // The black keys either side of this white key.
      for (final key in [whites[white] - 1, whites[white] + 1]) {
        if (key < _firstKey || key > _lastKey || isWhiteKey(key)) continue;
        if (l.black(whites.indexOf(key - 1)).left <= p.dx &&
            p.dx <= l.black(whites.indexOf(key - 1)).right) {
          return key;
        }
      }
    }
    return whites[white];
  }

  @override
  State<PianoKeyboard> createState() => _PianoKeyboardState();
}

class _PianoKeyboardState extends State<PianoKeyboard>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: widget.animationDuration,
    value: 1,
  );
  late final _progress = CurvedAnimation(parent: _fade, curve: Curves.easeOut);

  /// The chord's notes faded from.
  List<ChordNote> _from = const [];

  /// The key under each finger down on the keyboard: null for one that has
  /// slid off it.
  final _fingers = <int, int?>{};

  List<ChordNote> get _notes => widget.info?.notes ?? const [];

  @override
  void didUpdateWidget(PianoKeyboard old) {
    super.didUpdateWidget(old);
    // No longer played: its fingers can't be followed, so let them go.
    final wasPlayable = old.onKeyTap != null || old.onKeyRelease != null;
    if (wasPlayable && !_playable) _releaseAll(old.onKeyRelease);
    final oldNotes = old.info?.notes ?? const <ChordNote>[];
    if (_sameNotes(oldNotes, _notes)) return;
    _from = oldNotes;
    _fade.duration = widget.animationDuration;
    if (widget.animationDuration == Duration.zero ||
        MediaQuery.disableAnimationsOf(context)) {
      _fade.value = 1;
    } else {
      _fade.forward(from: 0);
    }
  }

  /// Keys played from a screen reader, each let go after a moment.
  final _spokenTaps = <int, Timer>{};

  /// Plays [key] for a screen reader's tap: down, and soon up again.
  void _activate(int key) {
    _spokenTaps.remove(key)?.cancel();
    widget.onKeyTap?.call(key);
    _spokenTaps[key] = Timer(const Duration(milliseconds: 400), () {
      _spokenTaps.remove(key);
      widget.onKeyRelease?.call(key);
    });
  }

  /// Lets go of every key held, telling [onRelease]: when the keyboard can
  /// no longer follow the fingers, so no key is left held.
  void _releaseAll(ValueChanged<int>? onRelease) {
    final held = [..._fingers.values.nonNulls, ..._spokenTaps.keys];
    _fingers.clear();
    for (final timer in _spokenTaps.values) {
      timer.cancel();
    }
    _spokenTaps.clear();
    held.forEach(onRelease ?? (_) {});
  }

  @override
  void dispose() {
    _releaseAll(widget.onKeyRelease);
    _progress.dispose();
    _fade.dispose();
    super.dispose();
  }

  bool get _playable => widget.onKeyTap != null || widget.onKeyRelease != null;

  void _down(PointerEvent e, Size size) {
    final key = widget.keyAt(e.localPosition, size);
    _fingers[e.pointer] = key;
    widget.onKeyTap?.call(key);
  }

  void _move(PointerEvent e, Size size) {
    if (!_fingers.containsKey(e.pointer)) return;
    final was = _fingers[e.pointer];
    // Off the keys, the finger plays none; back on, it plays again.
    final key = (Offset.zero & size).contains(e.localPosition)
        ? widget.keyAt(e.localPosition, size)
        : null;
    if (key == was) return;
    _fingers[e.pointer] = key;
    if (was != null) widget.onKeyRelease?.call(was);
    if (key != null) widget.onKeyTap?.call(key);
  }

  void _up(PointerEvent e) {
    final key = _fingers.remove(e.pointer);
    if (key != null) widget.onKeyRelease?.call(key);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.style.resolve(context);
    final whites = widget._whiteCount;
    final info = widget.info;
    return Semantics(
      container: true,
      label: widget.labels.keyboard(info),
      child: LayoutBuilder(
        builder: (context, c) {
          final keyWidth = c.maxWidth / whites;
          final height = (keyWidth * (widget.compact ? 3.2 : 5.0)).clamp(
            widget.compact ? 48.0 : 124.0,
            widget.compact ? 90.0 : 200.0,
          );
          final size = Size(c.maxWidth, height);
          Widget keyboard = SizedBox(
            width: c.maxWidth,
            height: height,
            child: CustomPaint(
              painter: _KeyboardPainter(
                from: _from,
                to: _notes,
                progress: _progress,
                pressed: widget.pressedKeys,
                firstKey: widget._firstKey,
                lastKey: widget._lastKey,
                colors: colors,
                showNames: widget.showNoteNames,
                showOctaves: widget.showOctaves,
                fontFamily:
                    widget.style.labelFontFamily ??
                    DefaultTextStyle.of(context).style.fontFamily,
                textScaler: MediaQuery.textScalerOf(context),
                labels: widget.labels,
                onActivate: _playable ? _activate : null,
              ),
            ),
          );
          if (!_playable) return keyboard;
          // Fingers move from key to key; they don't scroll what the
          // keyboard is in.
          keyboard = GestureDetector(
            onHorizontalDragStart: (_) {},
            onVerticalDragStart: (_) {},
            // Nothing to scroll, for a screen reader.
            excludeFromSemantics: true,
            child: keyboard,
          );
          return Listener(
            onPointerDown: (e) => _down(e, size),
            onPointerMove: (e) => _move(e, size),
            onPointerUp: _up,
            onPointerCancel: _up,
            child: keyboard,
          );
        },
      ),
    );
  }
}

/// Black keys: how much of a white key's width and length.
const _blackWidth = 0.6;
const _blackLength = 0.63;

/// Whether [key] (semitones from a C) is a white key.
bool isWhiteKey(int key) => const {0, 2, 4, 5, 7, 9, 11}.contains(key % 12);

List<int> _whitesBetween(int first, int last) => [
  for (var k = first; k <= last; k++)
    if (isWhiteKey(k)) k,
];

/// Where everything is on a keyboard of keys [firstKey] to [lastKey].
class _Layout {
  final List<int> whites;

  /// A white key's width; the rail above the keys; the keys' length.
  final double w, rail, keyHeight;

  /// A black key's width and length.
  final double blackW, blackH;

  factory _Layout(int firstKey, int lastKey, Size size) {
    final whites = _whitesBetween(firstKey, lastKey);
    final w = size.width / whites.length;
    final rail = (size.height * 0.07).clamp(4.0, 12.0);
    final keyHeight = size.height - rail;
    return _Layout._(
      whites,
      w,
      rail,
      keyHeight,
      w * _blackWidth,
      keyHeight * _blackLength,
    );
  }

  _Layout._(
    this.whites,
    this.w,
    this.rail,
    this.keyHeight,
    this.blackW,
    this.blackH,
  );

  Rect white(int index) => Rect.fromLTWH(index * w, rail, w, keyHeight);

  /// The black key just right of white key [leftIndex].
  Rect black(int leftIndex) =>
      Rect.fromLTWH((leftIndex + 1) * w - blackW / 2, rail, blackW, blackH);
}

/// A key's label: [text] in [style], scaled by [textScaler] (for large text
/// settings) but never wider than [maxWidth], so it is never cut short: Db
/// mustn't show as D. The caller disposes of it.
@visibleForTesting
TextPainter keyLabel(
  String text,
  TextStyle style,
  TextScaler textScaler,
  double maxWidth,
) {
  TextPainter make(TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();
  final p = make(style);
  if (p.width <= maxWidth || maxWidth <= 0) return p;
  // Too wide: smaller, just enough to fit.
  final shrink = maxWidth / p.width * 0.98;
  p.dispose();
  return make(style.copyWith(fontSize: (style.fontSize ?? 14) * shrink));
}

/// Throws a [RangeError] unless [count] keys from MIDI note [first] are all
/// MIDI notes (0 to 127).
void _checkMidi(int first, int count) {
  if (first < 0 || first + count - 1 > 127) {
    throw RangeError(
      'Keys from MIDI $first to ${first + count - 1} are outside MIDI 0 to '
      '127: try an octave nearer 0.',
    );
  }
}

bool _sameNotes(List<ChordNote> a, List<ChordNote> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameKeys(Set<int> a, Set<int> b) =>
    identical(a, b) || (a.length == b.length && a.containsAll(b));

const _black = Color(0xFF000000);
const _white = Color(0xFFFFFFFF);

Paint _gradient(Rect r, Color top, Color bottom) => Paint()
  ..shader = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [top, bottom],
  ).createShader(r);

class _KeyboardPainter extends CustomPainter {
  /// The chord fading out, and the one fading in, by [progress] (0 to 1).
  final List<ChordNote> from, to;
  final Animation<double> progress;
  final Set<int> pressed;
  final int firstKey, lastKey;
  final KeyColors colors;
  final bool showNames, showOctaves;
  final String? fontFamily;
  final TextScaler textScaler;
  final PianoChordLabels labels;

  /// A key played from a screen reader; null if the keyboard isn't played.
  final ValueChanged<int>? onActivate;

  _KeyboardPainter({
    required this.from,
    required this.to,
    required this.progress,
    required this.pressed,
    required this.firstKey,
    required this.lastKey,
    required this.colors,
    required this.showNames,
    required this.showOctaves,
    required this.fontFamily,
    required this.textScaler,
    required this.labels,
    required this.onActivate,
  }) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final l = _Layout(firstKey, lastKey, size);
    final w = l.w;
    final t = progress.value;
    final litFrom = t < 1
        ? {for (final n in from) n.key: n}
        : const <int, ChordNote>{};
    final litTo = {for (final n in to) n.key: n};
    final chordPitches = {for (final n in to) n.key % 12};

    Color keyColor(int key, Color unlit) {
      final now = litTo[key];
      final nowColor = now == null ? unlit : noteColor(colors, now);
      if (t >= 1) return nowColor;
      final before = litFrom[key];
      final beforeColor = before == null ? unlit : noteColor(colors, before);
      return Color.lerp(beforeColor, nowColor, t)!;
    }

    /// [text] centred near the bottom of [r].
    void write(String text, Rect r, Color color, double fontSize) {
      final p = keyLabel(
        text,
        TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: fontSize,
          color: color,
        ),
        textScaler,
        r.width * 0.92,
      );
      p.paint(
        canvas,
        Offset(r.center.dx - p.width / 2, r.bottom - p.height - r.width * 0.2),
      );
      p.dispose();
    }

    void name(ChordNote? n, Rect r, bool onBlack, double opacity) {
      if (n == null || opacity <= 0) return;
      // Dark on light colours, white on deep ones.
      final color = labelOn(colors, noteColor(colors, n));
      write(
        n.name,
        r,
        color.withValues(alpha: color.a * opacity),
        (w * (onBlack ? 0.36 : 0.46)).clamp(8, 18),
      );
    }

    void label(int key, Rect r, bool onBlack) {
      final now = litTo[key], before = litFrom[key];
      if (showNames) {
        if (t >= 1 || now == before) {
          name(now, r, onBlack, 1);
        } else {
          name(before, r, onBlack, 1 - t);
          name(now, r, onBlack, t);
        }
      }
      // The octave, on a C no chord note is on.
      if (showOctaves && key % 12 == 0 && now == null && before == null) {
        write(
          'C${((firstKeyMidi + key) / 12).floor() - 1}',
          r,
          const Color(0xFFA39C90),
          (w * 0.27).clamp(7, 12),
        );
      }
    }

    void mark(int key, Rect r, double y) {
      if (!pressed.contains(key)) return;
      final wrong = to.isNotEmpty && !chordPitches.contains(key % 12);
      final centre = Offset(r.center.dx, y);
      final radius = (r.width * (isWhiteKey(key) ? 0.22 : 0.3)).clamp(3.5, 9.0);
      canvas
        ..drawCircle(centre, radius + 1.5, Paint()..color = _white)
        ..drawCircle(
          centre,
          radius,
          Paint()..color = wrong ? colors.wrong : colors.pressed,
        );
    }

    // The case, and the rail above the keys with its strip of felt.
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular((w * 0.16).clamp(3.0, 10.0)),
    );
    canvas
      ..save()
      ..clipRRect(outer)
      ..drawRect(Offset.zero & size, Paint()..color = colors.frame);
    final rail = Rect.fromLTWH(0, 0, size.width, l.rail);
    canvas.drawRect(
      rail,
      _gradient(rail, Color.lerp(colors.frame, _white, 0.1)!, colors.frame),
    );
    final felt = (l.rail * 0.3).clamp(1.5, 3.0);
    canvas.drawRect(
      Rect.fromLTWH(0, l.rail - felt, size.width, felt),
      Paint()..color = colors.felt,
    );

    // White keys: a top, and a front edge below it, less of it when down.
    final gap = (w * 0.035).clamp(0.8, 2.0);
    final whiteRadius = Radius.circular((w * 0.12).clamp(2.0, 7.0));
    for (final (i, key) in l.whites.indexed) {
      final r = l.white(i);
      final down = pressed.contains(key);
      final body = Rect.fromLTRB(
        r.left + gap / 2,
        r.top,
        r.right - gap / 2,
        r.bottom - gap,
      );
      final lit = litTo.containsKey(key) || litFrom.containsKey(key);
      var base = keyColor(key, colors.white);
      if (down) base = Color.lerp(base, _black, 0.08)!;
      final edge = body.height * (down ? 0.012 : 0.035);
      final top = Rect.fromLTRB(
        body.left,
        body.top,
        body.right,
        body.bottom - edge,
      );
      canvas
        ..drawRRect(
          RRect.fromRectAndCorners(
            body,
            bottomLeft: whiteRadius,
            bottomRight: whiteRadius,
          ),
          Paint()
            ..color = lit
                ? Color.lerp(base, _black, 0.3)!
                : Color.lerp(colors.border, _black, down ? 0.08 : 0)!,
        )
        ..drawRRect(
          RRect.fromRectAndCorners(
            top,
            bottomLeft: whiteRadius,
            bottomRight: whiteRadius,
          ),
          lit
              // A lit key: its colour, a little lighter at the top.
              ? _gradient(top, Color.lerp(base, _white, 0.12)!, base)
              // Ivory, a little warmer towards the player.
              : _gradient(
                  top,
                  Color.lerp(base, _white, 0.3)!,
                  Color.lerp(base, const Color(0xFFDCD6CA), 0.35)!,
                ),
        );
      label(key, top, false);
      // Below the black keys, above the name.
      mark(
        key,
        top,
        l.rail + l.blackH + (top.bottom - l.rail - l.blackH) * 0.28,
      );
    }

    // Black keys, raised, casting a shadow on the white ones: a top, and a
    // lighter bevel in front of it.
    final blackRadius = Radius.circular((l.blackW * 0.14).clamp(1.5, 5.0));
    for (var key = firstKey; key <= lastKey; key++) {
      if (isWhiteKey(key)) continue;
      final left = l.whites.indexOf(key - 1);
      if (left < 0) continue;
      final r = l.black(left);
      final down = pressed.contains(key);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(r.left, r.top, r.right + w * 0.08, r.bottom + w * 0.1),
          bottomLeft: blackRadius,
          bottomRight: blackRadius,
        ),
        Paint()
          ..color = const Color(0x59000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.07),
      );
      final lit = litTo.containsKey(key) || litFrom.containsKey(key);
      final base = keyColor(key, colors.black);
      final bevel = r.height * (down ? 0.02 : 0.06);
      final inset = r.width * 0.08;
      final top = Rect.fromLTRB(
        r.left + inset,
        r.top,
        r.right - inset,
        r.bottom - bevel,
      );
      canvas
        ..drawRRect(
          RRect.fromRectAndCorners(
            r,
            bottomLeft: blackRadius,
            bottomRight: blackRadius,
          ),
          _gradient(
            r,
            Color.lerp(base, _white, 0.08)!,
            Color.lerp(base, _white, lit ? 0.3 : 0.2)!,
          ),
        )
        ..drawRRect(
          RRect.fromRectAndCorners(
            top,
            bottomLeft: blackRadius,
            bottomRight: blackRadius,
          ),
          lit
              ? _gradient(top, Color.lerp(base, _black, 0.12)!, base)
              : _gradient(
                  top,
                  Color.lerp(base, _black, down ? 0.2 : 0.4)!,
                  Color.lerp(base, _white, 0.08)!,
                ),
        );
      label(key, top, true);
      mark(key, top, l.rail + l.blackH * 0.42);
    }

    // The keys go in under the rail, in its shadow.
    final shade = Rect.fromLTWH(0, l.rail, size.width, l.keyHeight * 0.07);
    canvas
      ..drawRect(
        shade,
        _gradient(shade, const Color(0x47000000), const Color(0x00000000)),
      )
      ..restore();
  }

  /// A screen reader's view of the keys: one for each, named ("E flat 4,
  /// flat 3rd"), marked if pressed, in order of pitch, and played by a tap
  /// if the keyboard is played.
  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    final l = _Layout(firstKey, lastKey, size);
    final lit = {for (final n in to) n.key: n};
    CustomPainterSemantics key(int key, Rect rect) => CustomPainterSemantics(
      key: ValueKey<int>(key),
      rect: rect,
      properties: SemanticsProperties(
        label: labels.key(key, lit[key]),
        textDirection: TextDirection.ltr,
        selected: pressed.contains(key),
        button: onActivate != null,
        onTap: onActivate == null ? null : () => onActivate!(key),
        sortKey: OrdinalSortKey(key.toDouble()),
      ),
    );
    return [
      // Black keys last: on top of the white ones, to find by touch.
      for (final (i, k) in l.whites.indexed) key(k, l.white(i)),
      for (var k = firstKey; k <= lastKey; k++)
        if (!isWhiteKey(k) && l.whites.contains(k - 1))
          key(k, l.black(l.whites.indexOf(k - 1))),
    ];
  };

  @override
  bool shouldRebuildSemantics(_KeyboardPainter old) =>
      !_sameNotes(old.to, to) ||
      !_sameKeys(old.pressed, pressed) ||
      old.firstKey != firstKey ||
      old.lastKey != lastKey ||
      old.labels != labels ||
      old.onActivate != onActivate;

  @override
  bool shouldRepaint(_KeyboardPainter old) =>
      !_sameNotes(old.from, from) ||
      !_sameNotes(old.to, to) ||
      old.progress != progress ||
      !_sameKeys(old.pressed, pressed) ||
      old.firstKey != firstKey ||
      old.lastKey != lastKey ||
      old.colors != colors ||
      old.showNames != showNames ||
      old.showOctaves != showOctaves ||
      old.fontFamily != fontFamily ||
      old.textScaler != textScaler;
}
