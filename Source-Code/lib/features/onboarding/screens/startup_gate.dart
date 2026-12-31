import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/coovika_components.dart';
import '../../../services/onboarding_preferences.dart';
import '../../shell/app_shell.dart';
import 'onboarding_screen.dart';
import 'splash_screen.dart';

/// Chooses onboarding or the app shell after loading local completion state.
class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  late Future<bool> _onboardingStatus;
  bool _completedDuringSession = false;

  @override
  void initState() {
    super.initState();
    _onboardingStatus = _loadOnboardingStatus();
  }

  Future<bool> _loadOnboardingStatus() async {
    final bool completed = await OnboardingPreferences.hasCompleted();
    await Future<void>.delayed(AppConstants.splashDuration);
    return completed;
  }

  void _retry() {
    setState(() {
      _onboardingStatus = _loadOnboardingStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_completedDuringSession) return const AppShell();

    return FutureBuilder<bool>(
      future: _onboardingStatus,
      builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: CoovikaErrorState(
              message:
                  'Unable to load your saved preferences: ${snapshot.error}',
              onRetry: _retry,
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const SplashScreen();
        }
        if (snapshot.data == true) return const AppShell();

        return OnboardingScreen(
          onCompleted: () {
            setState(() => _completedDuringSession = true);
          },
        );
      },
    );
  }
}
