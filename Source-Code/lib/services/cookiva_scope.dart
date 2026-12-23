import 'package:material_ui/material_ui.dart';

import 'cookiva_state.dart';

/// Provides [CookivaState] to the widget tree and rebuilds dependents whenever
/// the state notifies. This is Flutter's built-in [InheritedNotifier] pattern.
class CookivaScope extends InheritedNotifier<CookivaState> {
  const CookivaScope({
    super.key,
    required CookivaState state,
    required super.child,
  }) : super(notifier: state);

  /// Returns the state and subscribes the calling widget to changes.
  static CookivaState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CookivaScope>();
    assert(scope != null, 'No CookivaScope found in the widget tree.');
    return scope!.notifier!;
  }

  /// Returns the state without subscribing (for event handlers).
  static CookivaState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<CookivaScope>();
    assert(scope != null, 'No CookivaScope found in the widget tree.');
    return scope!.notifier!;
  }
}
