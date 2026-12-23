import 'package:material_ui/material_ui.dart';

import '../../models/heritage_story.dart';
import '../../models/recipe.dart';
import '../../services/cookiva_scope.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/recipe_image.dart';
import '../recipes/recipe_details_screen.dart';

/// Pushes the heritage stories index onto the root navigator.
Future<void> openHeritageStories(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => const HeritageStoriesScreen(),
    ),
  );
}

/// Pushes a single regional heritage story onto the root navigator.
Future<void> openHeritageStory(BuildContext context, String region) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => HeritageStoryDetailScreen(storyRegion: region),
    ),
  );
}

/// Compact disclaimer shown wherever curated heritage stories appear.
class HeritageSampleNotice extends StatelessWidget {
  const HeritageSampleNotice({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const Key('heritage_disclaimer'),
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.tertiary.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.auto_stories_outlined,
            size: 18,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              HeritageStory.sampleDisclaimer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onTertiaryContainer,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Index of illustrative regional heritage stories bundled offline.
class HeritageStoriesScreen extends StatelessWidget {
  const HeritageStoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final stories = state.heritageStories;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Heritage stories'),
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              key: const Key('heritage_stories_list'),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: <Widget>[
                Text(
                  'Stories behind the recipes',
                  key: const Key('heritage_stories_title'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Explore the regional notes bundled with the sample recipes '
                  'and jump straight to the dishes that inspired them.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                const HeritageSampleNotice(),
                const SizedBox(height: 18),
                for (final story in stories)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _StoryCard(story: story),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story});

  final HeritageStory story;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = story.chapters.length;
    return Card(
      key: ValueKey<String>('heritage_card_${story.region}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openHeritageStory(context, story.region),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  color: scheme.onTertiaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      story.region,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$count sample ${count == 1 ? 'recipe' : 'recipes'} • '
                      'Illustrative heritage note${count == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full illustrative heritage story for one region, with links back into the
/// recipes whose bundled cultural notes make up the story.
class HeritageStoryDetailScreen extends StatelessWidget {
  const HeritageStoryDetailScreen({super.key, required this.storyRegion});

  final String storyRegion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final story = state.heritageStoryForRegion(storyRegion);

    if (story == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Heritage story')),
        body: EmptyStateView(
          icon: Icons.auto_stories_outlined,
          title: 'Story not available',
          message:
              'This region is not part of the bundled sample collection on '
              'this device.',
          actionLabel: 'Go back',
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(story.region),
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              key: const Key('heritage_story_scroll'),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
              children: <Widget>[
                Text(
                  story.title,
                  key: const Key('heritage_story_title'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  story.lead,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                const HeritageSampleNotice(),
                const SizedBox(height: 20),
                for (final chapter in story.chapters) ...<Widget>[
                  _ChapterCard(chapter: chapter),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 8),
                Text(
                  'Recipes in this story',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final recipeId in story.recipeIds)
                  _StoryRecipeTile(
                    recipe: state.recipeById(recipeId),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({required this.chapter});

  final HeritageChapter chapter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.local_dining_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  chapter.recipeName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            chapter.note,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
          ),
        ],
      ),
    );
  }
}

class _StoryRecipeTile extends StatelessWidget {
  const _StoryRecipeTile({required this.recipe});

  final Recipe? recipe;

  @override
  Widget build(BuildContext context) {
    final recipe = this.recipe;
    if (recipe == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey<String>('heritage_recipe_${recipe.id}'),
        onTap: () => openRecipeDetails(context, recipe),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: <Widget>[
              RecipeImage(
                assetPath: recipe.image,
                width: 64,
                height: 52,
                borderRadius: BorderRadius.circular(12),
                semanticLabel: '${recipe.name} illustration',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      recipe.region,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
