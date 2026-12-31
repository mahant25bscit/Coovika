class RecipeCategory {
  const RecipeCategory({
    required this.id,
    required this.name,
    required this.description,
  });

  final String id;
  final String name;
  final String description;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'description': description,
  };

  factory RecipeCategory.fromJson(Map<String, Object?> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    final Object? description = json['description'];
    if (id is! String || name is! String || description is! String) {
      throw const FormatException('Recipe category fields must be text.');
    }
    return RecipeCategory(id: id, name: name, description: description);
  }
}
