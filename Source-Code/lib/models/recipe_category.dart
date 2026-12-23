import 'package:flutter/foundation.dart';

/// Immutable model for a recipe category shown on the Categories screen.
@immutable
class RecipeCategory {
  const RecipeCategory({
    required this.id,
    required this.name,
    required this.description,
    required this.image,
    required this.iconKey,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String description;

  /// Asset path of the bundled category artwork.
  final String image;

  /// Key resolved to an [IconData] by the presentation layer.
  final String iconKey;
  final int sortOrder;

  RecipeCategory copyWith({
    String? id,
    String? name,
    String? description,
    String? image,
    String? iconKey,
    int? sortOrder,
  }) {
    return RecipeCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      image: image ?? this.image,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'description': description,
        'image': image,
        'iconKey': iconKey,
        'sortOrder': sortOrder,
      };

  factory RecipeCategory.fromJson(Map<String, dynamic> json) {
    return RecipeCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      image: json['image'] as String,
      iconKey: json['iconKey'] as String,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name': name,
        'description': description,
        'image': image,
        'icon_key': iconKey,
        'sort_order': sortOrder,
      };

  factory RecipeCategory.fromMap(Map<String, Object?> map) {
    return RecipeCategory(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      image: map['image'] as String,
      iconKey: map['icon_key'] as String,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecipeCategory &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.image == image &&
        other.iconKey == iconKey &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode =>
      Object.hash(id, name, description, image, iconKey, sortOrder);

  @override
  String toString() => 'RecipeCategory($id, $name)';
}
