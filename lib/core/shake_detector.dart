import 'dart:math' as math;

/// Counts distinct shakes and fires only after three of them in a short window.
///
/// Feed it raw accelerometer samples (gravity included). One hard jolt, such as
/// dropping the phone, is one shake and never triggers on its own.
class ShakeDetector {
  /// Force in g that counts as a shake. Lower is more sensitive.
  double thresholdG;
  final int needed;
  final Duration window, minGap, cooldown;
  final List<DateTime> _hits = [];
  DateTime? _lastFired;
  bool _above = false;

  ShakeDetector({
    this.thresholdG = 2.4,
    this.needed = 3,
    this.window = const Duration(milliseconds: 2000),
    this.minGap = const Duration(milliseconds: 220),
    this.cooldown = const Duration(seconds: 6),
  });

  int get progress => _hits.length;

  bool add(double x, double y, double z, DateTime now) {
    final g = math.sqrt(x * x + y * y + z * z) / 9.80665;
    if (g < thresholdG) {
      _above = false;
      return false;
    }
    // Stay armed until force drops again, so one long jolt counts once.
    if (_above) return false;
    _above = true;
    if (_lastFired != null && now.difference(_lastFired!) < cooldown) return false;
    if (_hits.isNotEmpty && now.difference(_hits.last) < minGap) return false;
    _hits
      ..removeWhere((t) => now.difference(t) > window)
      ..add(now);
    if (_hits.length < needed) return false;
    _hits.clear();
    _lastFired = now;
    return true;
  }
}
