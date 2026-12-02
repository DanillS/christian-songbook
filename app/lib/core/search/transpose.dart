/// Chord transposition utilities.
library;

const List<String> _sharpScale = [
  'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B',
];

const List<String> _flatScale = [
  'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B',
];

final RegExp _chordRe = RegExp(r'^([A-G])([#b]?)(.*)$');

int noteIndex(String note) {
  final match = _chordRe.firstMatch(note);
  if (match == null) return -1;
  final base = _sharpScale.indexOf(match.group(1)!);
  if (base < 0) return -1;
  final accidental = match.group(2) ?? '';
  final shift = accidental == '#' ? 1 : (accidental == 'b' ? -1 : 0);
  return (base + shift + 12) % 12;
}

/// Transposes a single chord name; keeps suffixes (m, 7, sus4, /E ...).
String transposeChord(String chord, int semitones, {bool preferFlats = false}) {
  final match = _chordRe.firstMatch(chord.trim());
  if (match == null) return chord;

  final base = noteIndex(chord);
  if (base < 0) return chord;

  final suffix = match.group(3)!;
  if (suffix.startsWith('/')) {
    final bass = suffix.substring(1);
    return '${_transposeSimple(base, semitones, preferFlats)}/'
        '${_transposeSimple(noteIndex(bass), semitones, preferFlats)}';
  }
  return _transposeSimple(base, semitones, preferFlats) + suffix;
}

String _transposeSimple(int index, int semitones, bool preferFlats) {
  if (index < 0) return '';
  final target = (index + semitones) % 12;
  final scale = preferFlats ? _flatScale : _sharpScale;
  return scale[(target + 12) % 12];
}

List<String> transposeProgression(
  List<String> chords, {
  required String fromKey,
  required String toKey,
}) {
  final from = noteIndex(fromKey);
  final to = noteIndex(toKey);
  if (from < 0 || to < 0) return chords;
  final steps = (to - from + 12) % 12;
  if (steps == 0) return chords;
  return chords.map((c) => transposeChord(c, steps)).toList();
}

/// All keys ordered by circle of fifths-ish convenience for a picker.
const List<String> kAllKeys = [
  'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B',
];
