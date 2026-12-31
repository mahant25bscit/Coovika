import 'package:coovika/app.dart';
import 'package:coovika/core/constants/app_constants.dart';
import 'package:coovika/core/constants/app_strings.dart';
import 'package:coovika/features/onboarding/screens/splash_screen.dart';
import 'package:coovika/features/shell/app_shell.dart';
import 'package:coovika/services/onboarding_preferences.dart';
import 'package:coovika/shared/widgets/coovika_components.dart';
import 'package:coovika/themes/app_colors.dart';
import 'package:coovika/themes/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('First launch can skip onboarding and persist completion', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(const CoovikaApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.onboardingPageOneTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.onboardingNext));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.onboardingPageTwoTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.onboardingSkip));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(OnboardingPreferences.completionKey), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const CoovikaApp());
    await tester.pump(AppConstants.splashDuration);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text(AppStrings.onboardingSkip), findsNothing);
  });

  test('light and dark themes expose the shared heritage design system', () {
    final ThemeData light = AppTheme.light;
    final ThemeData dark = AppTheme.dark;

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.primary, AppColors.terracotta);
    expect(dark.colorScheme.primary, AppColors.terracottaDark);
    expect(light.colorScheme.secondary, AppColors.leaf);
    expect(light.colorScheme.tertiary, AppColors.turmeric);
    expect(light.textTheme.titleLarge?.fontWeight, FontWeight.w700);
    expect(light.cardTheme.margin?.vertical, AppConstants.spacingXs * 2);
    expect(light.inputDecorationTheme.filled, isTrue);
  });

  testWidgets('Coovika shell renders brand, navigation and starts on Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text(AppStrings.homeWelcomeTitle), findsOneWidget);

    final NavigationBar nav = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(nav.selectedIndex, 0);

    for (final String label in <String>[
      AppStrings.navHome,
      AppStrings.navExplore,
      AppStrings.navSaved,
      AppStrings.navProfile,
    ]) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('Bottom navigation switches to the Saved tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(AppStrings.navSaved),
      ),
    );
    await tester.pumpAndSettle();

    final NavigationBar nav = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(nav.selectedIndex, 2);
    expect(find.text(AppStrings.savedPlaceholderTitle), findsOneWidget);
  });

  testWidgets('Home CTA switches to the Explore tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(AppStrings.homeExploreTooltip));
    await tester.pumpAndSettle();

    final NavigationBar nav = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(nav.selectedIndex, 1);
    expect(find.text(AppStrings.explorePlaceholderTitle), findsOneWidget);
  });

  testWidgets('System back from another tab returns to Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.profilePlaceholderTitle), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final NavigationBar nav = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(nav.selectedIndex, 0);
    expect(find.text(AppStrings.homeWelcomeTitle), findsOneWidget);
  });

  testWidgets('Home presents sample recipes and regional discovery', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homeWelcomeTitle), findsOneWidget);
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.text(AppStrings.homeFeaturedTitle), findsOneWidget);
    expect(find.text(AppStrings.homePopularCategoriesTitle), findsOneWidget);
    expect(find.text('Chettinad Pepper Chicken'), findsWidgets);

    final Finder homeScrollable = find.byWidgetPredicate(
      (Widget widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text(AppStrings.homePopularRecipesTitle),
      300,
      scrollable: homeScrollable,
    );
    expect(find.text(AppStrings.homePopularRecipesTitle), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Madurai Kari Dosa'),
      200,
      scrollable: homeScrollable,
    );
    expect(find.text('Madurai Kari Dosa'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(AppStrings.homeRegionalDiscoveryTitle),
      300,
      scrollable: homeScrollable,
    );
    expect(find.text(AppStrings.homeRegionalDiscoveryTitle), findsOneWidget);
    expect(find.text('Kongunadu'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text(AppStrings.homeRecentlyAddedTitle),
      300,
      scrollable: homeScrollable,
    );
    expect(find.text(AppStrings.homeRecentlyAddedTitle), findsOneWidget);
  });

  testWidgets('Home category chips filter recipe sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sweets'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Madurai Jigarthanda'),
      300,
      scrollable: find.byWidgetPredicate(
        (Widget widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text('Madurai Jigarthanda'), findsOneWidget);
    expect(find.text('Karaikudi Paal Paniyaram'), findsOneWidget);
    expect(find.text('Chettinad Pepper Chicken'), findsNothing);
  });

  testWidgets('Reusable components render their core content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                CoovikaSearchField(hintText: 'Search dishes'),
                CoovikaCategoryChip(label: 'Popular', selected: true),
                CoovikaSectionHeader(title: 'Recommended'),
                CoovikaRecipeCard(
                  title: 'Heritage bowl',
                  subtitle: 'A warm, comforting favourite',
                  price: '₹249',
                  rating: '4.8',
                ),
                CoovikaLoadingIndicator(message: 'Loading menu'),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Heritage bowl'), findsOneWidget);
    expect(find.text('Loading menu'), findsOneWidget);
    expect(find.byType(CoovikaImageContainer), findsOneWidget);
  });

  testWidgets('Buttons, loading state and category chips handle interaction', (
    WidgetTester tester,
  ) async {
    int buttonTaps = 0;
    bool? selectedCategory;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CoovikaButton(
                label: 'Place order',
                icon: Icons.shopping_bag_outlined,
                onPressed: () => buttonTaps++,
              ),
              const CoovikaButton(
                label: 'Saving order',
                onPressed: null,
                isLoading: true,
              ),
              CoovikaCategoryChip(
                label: 'Popular',
                selected: false,
                onSelected: (bool selected) => selectedCategory = selected,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Place order'));
    await tester.pump();
    expect(buttonTaps, 1);
    expect(find.text('Saving order'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Popular'));
    await tester.pump();
    expect(selectedCategory, isTrue);
  });

  testWidgets('Empty and error states expose their supplied actions', (
    WidgetTester tester,
  ) async {
    int actionTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoovikaEmptyState(
            icon: Icons.restaurant_menu,
            title: 'No dishes yet',
            message: 'Try another category.',
            actionLabel: 'Browse menu',
            onAction: () => actionTaps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Browse menu'));
    await tester.pump();
    expect(actionTaps, 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoovikaErrorState(
            message: 'Menu could not be loaded.',
            onRetry: () => actionTaps++,
          ),
        ),
      ),
    );

    expect(find.text(AppStrings.componentErrorTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.componentRetry));
    await tester.pump();
    expect(actionTaps, 2);
  });
}
