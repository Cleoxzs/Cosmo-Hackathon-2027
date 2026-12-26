import 'dart:math';
import 'dart:typed_data';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

/// Automatic zero-typing identifier for photographed museum artifacts & artworks:
/// 1. Checks filename hints (for gallery images)
/// 2. Runs on-device OCR to read any museum plaque, title, or inscription
/// 3. Matches 4x4 color/luminance signature against iconic artworks & monuments
class VisualIdentifierService {
  static const List<_VisualSignature> _museumCatalog = [
    // Mona Lisa (Leonardo da Vinci): warm olive/ochre sky top, dark umber/brown portrait center & bottom
    _VisualSignature(
      query: 'Mona Lisa',
      topR: 138,
      topG: 130,
      topB: 96,
      midR: 108,
      midG: 86,
      midB: 60,
      botR: 52,
      botG: 42,
      botB: 32,
      aspectPortrait: true,
    ),
    // The Starry Night (Van Gogh): deep cobalt/indigo sky with golden/yellow swirls
    _VisualSignature(
      query: 'The Starry Night',
      topR: 54,
      topG: 82,
      topB: 138,
      midR: 62,
      midG: 88,
      midB: 136,
      botR: 34,
      botG: 48,
      botB: 72,
      aspectPortrait: false,
    ),
    // The Last Supper (Leonardo da Vinci): warm plaster/architectural upper, rich table & robes lower
    _VisualSignature(
      query: 'The Last Supper (Leonardo)',
      topR: 126,
      topG: 108,
      topB: 86,
      midR: 112,
      midG: 90,
      midB: 72,
      botR: 144,
      botG: 128,
      botB: 108,
      aspectPortrait: false,
    ),
    // Girl with a Pearl Earring (Vermeer): dark background, bright ochre turban & blue/gold
    _VisualSignature(
      query: 'Girl with a Pearl Earring',
      topR: 32,
      topG: 34,
      topB: 36,
      midR: 110,
      midG: 98,
      midB: 74,
      botR: 86,
      botG: 72,
      botB: 48,
      aspectPortrait: true,
    ),
    // Ming / Chinese Silk Fortress Scroll: warm aged silk ochre top/mid, ink cavalry bottom
    _VisualSignature(
      query: 'Ming dynasty',
      topR: 174,
      topG: 138,
      topB: 88,
      midR: 196,
      midG: 162,
      midB: 112,
      botR: 158,
      botG: 120,
      botB: 74,
      aspectPortrait: true,
    ),
  ];

  /// Attempts to identify [imagePath] automatically without user typing.
  /// Returns a Wikipedia search query if recognized, or `null` if unknown.
  Future<String?> identifyImage({
    required String imagePath,
    required Uint8List imageBytes,
  }) async {
    // 1. Filename check (for gallery picks like mona_lisa.jpg)
    final fromName = _extractFromFilename(imagePath);
    if (fromName != null) return fromName;

    // 2. On-device OCR for museum plaques, labels, or inscriptions
    final fromOcr = await _extractFromOcr(imagePath);
    if (fromOcr != null) return fromOcr;

    // 3. Visual signature check for iconic paintings/scrolls without text
    return _matchVisualSignature(imageBytes);
  }

  String? _extractFromFilename(String filePath) {
    final fileName = filePath.split(RegExp(r'[/\\]')).last;
    final stem = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    final cleaned = stem
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\b\d+\b'), '')
        .trim();

    final isGeneric = cleaned.isEmpty ||
        RegExp(
          r'^(image|img|dsc|pxl|photo|pic|cap|scaled|screenshot|camera|whatsapp|media)',
          caseSensitive: false,
        ).hasMatch(cleaned);

    if (!isGeneric && cleaned.length >= 3) {
      return cleaned;
    }
    return null;
  }

  Future<String?> _extractFromOcr(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);
      final lines = recognized.blocks
          .expand((b) => b.lines)
          .map((l) => l.text.trim())
          .where((t) =>
              t.length >= 4 &&
              !RegExp(r'^[\d\W]+$').hasMatch(t) &&
              !t.toLowerCase().contains('lorem ipsum'))
          .toList();

      if (lines.isEmpty) return null;

      // Pick the most informative line (preferring capitalized titles 4-48 chars).
      lines.sort((a, b) => b.length.compareTo(a.length));
      final candidate = lines.firstWhere(
        (l) => l.length <= 48,
        orElse: () => lines.first,
      );
      return candidate;
    } catch (_) {
      return null;
    } finally {
      await recognizer.close();
    }
  }

  String? _matchVisualSignature(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    final isPortrait = decoded.height >= decoded.width;
    final small = img.copyResize(
      decoded,
      width: 12,
      height: 12,
      interpolation: img.Interpolation.average,
    );

    final top = _avgBand(small, 0, 4);
    final mid = _avgBand(small, 4, 8);
    final bot = _avgBand(small, 8, 12);

    String? bestQuery;
    double bestDist = double.infinity;

    for (final sig in _museumCatalog) {
      var dist = sqrt(
        pow(top[0] - sig.topR, 2) +
            pow(top[1] - sig.topG, 2) +
            pow(top[2] - sig.topB, 2) +
            pow(mid[0] - sig.midR, 2) +
            pow(mid[1] - sig.midG, 2) +
            pow(mid[2] - sig.midB, 2) +
            pow(bot[0] - sig.botR, 2) +
            pow(bot[1] - sig.botG, 2) +
            pow(bot[2] - sig.botB, 2),
      );
      if (sig.aspectPortrait != isPortrait) {
        dist += 45;
      }
      if (dist < bestDist) {
        bestDist = dist;
        bestQuery = sig.query;
      }
    }

    // Strict threshold so unrelated everyday photos return null ("History Not Known").
    return bestDist <= 95.0 ? bestQuery : null;
  }

  List<double> _avgBand(img.Image image, int yStart, int yEnd) {
    double r = 0, g = 0, b = 0;
    var count = 0;
    for (var y = yStart; y < yEnd; y++) {
      for (var x = 0; x < image.width; x++) {
        final p = image.getPixel(x, y);
        r += p.r.toDouble();
        g += p.g.toDouble();
        b += p.b.toDouble();
        count++;
      }
    }
    if (count == 0) return [0, 0, 0];
    return [r / count, g / count, b / count];
  }
}

class _VisualSignature {
  const _VisualSignature({
    required this.query,
    required this.topR,
    required this.topG,
    required this.topB,
    required this.midR,
    required this.midG,
    required this.midB,
    required this.botR,
    required this.botG,
    required this.botB,
    required this.aspectPortrait,
  });

  final String query;
  final double topR, topG, topB;
  final double midR, midG, midB;
  final double botR, botG, botB;
  final bool aspectPortrait;
}
