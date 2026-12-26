import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_note.dart';

/// Hasil analisis visual gambar menjadi urutan nada pentatonik & info editorial.
class SonificationResult {
  const SonificationResult({
    required this.notes,
    required this.detectedScale,
    required this.averageBrightness,
    required this.editorial,
  });

  final List<ArtifactNote> notes;
  final PentatonicScale detectedScale;
  final double averageBrightness;
  final ArtifactEditorialInfo editorial;
}

/// Service inti Image-to-Music untuk mengubah gambar artefak menjadi nada ambient
/// sekaligus menyusun informasi editorial adaptif untuk dibaca sambil mendengarkan.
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
      averageBrightness: overallBrightness,
      editorial: editorial,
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

  /// Menyusun narasi editorial & palet warna latar adaptif dari hasil pindai.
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

    // Turunkan warna latar belakang yang dalam & kaya dari warna dominan foto
    // agar teks editorial berwarna krem/putih tetap nyaman dibaca.
    final baseR = (avgR * 0.22).round().clamp(14, 54);
    final baseG = (avgG * 0.18).round().clamp(12, 42);
    final baseB = (avgB * 0.22).round().clamp(14, 52);
    final backdropColor = Color.fromARGB(255, baseR, baseG, baseB);

    final glowColor = Color.fromARGB(
      255,
      avgR.round().clamp(60, 235),
      avgG.round().clamp(55, 220),
      avgB.round().clamp(60, 235),
    );

    final String moodHeadline;
    if (customHeadline != null && customHeadline.trim().isNotEmpty) {
      moodHeadline = customHeadline.trim().toUpperCase();
    } else if (isWarm && isBright) {
      moodHeadline = 'SUNLIT\nRELIC';
    } else if (isWarm) {
      moodHeadline = 'EMBER\nARCHIVE';
    } else if (isCool && isBright) {
      moodHeadline = 'CELESTIAL\nGLAZE';
    } else if (isCool) {
      moodHeadline = 'MIDNIGHT\nPATINA';
    } else {
      moodHeadline = 'TIMELESS\nECHO';
    }

    final toneCharacter = isWarm
        ? 'nada hangat bernuansa tanah dan cahaya senja'
        : isCool
            ? 'resonansi sejuk yang tenang dan kontemplatif'
            : 'keseimbangan monokrom yang lembut dan meditatif';

    final leadStatement =
        'Artefak ini memancarkan $toneCharacter—diterjemahkan langsung dari ${notes.length} kolom piksel ke ${scale.label}.';

    final pullQuote = isBright
        ? '“Every surface holds a quiet melody waiting for light to read it.”'
        : '“In shadow and patina, the oldest stories resonate the deepest.”';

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
            'Rata-rata kecerahan objek berada di ${avgBrightness.round()}/255 dengan karakter warna ${isWarm ? 'hangat (dominan merah/amber)' : isCool ? 'dingin (dominan biru/batu)' : 'netral seimbang'}. Setiap garis vertikal pada foto dipindai dari kiri ke kanan untuk membentuk kontur melodi yang unik.',
      ),
      EditorialSection(
        question: 'WHY DOES IT SOUND LIKE THIS?',
        answer:
            'Sistem memilih ${scale.label} agar setiap transisi antar piksel tetap harmonis tanpa nada sumbang. Sebanyak $chordSteps dari ${notes.length} langkah memiliki warna hangat (R > B + 20) sehingga memicu chordNote lembut dua langkah di bawah nada utama, dengan dinamika velocity $minVel–$maxVel.',
      ),
      EditorialSection(
        question: 'HOW TO EXPERIENCE THIS PIECE?',
        answer:
            'Biarkan garis pemindai bergerak perlahan sambil membaca detail permukaan, retakan halus, atau kilau koleksi Anda. Anda dapat mengganti tempo (Slow 800ms untuk suasana museum, Fast 450ms untuk ritme lebih hidup) atau memadukannya dengan artefak lain di tab Arsip.',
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
