class RecipeRegion {
  const RecipeRegion({
    required this.id,
    required this.name,
    required this.state,
    required this.description,
  });

  final String id;
  final String name;
  final String state;
  final String description;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'state': state,
    'description': description,
  };

  factory RecipeRegion.fromJson(Map<String, Object?> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    final Object? state = json['state'];
    final Object? description = json['description'];
    if (id is! String ||
        name is! String ||
        state is! String ||
        description is! String) {
      throw const FormatException('Recipe region fields must be text.');
    }
    return RecipeRegion(
      id: id,
      name: name,
      state: state,
      description: description,
    );
  }
}
