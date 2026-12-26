import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_note.dart';

/// Result of visual-to-music sonification in English.
class SonificationResult {
  const SonificationResult({
    required this.notes,
    required this.detectedScale,
    required this.suggestedInstrument,
    required this.averageBrightness,
    required this.editorial,
  });

  final List<ArtifactNote> notes;
  final PentatonicScale detectedScale;
  final ArtifactInstrument suggestedInstrument;
  final double averageBrightness;
  final ArtifactEditorialInfo editorial;
}

/// Core Image-to-Music service: scans pixel columns left-to-right, maps
/// brightness & color warmth to pentatonic notes, and builds English editorial context.
class SonificationService {
  static const int defaultSteps = 16;
  static const int sampleHeight = 16;

  Future<SonificationResult> analyzeImageBytes(
    Uint8List bytes, {
    int steps = defaultSteps,
    PentatonicScale? overrideScale,
  }) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw ArgumentError('Unsupported or corrupted image format.');
    }

    final resized = img.copyResize(
      decoded,
      width: steps,
      height: sampleHeight,
      interpolation: img.Interpolation.average,
    );

    final columnStats = <_ColumnStat>[];
    double totalBrightness = 0;
    double totalR = 0;
    double totalG = 0;
    double totalB = 0;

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
      totalR += avgR;
      totalG += avgG;
      totalB += avgB;

      columnStats.add(
        _ColumnStat(
          avgR: avgR,
          avgG: avgG,
          avgB: avgB,
          brightness: brightness,
        ),
      );
    }

    final countCols = max(1, columnStats.length);
    final overallBrightness = totalBrightness / countCols;
    final overallR = totalR / countCols;
    final overallG = totalG / countCols;
    final overallB = totalB / countCols;

    final selectedScale = overrideScale ??
        (overallBrightness >= 115
            ? PentatonicScale.cMajor
            : PentatonicScale.aMinor);

    final suggestedInstrument = _suggestInstrument(
      avgR: overallR,
      avgB: overallB,
      avgBrightness: overallBrightness,
    );

    final notes = _mapStatsToNotes(columnStats, selectedScale);
    final editorial = buildEditorialFromNotes(
      notes: notes,
      scale: selectedScale,
      avgR: overallR,
      avgG: overallG,
      avgB: overallB,
      avgBrightness: overallBrightness,
    );

    return SonificationResult(
      notes: notes,
      detectedScale: selectedScale,
      suggestedInstrument: suggestedInstrument,
      averageBrightness: overallBrightness,
      editorial: editorial,
    );
  }

  static ArtifactInstrument _suggestInstrument({
    required double avgR,
    required double avgB,
    required double avgBrightness,
  }) {
    final isWarm = avgR > avgB + 18;
    final isCool = avgB > avgR + 18;
    if (isWarm && avgBrightness >= 130) return ArtifactInstrument.guzheng;
    if (isWarm) return ArtifactInstrument.lute;
    if (isCool && avgBrightness >= 120) return ArtifactInstrument.harp;
    if (isCool) return ArtifactInstrument.cello;
    return ArtifactInstrument.feltPiano;
  }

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

  static ArtifactEditorialInfo buildEditorialFromNotes({
    required List<ArtifactNote> notes,
    required PentatonicScale scale,
    required double avgR,
    required double avgG,
    required double avgB,
    required double avgBrightness,
    String? customHeadline,
  }) {
    final isWarm = avgR > avgB + 18;
    final isCool = avgB > avgR + 18;
    final isBright = avgBrightness >= 115;
    final chordSteps = notes.where((n) => n.chordNote != null).length;

    // Warm antique parchment backdrop tinted subtly by the artifact's palette.
    final baseR = (232 + ((avgR - 128) * 0.08)).round().clamp(220, 246);
    final baseG = (220 + ((avgG - 128) * 0.07)).round().clamp(206, 236);
    final baseB = (198 + ((avgB - 128) * 0.08)).round().clamp(182, 222);
    final backdropColor = Color.fromARGB(255, baseR, baseG, baseB);

    final glowColor = Color.fromARGB(
      255,
      avgR.round().clamp(90, 200),
      avgG.round().clamp(75, 170),
      avgB.round().clamp(60, 155),
    );

    final String moodHeadline;
    if (customHeadline != null && customHeadline.trim().isNotEmpty) {
      moodHeadline = customHeadline.trim().toUpperCase();
    } else if (isWarm && isBright) {
      moodHeadline = 'OCHRE\nCHRONICLE';
    } else if (isWarm) {
      moodHeadline = 'SEPIA\nARCHIVE';
    } else if (isCool && isBright) {
      moodHeadline = 'VELLUM\nHORIZON';
    } else if (isCool) {
      moodHeadline = 'STONE\nCHRONICLE';
    } else {
      moodHeadline = 'HISTORY\nTHROUGH TIME';
    }

    final toneCharacter = isWarm
        ? 'warm parchment and earthen ochre tones'
        : isCool
            ? 'cool slate and weathered stone resonances'
            : 'balanced antique monochrome textures';

    final leadStatement =
        'This artifact radiates $toneCharacter—translated from ${notes.length} vertical pixel columns into ${scale.label}.';

    final pullQuote = isBright
        ? '“Every surface preserves a quiet melody waiting for light to read it.”'
        : '“In shadow, pigment, and patina, the oldest stories resonate the deepest.”';

    final minVel = notes.isEmpty
        ? 50
        : notes.map((n) => n.velocity).reduce(min);
    final maxVel = notes.isEmpty
        ? 110
        : notes.map((n) => n.velocity).reduce(max);

    final sections = <EditorialSection>[
      EditorialSection(
        question: 'WHAT DOES THE VISUAL SPECTRUM REVEAL?',
        answer:
            'Average luminance is ${avgBrightness.round()}/255 with a ${isWarm ? 'warm (amber/ochre-dominant)' : isCool ? 'cool (slate/cobalt-dominant)' : 'neutral'} palette. Each vertical slice from left to right shapes the melodic contour.',
      ),
      EditorialSection(
        question: 'WHY DOES IT SOUND LIKE THIS?',
        answer:
            'Mapped to ${scale.label} so every transition remains calm and consonant. $chordSteps of ${notes.length} columns carry warm tones (R > B + 20), adding a gentle harmonic chordNote two scale steps below with velocities from $minVel to $maxVel.',
      ),
    ];

    return ArtifactEditorialInfo(
      headline: moodHeadline,
      leadStatement: leadStatement,
      pullQuote: pullQuote,
      backdropColor: backdropColor,
      glowColor: glowColor,
      sections: sections,
    );
  }

  List<ArtifactNote> _mapStatsToNotes(
    List<_ColumnStat> stats,
    PentatonicScale scale,
  ) {
    final total = stats.length;
    return List<ArtifactNote>.generate(total, (index) {
      final base = _mapSingleStat(stats[index], scale);
      // MAESTRO-inspired phrase breathing: gentle arch swell in the middle
      // and a calm tonic resolution on the final step.
      final phrasePos = total > 1 ? index / (total - 1) : 0.5;
      final archBoost = (sin(phrasePos * pi) * 14).round();
      final shapedVel = (base.velocity + archBoost).clamp(48, 108);

      final isFinalCadence = index == total - 1;
      final resolvedMidi = isFinalCadence ? scale.notes.first : base.midiNote;

      return ArtifactNote(
        midiNote: resolvedMidi,
        chordNote: base.chordNote,
        velocity: shapedVel,
        dominantColor: base.dominantColor,
        brightness: base.brightness,
      );
    });
  }

  ArtifactNote _mapSingleStat(_ColumnStat stat, PentatonicScale scale) {
    final scaleNotes = scale.notes;
    final normalized = (stat.brightness / 255.0).clamp(0.0, 1.0);
    final noteIndex = (normalized * (scaleNotes.length - 1)).round();
    final midiNote = scaleNotes[noteIndex];

    int? chordNote;
    if (stat.avgR > stat.avgB + 20) {
      final chordIndex = max(0, noteIndex - 2);
      if (chordIndex != noteIndex) {
        chordNote = scaleNotes[chordIndex];
      }
    }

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
