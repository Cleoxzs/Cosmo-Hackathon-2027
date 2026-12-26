import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import 'sonification_service.dart';

/// Penyimpanan in-memory sederhana untuk Arsip Komunitas dan fitur Mix / Layer.
class ArchiveStore extends ChangeNotifier {
  ArchiveStore() {
    _items.addAll(_buildInitialDummyItems());
  }

  final List<ArtifactItem> _items = [];
  final List<String> _selectedForMixIds = [];

  List<ArtifactItem> get items => List.unmodifiable(_items);
  List<String> get selectedForMixIds => List.unmodifiable(_selectedForMixIds);

  List<ArtifactItem> get selectedMixItems => _items
      .where((item) => _selectedForMixIds.contains(item.id))
      .toList(growable: false);

  bool isSelectedForMix(String id) => _selectedForMixIds.contains(id);

  void addArtifact(ArtifactItem item) {
    _items.insert(0, item);
    notifyListeners();
  }

  /// Memilih hingga 2 item untuk diputar bersamaan sebagai ambient soundscape.
  void toggleMixSelection(String id) {
    if (_selectedForMixIds.contains(id)) {
      _selectedForMixIds.remove(id);
    } else {
      if (_selectedForMixIds.length >= 2) {
        _selectedForMixIds.removeAt(0);
      }
      _selectedForMixIds.add(id);
    }
    notifyListeners();
  }

  void clearMixSelection() {
    _selectedForMixIds.clear();
    notifyListeners();
  }

  List<ArtifactItem> _buildInitialDummyItems() {
    return [
      ArtifactItem(
        id: 'dummy-ming-vase',
        name: 'Guci Porselen Ming',
        category: 'Keramik',
        accentColor: const Color(0xFF4A7C9B),
        scale: PentatonicScale.cMajor,
        notes: SonificationService.generateDummyNotes(
          scale: PentatonicScale.cMajor,
          baseColor: const Color(0xFF4A7C9B),
          seed: 11,
        ),
        editorial: const ArtifactEditorialInfo(
          headline: 'PORCELAIN\nHORIZON',
          leadStatement:
              'Glasir biru kobalt di atas porselen putih yang memantulkan ketenangan dan kejernihan nada C Major Pentatonic.',
          pullQuote:
              '“Cobalt pigment fired at 1,300°C becomes a calm, crystalline chord.”',
          backdropColor: Color(0xFF101C26),
          glowColor: Color(0xFF4A7C9B),
          sections: [
            EditorialSection(
              question: 'WHAT DEFINES THIS ARTIFACT?',
              answer:
                  'Motif kobalt pada keramik bergaya Dinasti Ming memiliki kontras tinggi antara biru tua dan putih gading, menghasilkan lompatan interval pentatonik yang jernih dan lapang.',
            ),
            EditorialSection(
              question: 'HOW DOES IT SOUND?',
              answer:
                  'Dipetakan ke C Major Pentatonic dengan tempo stabil untuk menghadirkan suasana galeri keramik yang tenang.',
            ),
          ],
        ),
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      ArtifactItem(
        id: 'dummy-majapahit-coin',
        name: 'Koin Perak Majapahit',
        category: 'Koin Kuno',
        accentColor: const Color(0xFF9C7A4C),
        scale: PentatonicScale.aMinor,
        notes: SonificationService.generateDummyNotes(
          scale: PentatonicScale.aMinor,
          baseColor: const Color(0xFF9C7A4C),
          seed: 23,
        ),
        editorial: const ArtifactEditorialInfo(
          headline: 'SOVEREIGN\nEMBER',
          leadStatement:
              'Patina perunggu keemasan yang merekam jejak perdagangan Nusantara dalam alunan A Minor Pentatonic.',
          pullQuote:
              '“Every worn edge carries the warmth of centuries passed from hand to hand.”',
          backdropColor: Color(0xFF28160B),
          glowColor: Color(0xFF9C7A4C),
          sections: [
            EditorialSection(
              question: 'WHAT DEFINES THIS ARTIFACT?',
              answer:
                  'Permukaan koin yang teroksidasi hangat memicu chordNote lembut pada kolom-kolom berwarna tembaga, menciptakan lapisan harmoni yang intim.',
            ),
            EditorialSection(
              question: 'HOW DOES IT SOUND?',
              answer:
                  'Nuansa A Minor Pentatonic memberikan karakter misterius namun hangat, cocok didengarkan saat meneliti detail ukiran koin.',
            ),
          ],
        ),
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      ArtifactItem(
        id: 'dummy-ammonite-fossil',
        name: 'Fosil Ammonite Purba',
        category: 'Fosil',
        accentColor: const Color(0xFF6B655B),
        scale: PentatonicScale.aMinor,
        notes: SonificationService.generateDummyNotes(
          scale: PentatonicScale.aMinor,
          baseColor: const Color(0xFF6B655B),
          seed: 37,
        ),
        editorial: const ArtifactEditorialInfo(
          headline: 'SPIRAL\nSEDIMENT',
          leadStatement:
              'Geometri spiral purba yang membatu dalam gradasi batu kapur gelap dan gema ambient yang dalam.',
          pullQuote:
              '“Time carved into mineral chambers, now echoing as slow pentatonic waves.”',
          backdropColor: Color(0xFF1A1815),
          glowColor: Color(0xFF8C8273),
          sections: [
            EditorialSection(
              question: 'WHAT DEFINES THIS ARTIFACT?',
              answer:
                  'Pola ruang spiral Ammonite menghasilkan perubahan kecerahan bertahap dari kiri ke kanan, membentuk gelombang melodi naik-turun yang organis.',
            ),
            EditorialSection(
              question: 'HOW DOES IT SOUND?',
              answer:
                  'Berjalan di A Minor Pentatonic dengan dinamika velocity halus untuk menemani eksplorasi koleksi geologi.',
            ),
          ],
        ),
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
  }
}
