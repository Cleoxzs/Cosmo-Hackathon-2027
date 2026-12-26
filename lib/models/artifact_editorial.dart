import 'package:material_ui/material_ui.dart';

/// Satu blok informasi editorial (gaya majalah/museum Q&A) tentang artefak.
class EditorialSection {
  const EditorialSection({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}

/// Informasi editorial & palet adaptif yang dihasilkan dari foto artefak
/// agar pengguna bisa membaca cerita visualnya sambil mendengarkan musik.
class ArtifactEditorialInfo {
  const ArtifactEditorialInfo({
    required this.headline,
    required this.leadStatement,
    required this.pullQuote,
    required this.backdropColor,
    required this.glowColor,
    required this.sections,
  });

  final String headline;
  final String leadStatement;
  final String pullQuote;
  final Color backdropColor;
  final Color glowColor;
  final List<EditorialSection> sections;
}
