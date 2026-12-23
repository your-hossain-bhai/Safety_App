import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android-only abilities: silent SMS, torch, and the always-on shake guard.
class Native {
  static const _ch = MethodChannel('safeshake/native');
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<T?> _call<T>(String m, [Object? args]) async {
    if (!supported) return null;
    try {
      return await _ch.invokeMethod<T>(m, args);
    } catch (e) {
      debugPrint('native $m failed: $e');
      return null;
    }
  }

  static Future<bool> hasSms() async => await _call<bool>('hasSms') ?? false;
  static Future<bool> askSms() async => await _call<bool>('askSms') ?? false;
  static Future<bool> askNotifications() async => await _call<bool>('askNotifications') ?? false;
  static Future<bool> batteryUnrestricted() async => await _call<bool>('batteryUnrestricted') ?? true;
  static Future<void> askBattery() => _call('askBattery');

  /// Number -> true when the network accepted every part of the message.
  static Future<Map<String, bool>> sendSms(List<String> numbers, String text) async {
    if (!supported) return {};
    try {
      return await _ch.invokeMapMethod<String, bool>('sendSms', {'numbers': numbers, 'text': text}) ?? {};
    } catch (e) {
      debugPrint('sendSms failed: $e');
      return {};
    }
  }

  static Future<void> torch(bool on) => _call('torch', on);
  static Future<bool> startGuard() async => await _call<bool>('startGuard') ?? false;
  static Future<void> stopGuard() => _call('stopGuard');
  static Future<void> syncGuard(Map<String, dynamic> cfg) => _call('syncGuard', cfg);
  static Future<void> setForeground(bool on) => _call('setForeground', on);
  static Future<void> setDeadline(DateTime? at) => _call('setDeadline', at?.millisecondsSinceEpoch);

  /// Source of an alarm the guard raised while the app was closed, once.
  static Future<String?> takePending() => _call<String>('takePending');
  static void onPending(void Function(String source) f) {
    if (!supported) return;
    _ch.setMethodCallHandler((c) async {
      if (c.method == 'pending') f(c.arguments as String);
    });
  }
}
