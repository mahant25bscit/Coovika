import '../../models/heritage_story.dart';
import '../../models/recipe.dart';
import 'sample_recipes.dart';

/// Builds one illustrative [HeritageStory] per region present in [recipes].
///
/// The story text is derived only from each recipe's existing bundled
/// `culturalOrigin` note; no new historical claims are introduced.
List<HeritageStory> buildSampleHeritageStories(List<Recipe> recipes) {
  final byRegion = <String, List<Recipe>>{};
  for (final recipe in recipes) {
    byRegion.putIfAbsent(recipe.region, () => <Recipe>[]).add(recipe);
  }
  final regions = byRegion.keys.toList()..sort();
  return <HeritageStory>[
    for (final region in regions)
      HeritageStory(
        region: region,
        title: '$region — Heritage & story',
        lead:
            'Illustrative sample notes drawn from the ${byRegion[region]!.length} '
            'bundled $region ${byRegion[region]!.length == 1 ? 'recipe' : 'recipes'}. '
            'Regional traditions vary between households and communities — this '
            'is a small curated sample, not a complete record.',
        chapters: <HeritageChapter>[
          for (final recipe in byRegion[region]!)
            HeritageChapter(
              recipeId: recipe.id,
              recipeName: recipe.name,
              note: recipe.culturalOrigin,
            ),
        ],
      ),
  ];
}

/// Stories for the bundled sample catalogue (14 regions).
final List<HeritageStory> sampleHeritageStories =
    List<HeritageStory>.unmodifiable(buildSampleHeritageStories(sampleRecipes));

/// Finds the story for [region] in [stories], or `null` when the region has
/// no bundled recipe.
HeritageStory? findHeritageStory(
  List<HeritageStory> stories,
  String region,
) {
  for (final story in stories) {
    if (story.region == region) return story;
  }
  return null;
}
