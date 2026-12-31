class CulturalStory {
  const CulturalStory({
    required this.title,
    required this.narrative,
    required this.tradition,
  });

  final String title;
  final String narrative;
  final String tradition;

  Map<String, Object?> toJson() => <String, Object?>{
    'title': title,
    'narrative': narrative,
    'tradition': tradition,
  };

  factory CulturalStory.fromJson(Map<String, Object?> json) {
    final Object? title = json['title'];
    final Object? narrative = json['narrative'];
    final Object? tradition = json['tradition'];
    if (title is! String || narrative is! String || tradition is! String) {
      throw const FormatException('Cultural story fields must be text.');
    }
    return CulturalStory(
      title: title,
      narrative: narrative,
      tradition: tradition,
    );
  }
}
