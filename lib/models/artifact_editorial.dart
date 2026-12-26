import 'package:material_ui/material_ui.dart';

/// One editorial Q&A / historical insight block.
class EditorialSection {
  const EditorialSection({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}

/// Adaptive antique-parchment editorial profile generated from the scanned image.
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
