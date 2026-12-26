import 'package:material_ui/material_ui.dart';

/// Tangga nada pentatonik untuk menjaga harmoni musik ambient.
enum PentatonicScale {
  cMajor(
    label: 'C Major Pentatonic',
    shortLabel: 'C Maj',
    notes: [60, 62, 64, 67, 69, 72, 74, 76, 79],
  ),
  aMinor(
    label: 'A Minor Pentatonic',
    shortLabel: 'A Min',
    notes: [57, 60, 62, 64, 67, 69, 72, 74, 76],
  );

  const PentatonicScale({
    required this.label,
    required this.shortLabel,
    required this.notes,
  });

  final String label;
  final String shortLabel;
  final List<int> notes;
}

/// Pilihan tempo pemutaran langkah scanner (ms per step).
enum PlaybackTempo {
  slow(800, 'Slow'),
  medium(600, 'Medium'),
  fast(450, 'Fast');

  const PlaybackTempo(this.intervalMs, this.label);

  final int intervalMs;
  final String label;
}

/// Representasi satu langkah nada hasil ekstraksi visual kolom gambar.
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
