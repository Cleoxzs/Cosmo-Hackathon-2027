import 'package:material_ui/material_ui.dart';

/// Historical musical modes grounded in public-domain musicology (Music21 / Mutopia)
/// automatically selected from the photographed artifact's era & visual mood.
enum PentatonicScale {
  cMajor(
    label: 'C Major Pentatonic',
    shortLabel: 'C Maj',
    eraNote: 'Luminous & serene pentatonic',
    notes: [60, 62, 64, 67, 69, 72, 74, 76, 79],
  ),
  aMinor(
    label: 'A Minor Pentatonic',
    shortLabel: 'A Min',
    eraNote: 'Contemplative & shadowy pentatonic',
    notes: [57, 60, 62, 64, 67, 69, 72, 74, 76],
  ),
  renaissanceDorian(
    label: 'Renaissance Dorian',
    shortLabel: 'Dorian',
    eraNote: 'European Renaissance & Baroque mode',
    notes: [57, 59, 60, 62, 64, 66, 67, 69, 72],
  ),
  japaneseHirajoshi(
    label: 'Hirajoshi Mode',
    shortLabel: 'Hirajoshi',
    eraNote: 'Classical East Asian pentatonic',
    notes: [57, 59, 60, 64, 65, 69, 71, 72, 76],
  ),
  ancientHijaz(
    label: 'Phrygian / Hijaz',
    shortLabel: 'Hijaz',
    eraNote: 'Ancient Mediterranean & Silk Road mode',
    notes: [57, 58, 61, 62, 64, 65, 67, 69, 70],
  ),
  nusantaraPelog(
    label: 'Nusantara Pelog',
    shortLabel: 'Pelog',
    eraNote: 'Javanese & Maritime Southeast Asian scale',
    notes: [60, 61, 63, 67, 68, 72, 73, 75, 79],
  );

  const PentatonicScale({
    required this.label,
    required this.shortLabel,
    required this.eraNote,
    required this.notes,
  });

  final String label;
  final String shortLabel;
  final String eraNote;
  final List<int> notes;
}

/// Fixed slow tempo enum kept for model compatibility.
enum PlaybackTempo {
  slow(860, 'Slow');

  const PlaybackTempo(this.intervalMs, this.label);

  final int intervalMs;
  final String label;
}

/// Single step note extracted from a vertical image column.
class ArtifactNote {
  const ArtifactNote({
    required this.midiNote,
    this.chordNote,
    required this.velocity,
    required this.dominantColor,
    required this.brightness,
  });

  final int midiNote;
  final int? chordNote;
  final int velocity;
  final Color dominantColor;
  final double brightness;

  String get noteLabel => midiToNoteName(midiNote);

  String get displayLabel {
    if (chordNote != null) {
      return '$noteLabel + ${midiToNoteName(chordNote!)}';
    }
    return noteLabel;
  }

  static String midiToNoteName(int midi) {
    const names = [
      'C',
      'C#',
      'D',
      'D#',
      'E',
      'F',
      'F#',
      'G',
      'G#',
      'A',
      'A#',
      'B',
    ];
    final noteName = names[midi % 12];
    final octave = (midi ~/ 12) - 1;
    return '$noteName$octave';
  }
}
