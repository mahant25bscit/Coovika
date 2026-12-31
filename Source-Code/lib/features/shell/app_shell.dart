import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../repositories/recipe_repository.dart';
import '../explore/screens/explore_screen.dart';
import '../home/screens/home_screen.dart';
import '../profile/screens/profile_screen.dart';
import '../saved/screens/saved_screen.dart';

/// Root shell with persistent destinations and animated tab transitions.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final PageController _pageController;
  late final RecipeRepository _recipeRepository;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _recipeRepository = RecipeRepository();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index < 0 || index >= 4 || index == _currentIndex) return;
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && _currentIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (int index) {
            if (index != _currentIndex) {
              setState(() => _currentIndex = index);
            }
          },
          children: <Widget>[
            HomeScreen(
              onExplore: () => _selectTab(1),
              repository: _recipeRepository,
              isActive: _currentIndex == 0,
            ),
            ExploreScreen(
              repository: _recipeRepository,
              isActive: _currentIndex == 1,
            ),
            SavedScreen(
              repository: _recipeRepository,
              isActive: _currentIndex == 2,
            ),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _selectTab,
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: AppStrings.navHome,
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: AppStrings.navExplore,
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border),
              selectedIcon: Icon(Icons.bookmark),
              label: AppStrings.navSaved,
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: AppStrings.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
