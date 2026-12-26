import 'package:material_ui/material_ui.dart';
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
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
  }
}
