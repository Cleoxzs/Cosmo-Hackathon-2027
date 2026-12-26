import 'package:material_ui/material_ui.dart';
import 'artifact_editorial.dart';
import 'artifact_note.dart';

/// Kategori artefak/koleksi yang didukung di Arsip Komunitas.
const List<String> artifactCategories = [
  'Keramik',
  'Koin Kuno',
  'Fosil',
  'Lainnya',
];

/// Model item artefak tersimpan di arsip lokal/komunitas.
class ArtifactItem {
  const ArtifactItem({
    required this.id,
    required this.name,
    required this.category,
    this.imagePath,
    required this.accentColor,
    required this.scale,
    required this.notes,
    required this.editorial,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String category;
  final String? imagePath;
  final Color accentColor;
  final PentatonicScale scale;
  final List<ArtifactNote> notes;
  final ArtifactEditorialInfo editorial;
  final DateTime createdAt;
}
