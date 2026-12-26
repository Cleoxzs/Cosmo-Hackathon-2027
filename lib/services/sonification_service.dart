import 'dart:math';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
import '../models/artifact_note.dart';

/// Hasil analisis visual gambar menjadi urutan nada pentatonik.
class SonificationResult {
  const SonificationResult({
    required this.notes,
    required this.detectedScale,
    required this.averageBrightness,
  });

  final List<ArtifactNote> notes;
  final PentatonicScale detectedScale;
  final double averageBrightness;
}

/// Service inti Image-to-Music untuk mengubah gambar artefak menjadi nada ambient.
class SonificationService {
  static const int defaultSteps = 16;
  static const int sampleHeight = 16;

  /// Menganalisis bytes gambar: resize kecil (16x16), pindai kolom kiri-ke-kanan,
  /// lalu petakan brightness & kehangatan warna ke tangga nada pentatonik.
  Future<SonificationResult> analyzeImageBytes(
    Uint8List bytes, {
    int steps = defaultSteps,
    PentatonicScale? overrideScale,
  }) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw ArgumentError('Format gambar tidak didukung atau rusak.');
    }

    final resized = img.copyResize(
      decoded,
      width: steps,
      height: sampleHeight,
      interpolation: img.Interpolation.average,
    );

    final columnStats = <_ColumnStat>[];
    double totalBrightness = 0;

    for (var x = 0; x < resized.width; x++) {
      double sumR = 0;
      double sumG = 0;
      double sumB = 0;

      for (var y = 0; y < resized.height; y++) {
        final pixel = resized.getPixel(x, y);
        sumR += pixel.r.toDouble();
        sumG += pixel.g.toDouble();
        sumB += pixel.b.toDouble();
      }

      final count = resized.height.toDouble();
      final avgR = sumR / count;
      final avgG = sumG / count;
      final avgB = sumB / count;
      final brightness = (0.299 * avgR) + (0.587 * avgG) + (0.114 * avgB);

      totalBrightness += brightness;
      columnStats.add(
        _ColumnStat(
          avgR: avgR,
          avgG: avgG,
          avgB: avgB,
          brightness: brightness,
        ),
      );
    }

    final overallBrightness =
        columnStats.isEmpty ? 128.0 : totalBrightness / columnStats.length;

    final selectedScale = overrideScale ??
        (overallBrightness >= 115
            ? PentatonicScale.cMajor
            : PentatonicScale.aMinor);

    final notes = _mapStatsToNotes(columnStats, selectedScale);

    return SonificationResult(
      notes: notes,
      detectedScale: selectedScale,
      averageBrightness: overallBrightness,
    );
  }

  /// Memetakan ulang statistik warna dengan scale berbeda tanpa membaca ulang gambar.
  List<ArtifactNote> remapNotesForScale(
    List<ArtifactNote> existingNotes,
    PentatonicScale scale,
  ) {
    return existingNotes.map((note) {
      final stats = _ColumnStat(
        avgR: note.dominantColor.r * 255.0,
        avgG: note.dominantColor.g * 255.0,
        avgB: note.dominantColor.b * 255.0,
        brightness: note.brightness,
      );
      return _mapSingleStat(stats, scale);
    }).toList();
  }

  List<ArtifactNote> _mapStatsToNotes(
    List<_ColumnStat> stats,
    PentatonicScale scale,
  ) {
    return stats.map((s) => _mapSingleStat(s, scale)).toList();
  }

  ArtifactNote _mapSingleStat(_ColumnStat stat, PentatonicScale scale) {
    final scaleNotes = scale.notes;
    final normalized = (stat.brightness / 255.0).clamp(0.0, 1.0);
    final noteIndex = (normalized * (scaleNotes.length - 1)).round();
    final midiNote = scaleNotes[noteIndex];

    // Jika kolom cenderung hangat (avgR > avgB + 20), tambahkan chordNote
    // lembut 2 langkah di bawah nada utama dalam tangga nada yang sama.
    int? chordNote;
    if (stat.avgR > stat.avgB + 20) {
      final chordIndex = max(0, noteIndex - 2);
      if (chordIndex != noteIndex) {
        chordNote = scaleNotes[chordIndex];
      }
    }

    // Velocity lembut 50-110 mengikuti tingkat kecerahan.
    final velocity = (50 + normalized * 60).round().clamp(50, 110);

    final dominantColor = Color.fromARGB(
      255,
      stat.avgR.round().clamp(0, 255),
      stat.avgG.round().clamp(0, 255),
      stat.avgB.round().clamp(0, 255),
    );

    return ArtifactNote(
      midiNote: midiNote,
      chordNote: chordNote,
      velocity: velocity,
      dominantColor: dominantColor,
      brightness: stat.brightness,
    );
  }

  /// Menghasilkan pola nada dummy yang musikal untuk data awal Arsip Komunitas.
  static List<ArtifactNote> generateDummyNotes({
    required PentatonicScale scale,
    required Color baseColor,
    required int seed,
  }) {
    final rng = Random(seed);
    final scaleNotes = scale.notes;

    return List<ArtifactNote>.generate(defaultSteps, (index) {
      final wave = (sin(index * 0.65 + seed) + 1) / 2;
      final noteIdx = (wave * (scaleNotes.length - 1)).round();
      final midiNote = scaleNotes[noteIdx];
      final hasChord = index % 3 == 0 && noteIdx >= 2;
      final chordNote = hasChord ? scaleNotes[noteIdx - 2] : null;
      final brightness = 70 + wave * 140;
      final velocity = (55 + wave * 50).round().clamp(50, 110);

      final rShift = rng.nextInt(28) - 14;
      final gShift = rng.nextInt(24) - 12;
      final bShift = rng.nextInt(28) - 14;

      final color = Color.fromARGB(
        255,
        ((baseColor.r * 255).round() + rShift).clamp(20, 240),
        ((baseColor.g * 255).round() + gShift).clamp(20, 240),
        ((baseColor.b * 255).round() + bShift).clamp(20, 240),
      );

      return ArtifactNote(
        midiNote: midiNote,
        chordNote: chordNote,
        velocity: velocity,
        dominantColor: color,
        brightness: brightness,
      );
    });
  }
}

class _ColumnStat {
  const _ColumnStat({
    required this.avgR,
    required this.avgG,
    required this.avgB,
    required this.brightness,
  });

  final double avgR;
  final double avgG;
  final double avgB;
  final double brightness;
}
