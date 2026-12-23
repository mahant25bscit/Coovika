import 'package:material_ui/material_ui.dart';

import '../../services/cookiva_scope.dart';
import '../../services/explore_controller.dart';
import '../../widgets/empty_state_view.dart';
import '../categories/categories_screen.dart';
import '../explore/explore_screen.dart';
import '../favourites/favourites_screen.dart';
import '../home/home_screen.dart';
import '../settings/settings_screen.dart';

/// Root navigation shell with the five Material 3 NavigationBar destinations:
/// Home, Explore, Categories, Favourites and Settings.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static const int homeTab = 0;
  static const int exploreTab = 1;
  static const int categoriesTab = 2;
  static const int favouritesTab = 3;
  static const int settingsTab = 4;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final ExploreController _explore = ExploreController();
  int _index = MainShell.homeTab;

  @override
  void dispose() {
    _explore.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  void _openExploreWithCategory(String categoryId) {
    _explore.showCategory(categoryId);
    _selectTab(MainShell.exploreTab);
  }

  void _openExploreWithRegion(String region) {
    _explore.showRegion(region);
    _selectTab(MainShell.exploreTab);
  }

  void _openExploreWithSearch(String query) {
    _explore.showSearch(query);
    _selectTab(MainShell.exploreTab);
  }

  void _openAllRecipes() {
    _explore.clearFilters();
    _selectTab(MainShell.exploreTab);
  }

  @override
  Widget build(BuildContext context) {
    final state = CookivaScope.of(context);
    final theme = Theme.of(context);

    final Widget body;
    if (state.isLoading && state.recipes.isEmpty) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Opening your offline recipe library…',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    } else if (state.hasError && state.recipes.isEmpty) {
      body = EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'We could not open the library',
        message: state.errorMessage ??
            'Something went wrong while loading the offline collection.',
        actionLabel: 'Try again',
        onAction: state.initialize,
      );
    } else {
      body = IndexedStack(
        index: _index,
        children: <Widget>[
          HomeScreen(
            onSearch: _openExploreWithSearch,
            onOpenAllRecipes: _openAllRecipes,
            onOpenCategory: _openExploreWithCategory,
            onOpenCategories: () => _selectTab(MainShell.categoriesTab),
            onOpenRegion: _openExploreWithRegion,
            onOpenFavourites: () => _selectTab(MainShell.favouritesTab),
          ),
          ExploreScreen(controller: _explore),
          CategoriesScreen(onOpenCategory: _openExploreWithCategory),
          FavouritesScreen(
            onExplore: () {
              _explore.clearFilters();
              _selectTab(MainShell.exploreTab);
            },
          ),
          const SettingsScreen(),
        ],
      );
    }

    return PopScope(
      canPop: _index == MainShell.homeTab,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _index != MainShell.homeTab) {
          setState(() => _index = MainShell.homeTab);
        }
      },
      child: Scaffold(
        body: body,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _selectTab,
            destinations: const <NavigationDestination>[
              NavigationDestination(
                key: ValueKey<String>('nav_home'),
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
                tooltip: 'Home',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav_explore'),
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore_rounded),
                label: 'Explore',
                tooltip: 'Explore recipes',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav_categories'),
                icon: Icon(Icons.category_outlined),
                selectedIcon: Icon(Icons.category_rounded),
                label: 'Categories',
                tooltip: 'Recipe categories',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav_favourites'),
                icon: Icon(Icons.favorite_border_rounded),
                selectedIcon: Icon(Icons.favorite_rounded),
                label: 'Favourites',
                tooltip: 'Favourites',
              ),
              NavigationDestination(
                key: ValueKey<String>('nav_settings'),
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
                tooltip: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
