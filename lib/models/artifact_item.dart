import 'package:material_ui/material_ui.dart';
import '../services/history_lookup_service.dart';
import 'artifact_editorial.dart';
import 'artifact_instrument.dart';
import 'artifact_note.dart';

/// Supported collector categories in the Community Archive.
const List<String> artifactCategories = [
  'Ceramics',
  'Ancient Coin',
  'Painting & Portrait',
  'Fossil & Relic',
  'Architecture',
];

/// Saved artifact entry in the local Community Archive.
class ArtifactItem {
  const ArtifactItem({
    required this.id,
    required this.name,
    required this.category,
    this.imagePath,
    required this.accentColor,
    required this.scale,
    required this.instrument,
    required this.notes,
    required this.editorial,
    this.history,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String category;
  final String? imagePath;
  final Color accentColor;
  final PentatonicScale scale;
  final ArtifactInstrument instrument;
  final List<ArtifactNote> notes;
  final ArtifactEditorialInfo editorial;
  final HistoricalRecord? history;
  final DateTime createdAt;
}
