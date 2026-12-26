import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:artifact_tone/models/artifact_instrument.dart';
import 'package:artifact_tone/models/artifact_note.dart';
import 'package:artifact_tone/services/history_lookup_service.dart';
import 'package:artifact_tone/services/sonification_service.dart';

void main() {
  test('SonificationService maps warm bright image to C Major with chordNote',
      () async {
    final image = img.Image(width: 32, height: 32);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        image.setPixelRgb(x, y, 220, 140, 80);
      }
    }
    final pngBytes = Uint8List.fromList(img.encodePng(image));

    final service = SonificationService();
    final result = await service.analyzeImageBytes(pngBytes, steps: 16);

    expect(result.notes.length, 16);
    expect(result.detectedScale, PentatonicScale.cMajor);
    expect(result.notes.first.chordNote, isNotNull);
    expect(result.notes.first.velocity, inInclusiveRange(50, 110));
  });

  test('SonificationService maps dark cool image to A Minor without chordNote',
      () async {
    final image = img.Image(width: 32, height: 32);
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        image.setPixelRgb(x, y, 30, 45, 90);
      }
    }
    final pngBytes = Uint8List.fromList(img.encodePng(image));

    final service = SonificationService();
    final result = await service.analyzeImageBytes(pngBytes, steps: 16);

    expect(result.notes.length, 16);
    expect(result.detectedScale, PentatonicScale.aMinor);
    expect(result.notes.first.chordNote, isNull);
    expect(result.notes.first.velocity, inInclusiveRange(50, 110));
  });

  test('All 24 real SoundFont instruments are registered', () {
    expect(ArtifactInstrument.values.length, 24);
  });

  test('HistoryLookupService returns History Not Known on empty query',
      () async {
    final service = HistoryLookupService();
    final record = await service.lookupHistory('');
    expect(record.found, isFalse);
    expect(record.title, 'History Not Known');
  });
}
