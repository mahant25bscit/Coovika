import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../services/cookiva_scope.dart';
import '../../services/cookiva_state.dart';
import '../../widgets/clear_favourites_dialog.dart';

/// Settings tab: theme selection (Light / Dark / System), offline & privacy
/// information, data controls and About Cookiva.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _clearFavourites(
    BuildContext context,
    CookivaState state,
  ) async {
    final confirmed = await showClearFavouritesDialog(
      context,
      count: state.favouriteRecipes.length,
    );
    if (confirmed) {
      await state.clearFavourites();
    }
  }

  Future<void> _showInfoSheet(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String body,
    List<String> details = const <String>[],
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: scheme.onPrimaryContainer,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    body,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                  ),
                  if (details.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 14),
                    for (final detail in details)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                                color: scheme.tertiary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                detail,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Got it'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAboutDialog(BuildContext context) {
    final theme = Theme.of(context);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 64,
              height: 64,
              fit: BoxFit.cover,
              semanticLabel: 'Cookiva app logo',
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.restaurant_menu_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          title: const Text('Cookiva'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Version ${AppConstants.appVersion} (build ${AppConstants.buildNumber})',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  AppConstants.appDescription,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 12),
                Text(
                  AppConstants.culturalRespectNotice,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 12),
                Text(
                  AppConstants.sampleDataNotice,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  String _themeStatus(BuildContext context, ThemeMode mode) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (mode) {
      ThemeMode.light => 'Light theme is active.',
      ThemeMode.dark => 'Dark theme is active.',
      ThemeMode.system =>
        'Following your device setting — currently ${isDark ? 'dark' : 'light'}.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = CookivaScope.of(context);
    final favouriteCount = state.favouriteRecipes.length;
    final hasFavourites = favouriteCount > 0;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        key: const PageStorageKey<String>('settings_scroll'),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Settings',
                        key: const Key('settings_title'),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Make Cookiva feel at home',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _SettingsSectionLabel('Appearance'),
                      Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.contrast_rounded,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              'Theme',
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Choose Light, Dark or match your device',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: scheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    width: double.infinity,
                                    child: SegmentedButton<ThemeMode>(
                                      key: const Key('settings_theme_selector'),
                                      showSelectedIcon: false,
                                      segments: const <ButtonSegment<ThemeMode>>[
                                        ButtonSegment<ThemeMode>(
                                          value: ThemeMode.light,
                                          label: Text('Light'),
                                          icon: Icon(Icons.light_mode_outlined),
                                        ),
                                        ButtonSegment<ThemeMode>(
                                          value: ThemeMode.dark,
                                          label: Text('Dark'),
                                          icon: Icon(Icons.dark_mode_outlined),
                                        ),
                                        ButtonSegment<ThemeMode>(
                                          value: ThemeMode.system,
                                          label: Text('System'),
                                          icon: Icon(
                                            Icons.brightness_auto_outlined,
                                          ),
                                        ),
                                      ],
                                      selected: <ThemeMode>{state.themeMode},
                                      onSelectionChanged: (selection) {
                                        state.setThemeMode(selection.first);
                                      },
                                      style: ButtonStyle(
                                        minimumSize:
                                            const WidgetStatePropertyAll<Size>(
                                          Size(0, 48),
                                        ),
                                        backgroundColor:
                                            WidgetStateProperty.resolveWith(
                                          (states) =>
                                              states.contains(
                                                WidgetState.selected,
                                              )
                                                  ? scheme.primaryContainer
                                                  : scheme.surface,
                                        ),
                                        foregroundColor:
                                            WidgetStateProperty.resolveWith(
                                          (states) =>
                                              states.contains(
                                                WidgetState.selected,
                                              )
                                                  ? scheme.onPrimaryContainer
                                                  : scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.7),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 17,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _themeStatus(context, state.themeMode),
                                      key: const Key('settings_theme_status'),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _SettingsSectionLabel('Offline & Privacy'),
                      Card(
                        child: Column(
                          children: <Widget>[
                            const ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Icon(Icons.wifi_off_rounded),
                              title: Text('Works fully offline'),
                              subtitle: Text(
                                'Recipes, artwork and favourites live on your device',
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.7),
                            ),
                            const ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Icon(Icons.shield_outlined),
                              title: Text('Private by design'),
                              subtitle: Text(
                                'No accounts, ads, analytics or internet permission',
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.7),
                            ),
                            ListTile(
                              key: const Key('settings_offline_tile'),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: const Icon(Icons.privacy_tip_outlined),
                              title: const Text('Offline & privacy details'),
                              subtitle:
                                  const Text('How your data stays on this device'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => _showInfoSheet(
                                context,
                                title: 'Offline & privacy',
                                icon: Icons.privacy_tip_outlined,
                                body: AppConstants.offlineNotice,
                                details: <String>[
                                  'Storage: ${state.recipes.length} recipes, ${state.categories.length} categories and $favouriteCount saved ${favouriteCount == 1 ? 'favourite' : 'favourites'} stored locally.',
                                  'Appearance preference: ${state.themeMode.name} mode saved on this device.',
                                  'Images: original offline illustrations bundled with the app — no image downloads.',
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _SettingsSectionLabel('Your data'),
                      Card(
                        child: ListTile(
                          key: const Key('settings_clear_favourites'),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          enabled: hasFavourites,
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            color: hasFavourites
                                ? scheme.error
                                : scheme.onSurfaceVariant.withValues(
                                    alpha: 0.5,
                                  ),
                          ),
                          title: Text(
                            'Clear all favourites',
                            style: TextStyle(
                              color: hasFavourites
                                  ? scheme.error
                                  : scheme.onSurfaceVariant.withValues(
                                      alpha: 0.6,
                                    ),
                            ),
                          ),
                          subtitle: Text(
                            hasFavourites
                                ? 'Remove $favouriteCount saved ${favouriteCount == 1 ? 'recipe' : 'recipes'} from this device'
                                : 'No favourites saved yet',
                          ),
                          onTap: hasFavourites
                              ? () => _clearFavourites(context, state)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _SettingsSectionLabel('About Cookiva'),
                      Card(
                        child: Column(
                          children: <Widget>[
                            ListTile(
                              key: const Key('settings_about_tile'),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: const Icon(Icons.info_outline_rounded),
                              title: const Text('About Cookiva'),
                              subtitle: Text(
                                'Version ${AppConstants.appVersion} (build ${AppConstants.buildNumber})',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => _showAboutDialog(context),
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.7),
                            ),
                            ListTile(
                              key: const Key('settings_dataset_tile'),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: const Icon(Icons.menu_book_outlined),
                              title: const Text('Curated sample dataset'),
                              subtitle: Text(
                                '${state.recipes.length} recipes • ${state.categories.length} categories • ${state.regions.length} regions',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => _showInfoSheet(
                                context,
                                title: 'Curated sample dataset',
                                icon: Icons.menu_book_outlined,
                                body: AppConstants.sampleDataNotice,
                                details: <String>[
                                  '${state.recipes.length} recipes across ${state.categories.length} categories and ${state.regions.length} regions, with ${state.vegetarianCount} vegetarian and ${state.nonVegetarianCount} non-vegetarian dishes.',
                                  AppConstants.culturalRespectNotice,
                                  'Dish artwork is original, procedurally drawn illustration created for Cookiva and bundled offline.',
                                ],
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.7),
                            ),
                            const ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Icon(Icons.favorite_outline_rounded),
                              title: Text('Made for culture & heritage'),
                              subtitle: Text(AppConstants.appTagline),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        key: const Key('settings_sample_notice'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Sample data notice',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppConstants.sampleDataNotice,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          'Cookiva ${AppConstants.appVersion}  •  Offline-first heritage recipe companion',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
      ),
    );
  }
}
