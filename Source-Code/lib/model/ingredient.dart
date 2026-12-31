class Ingredient {
  const Ingredient({
    required this.name,
    required this.quantity,
    this.isOptional = false,
  });

  final String name;
  final String quantity;
  final bool isOptional;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'quantity': quantity,
    'isOptional': isOptional,
  };

  factory Ingredient.fromJson(Map<String, Object?> json) {
    final Object? name = json['name'];
    final Object? quantity = json['quantity'];
    final Object? isOptional = json['isOptional'];
    if (name is! String || quantity is! String) {
      throw const FormatException('Ingredient name and quantity must be text.');
    }
    if (isOptional != null && isOptional is! bool) {
      throw const FormatException('Ingredient isOptional must be a boolean.');
    }
    return Ingredient(
      name: name,
      quantity: quantity,
      isOptional: isOptional == true,
    );
  }
}
