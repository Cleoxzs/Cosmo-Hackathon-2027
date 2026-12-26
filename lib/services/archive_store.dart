import 'package:material_ui/material_ui.dart';
import '../models/artifact_editorial.dart';
import '../models/artifact_instrument.dart';
import '../models/artifact_item.dart';
import '../models/artifact_note.dart';
import 'history_lookup_service.dart';
import 'sonification_service.dart';

/// In-memory Community Archive with 3 English historical collector entries.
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
        id: 'dummy-davinci-monalisa',
        name: 'Leonardo da Vinci — Mona Lisa',
        category: 'Painting & Portrait',
        accentColor: const Color(0xFF9E7B52),
        scale: PentatonicScale.cMajor,
        instrument: ArtifactInstrument.lute,
        notes: SonificationService.generateDummyNotes(
          scale: PentatonicScale.cMajor,
          baseColor: const Color(0xFF9E7B52),
          seed: 11,
        ),
        history: const HistoricalRecord(
          found: true,
          title: 'Leonardo da Vinci',
          subtitle: 'Italian Renaissance polymath (1452–1519)',
          summary:
              'Leonardo di ser Piero da Vinci was an Italian polymath of the High Renaissance who was active as a painter, draughtsman, engineer, scientist, theorist, sculptor, and architect. His portrait Mona Lisa (c. 1503–1519) is famed for sfumato shading and its enigmatic expression.',
        ),
        editorial: const ArtifactEditorialInfo(
          headline: 'RENAISSANCE\nSFUMATO',
          leadStatement:
              'Warm umber glazes and golden oil tones translated into Renaissance Lute and C Major Pentatonic harmonies.',
          pullQuote:
              '“Art is never finished, only abandoned—and now heard across time.”',
          backdropColor: Color(0xFFF2E7D3),
          glowColor: Color(0xFF9E7B52),
          sections: [
            EditorialSection(
              question: 'WHAT DOES THE VISUAL SPECTRUM REVEAL?',
              answer:
                  'Layered Renaissance oil glazes create gentle luminance transitions from warm amber highlights to deep umber shadows.',
            ),
            EditorialSection(
              question: 'WHY THIS INSTRUMENT?',
              answer:
                  'Paired with a real Lute preset from the bundled SoundFont to evoke 16th-century Florentine court music.',
            ),
          ],
        ),
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      ArtifactItem(
        id: 'dummy-ming-fortress',
        name: 'Ming Frontier Scroll',
        category: 'Painting & Portrait',
        accentColor: const Color(0xFFC29A63),
        scale: PentatonicScale.cMajor,
        instrument: ArtifactInstrument.guzheng,
        notes: SonificationService.generateDummyNotes(
          scale: PentatonicScale.cMajor,
          baseColor: const Color(0xFFC29A63),
          seed: 23,
        ),
        history: const HistoricalRecord(
          found: true,
          title: 'Ming dynasty',
          subtitle: 'Imperial dynasty of China (1368–1644)',
          summary:
              'The Ming dynasty was an imperial dynasty of China, ruling from 1368 to 1644 following the collapse of the Yuan dynasty. Known for monumental frontier fortifications, silk scroll painting, and blue-and-white porcelain.',
        ),
        editorial: const ArtifactEditorialInfo(
          headline: 'IMPERIAL\nFRONTIER',
          leadStatement:
              'Aged silk ochre and ink-wash fortress silhouettes resonating through plucked Guzheng pentatonic strings.',
          pullQuote:
              '“Sandstone ramparts and silk scrolls carry the rhythm of ancient caravans.”',
          backdropColor: Color(0xFFF3E8D2),
          glowColor: Color(0xFFC29A63),
          sections: [
            EditorialSection(
              question: 'WHAT DOES THE VISUAL SPECTRUM REVEAL?',
              answer:
                  'Broad ochre silk expanses trigger warm chordNotes, balanced by crisp dark ink strokes along the lower horizon.',
            ),
            EditorialSection(
              question: 'WHY THIS INSTRUMENT?',
              answer:
                  'Guzheng captures the authentic plucked silk-string resonance of traditional Chinese historical scrolls.',
            ),
          ],
        ),
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      ArtifactItem(
        id: 'dummy-majapahit-coin',
        name: 'Majapahit Bronze Coin',
        category: 'Ancient Coin',
        accentColor: const Color(0xFF7D6144),
        scale: PentatonicScale.aMinor,
        instrument: ArtifactInstrument.gamelan,
        notes: SonificationService.generateDummyNotes(
          scale: PentatonicScale.aMinor,
          baseColor: const Color(0xFF7D6144),
          seed: 37,
        ),
        history: const HistoricalRecord(
          found: true,
          title: 'Majapahit',
          subtitle: 'Javanese Hindu-Buddhist thalassocratic empire (1293–1527)',
          summary:
              'Majapahit was a Javanese Hindu-Buddhist thalassocratic empire in Southeast Asia based on the island of Java. At its peak, it was one of the greatest empires in the history of Indonesia and Southeast Asia.',
        ),
        editorial: const ArtifactEditorialInfo(
          headline: 'SOVEREIGN\nBRONZE',
          leadStatement:
              'Oxidized bronze patina mapped into meditative Gamelan metallophone tones in A Minor Pentatonic.',
          pullQuote:
              '“Every worn edge records centuries of maritime trade and craft.”',
          backdropColor: Color(0xFFEDE1CC),
          glowColor: Color(0xFF7D6144),
          sections: [
            EditorialSection(
              question: 'WHAT DOES THE VISUAL SPECTRUM REVEAL?',
              answer:
                  'Dark weathered bronze tones yield subtle, contemplative intervals in A Minor Pentatonic.',
            ),
            EditorialSection(
              question: 'WHY THIS INSTRUMENT?',
              answer:
                  'Gamelan metallophones mirror the bronze-forging heritage of Nusantara.',
            ),
          ],
        ),
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
  }
}
