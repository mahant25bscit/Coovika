import '../core/utils/time_formatter.dart';
import '../data/sources/sample_categories.dart';
import '../models/recipe.dart';

/// Pure, offline text formatter for sharing a recipe.
///
/// The shared text contains only the bundled recipe content and a clearly
/// labelled sample heritage note. It never includes personal data, account
/// details, device identifiers or links.
abstract final class RecipeShareFormatter {
  static const String heritageSampleLabel = 'Heritage note';

  static String subject(Recipe recipe) => '${recipe.name} — Cookiva recipe';

  static String format(Recipe recipe) {
    final buffer = StringBuffer()
      ..writeln(recipe.name)
      ..writeln(
        '${SampleCategories.labelFor(recipe.category)} • ${recipe.region} • '
        '${recipe.isVegetarian ? 'Vegetarian' : 'Non-vegetarian'}',
      )
      ..writeln()
      ..writeln(recipe.description)
      ..writeln()
      ..writeln(
        'Prep: ${TimeFormatter.formatMinutes(recipe.preparationTime)} • '
        'Cook: ${TimeFormatter.formatMinutes(recipe.cookingTime)} • '
        'Serves: ${recipe.servings}',
      )
      ..writeln()
      ..writeln('Ingredients')
      ..writeln('-----------');
    for (final ingredient in recipe.ingredients) {
      buffer.writeln('• $ingredient');
    }
    buffer
      ..writeln()
      ..writeln('Method')
      ..writeln('------');
    for (var i = 0; i < recipe.instructions.length; i++) {
      buffer.writeln('${i + 1}. ${recipe.instructions[i]}');
    }
    if (recipe.cookingTips.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Cooking tips')
        ..writeln('------------');
      for (final tip in recipe.cookingTips) {
        buffer.writeln('• $tip');
      }
    }
    buffer
      ..writeln()
      ..writeln(
        '$heritageSampleLabel (illustrative curated sample content): '
        '${recipe.culturalOrigin}',
      )
      ..writeln()
      ..writeln('Shared from Cookiva — offline heritage recipe companion.');
    return buffer.toString().trimRight();
  }
}
