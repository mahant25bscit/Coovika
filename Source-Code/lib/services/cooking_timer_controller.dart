import 'dart:async';

import 'package:flutter/foundation.dart';

/// Lifecycle states of an in-app cooking step timer.
enum CookingTimerStatus { idle, running, paused, finished }

/// Reliable in-app countdown timer for Guided Cooking Mode.
///
/// The timer runs while the app is open using a periodic [Timer] and shows an
/// in-app alert when it reaches zero. It deliberately does not request
/// notification permissions or depend on background execution.
class CookingTimerController extends ChangeNotifier {
  CookingTimerController({this.tickInterval = const Duration(seconds: 1)});

  final Duration tickInterval;

  Timer? _timer;
  Duration _total = Duration.zero;
  Duration _remaining = Duration.zero;
  CookingTimerStatus _status = CookingTimerStatus.idle;
  int _finishCount = 0;

  Duration get total => _total;
  Duration get remaining => _remaining;
  CookingTimerStatus get status => _status;
  bool get hasDuration => _total > Duration.zero;
  bool get isRunning => _status == CookingTimerStatus.running;
  bool get isPaused => _status == CookingTimerStatus.paused;
  bool get isFinished => _status == CookingTimerStatus.finished;

  /// Increments every time the countdown reaches zero. Screens can watch this
  /// to show a single alert per completion without re-alerting on rebuilds.
  int get finishCount => _finishCount;

  /// Fraction of time remaining (1.0 at start, 0.0 when finished).
  double get remainingFraction {
    if (_total <= Duration.zero) return 0;
    final fraction = _remaining.inMilliseconds / _total.inMilliseconds;
    return fraction.clamp(0.0, 1.0);
  }

  /// Sets a fresh countdown duration without starting it.
  void setDuration(Duration duration) {
    _cancelTimer();
    final safe = duration.isNegative ? Duration.zero : duration;
    final changed = safe != _total || _status != CookingTimerStatus.idle;
    _total = safe;
    _remaining = safe;
    _status = CookingTimerStatus.idle;
    if (changed) notifyListeners();
  }

  /// Starts (or restarts with [duration]) the countdown.
  void start([Duration? duration]) {
    if (duration != null) {
      _cancelTimer();
      final safe = duration.isNegative ? Duration.zero : duration;
      _total = safe;
      _remaining = safe;
      _status = CookingTimerStatus.idle;
    }
    if (_total <= Duration.zero) return;
    if (_status == CookingTimerStatus.running) return;
    if (_remaining <= Duration.zero) _remaining = _total;
    _status = CookingTimerStatus.running;
    _schedule();
    notifyListeners();
  }

  /// Pauses a running countdown, keeping the remaining time.
  void pause() {
    if (_status != CookingTimerStatus.running) return;
    _cancelTimer();
    _status = CookingTimerStatus.paused;
    notifyListeners();
  }

  /// Resumes a paused countdown.
  void resume() {
    if (_status != CookingTimerStatus.paused || _remaining <= Duration.zero) {
      return;
    }
    _status = CookingTimerStatus.running;
    _schedule();
    notifyListeners();
  }

  /// Returns to the full configured duration and stops the countdown.
  void reset() {
    _cancelTimer();
    final changed =
        _status != CookingTimerStatus.idle || _remaining != _total;
    _remaining = _total;
    _status = CookingTimerStatus.idle;
    if (changed) notifyListeners();
  }

  /// Clears the timer completely.
  void clear() {
    _cancelTimer();
    final changed =
        _total != Duration.zero || _status != CookingTimerStatus.idle;
    _total = Duration.zero;
    _remaining = Duration.zero;
    _status = CookingTimerStatus.idle;
    if (changed) notifyListeners();
  }

  void _schedule() {
    _cancelTimer();
    _timer = Timer.periodic(tickInterval, (_) => _onTick());
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _onTick() {
    if (_status != CookingTimerStatus.running) return;
    final next = _remaining - tickInterval;
    if (next <= Duration.zero) {
      _remaining = Duration.zero;
      _status = CookingTimerStatus.finished;
      _cancelTimer();
      _finishCount++;
      notifyListeners();
      return;
    }
    _remaining = next;
    notifyListeners();
  }

  /// Formats the remaining time as `mm:ss`, or `h:mm:ss` for hour-long timers.
  String get formattedRemaining => formatDuration(_remaining, showHours: _total >= const Duration(hours: 1));

  static String formatDuration(Duration duration, {bool showHours = false}) {
    final clamped = duration.isNegative ? Duration.zero : duration;
    final totalSeconds = clamped.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (showHours || hours > 0) {
      return '${hours.toString()}:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }
}
