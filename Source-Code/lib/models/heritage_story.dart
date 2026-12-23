import 'package:flutter/foundation.dart';

/// One recipe's contribution to a regional heritage story. The note is the
/// recipe's bundled [Recipe.culturalOrigin] text, kept verbatim.
@immutable
class HeritageChapter {
  const HeritageChapter({
    required this.recipeId,
    required this.recipeName,
    required this.note,
  });

  final String recipeId;
  final String recipeName;
  final String note;
}

/// Offline heritage story for a single region of the bundled sample
/// collection.
///
/// Every story is illustrative curated sample content: its chapters are
/// derived only from the bundled recipes' `culturalOrigin` notes, and the
/// shared [sampleDisclaimer] makes that framing explicit in the UI.
@immutable
class HeritageStory {
  const HeritageStory({
    required this.region,
    required this.title,
    required this.lead,
    required this.chapters,
  });

  static const String sampleDisclaimer =
      'Illustrative curated sample content: these notes are drawn from the '
      'bundled Cookiva recipe collection and are not a complete record of a '
      "region's food traditions.";

  final String region;
  final String title;
  final String lead;
  final List<HeritageChapter> chapters;

  List<String> get recipeIds =>
      chapters.map((chapter) => chapter.recipeId).toList(growable: false);

  String get narrative =>
      chapters.map((chapter) => chapter.note).join('\n\n');
}
