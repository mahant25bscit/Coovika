import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../services/onboarding_preferences.dart';
import '../../../shared/widgets/coovika_components.dart';

/// First-launch introduction to Coovika's recipes and food heritage.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;
  int _currentPage = 0;
  bool _isSaving = false;
  String? _saveError;

  static const List<_OnboardingPageData> _pages = <_OnboardingPageData>[
    _OnboardingPageData(
      icon: Icons.soup_kitchen_outlined,
      accentIcon: Icons.spa_outlined,
      title: AppStrings.onboardingPageOneTitle,
      description: AppStrings.onboardingPageOneBody,
      note: 'Tradition, served warm',
    ),
    _OnboardingPageData(
      icon: Icons.ramen_dining,
      accentIcon: Icons.auto_stories_outlined,
      title: AppStrings.onboardingPageTwoTitle,
      description: AppStrings.onboardingPageTwoBody,
      note: 'A story in every spice',
    ),
    _OnboardingPageData(
      icon: Icons.dining_outlined,
      accentIcon: Icons.favorite_outline,
      title: AppStrings.onboardingPageThreeTitle,
      description: AppStrings.onboardingPageThreeBody,
      note: 'Made to be shared',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      await OnboardingPreferences.markCompleted();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = '$error';
      });
      return;
    }

    if (!mounted) return;
    widget.onCompleted();
  }

  void _advance() {
    if (_currentPage == _pages.length - 1) {
      _finishOnboarding();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingMd,
                AppConstants.spacingSm,
                AppConstants.spacingMd,
                AppConstants.spacingXs,
              ),
              child: Row(
                children: <Widget>[
                  Text(
                    AppStrings.appName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _isSaving ? null : _finishOnboarding,
                    child: const Text(AppStrings.onboardingSkip),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (int index) {
                  setState(() {
                    _currentPage = index;
                    _saveError = null;
                  });
                },
                itemBuilder: (BuildContext context, int index) {
                  return _OnboardingPage(data: _pages[index]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingLg,
                AppConstants.spacingSm,
                AppConstants.spacingLg,
                AppConstants.spacingMd,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(
                      _pages.length,
                      (int index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingXs,
                        ),
                        width: index == _currentPage ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: index == _currentPage
                              ? colors.primary
                              : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusPill,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_saveError != null) ...<Widget>[
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      '${AppStrings.onboardingSaveError} $_saveError',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.error),
                    ),
                  ],
                  const SizedBox(height: AppConstants.spacingMd),
                  CoovikaButton(
                    label: _currentPage == _pages.length - 1
                        ? AppStrings.onboardingFinish
                        : AppStrings.onboardingNext,
                    onPressed: _isSaving ? null : _advance,
                    isLoading: _isSaving,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.accentIcon,
    required this.title,
    required this.description,
    required this.note,
  });

  final IconData icon;
  final IconData accentIcon;
  final String title;
  final String description;
  final String note;
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingLg),
      child: Column(
        children: <Widget>[
          const SizedBox(height: AppConstants.spacingSm),
          _HeritageIllustration(data: data),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeritageIllustration extends StatelessWidget {
  const _HeritageIllustration({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      height: 270,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[colors.primary, colors.tertiary],
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusXLarge),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned(
            top: 18,
            right: 20,
            child: Icon(
              Icons.auto_awesome,
              color: Colors.white.withValues(alpha: 0.65),
              size: 26,
            ),
          ),
          Container(
            width: 164,
            height: 164,
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.96),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.7),
                width: 7,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  data.icon,
                  size: 64,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
          Positioned(
            top: 48,
            left: 32,
            child: _FloatingFoodBadge(icon: data.accentIcon),
          ),
          Positioned(
            bottom: 24,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
                vertical: AppConstants.spacingSm,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(AppConstants.radiusPill),
              ),
              child: Text(
                data.note,
                style: text.labelLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingFoodBadge extends StatelessWidget {
  const _FloatingFoodBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(icon, color: colors.primary),
    );
  }
}
