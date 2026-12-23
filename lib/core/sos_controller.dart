import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_state.dart';
import 'models.dart';
import 'native.dart';
import 'shake_detector.dart';

enum SosPhase { idle, countdown, sending, active }

enum Delivery { waiting, sent, failed }

class SosController extends ChangeNotifier {
  SosController(this.app) {
    app.addListener(_onApp);
    _onApp();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _checkJourney());
    Native.onPending(trigger);
    Native.takePending().then((s) => s == null ? null : trigger(s));
  }

  final AppState app;
  final _detector = ShakeDetector();
  StreamSubscription<AccelerometerEvent>? _acc;
  late final Timer _tick;
  Timer? _count, _strobe;
  final _siren = AudioPlayer();

  SosPhase phase = SosPhase.idle;
  String source = '';
  int left = 0;
  Position? where;
  Map<String, Delivery> delivery = {};
  bool sirenOn = false, torchOn = false;
  bool inForeground = true;

  void _onApp() {
    _detector.thresholdG = app.thresholdG;
    final want = app.shakeOn && inForeground;
    if (want && _acc == null) {
      _acc = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
        if (_detector.add(e.x, e.y, e.z, DateTime.now())) trigger('shake');
      }, onError: (Object _) {}, cancelOnError: true);
    } else if (!want) {
      _acc?.cancel();
      _acc = null;
    }
  }

  void setForeground(bool on) {
    inForeground = on;
    Native.setForeground(on);
    _onApp();
    if (on) _checkJourney();
  }

  void _checkJourney() {
    final end = app.journeyEnd;
    if (end == null || phase != SosPhase.idle || !inForeground) return;
    if (DateTime.now().isAfter(end)) {
      app.endJourney();
      trigger('journey');
    }
  }

  void trigger(String from) {
    if (phase != SosPhase.idle) return;
    source = from;
    phase = SosPhase.countdown;
    left = app.countdown;
    HapticFeedback.heavyImpact();
    _count = Timer.periodic(const Duration(seconds: 1), (_) {
      left--;
      HapticFeedback.heavyImpact();
      if (left <= 0) {
        fire();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void cancel() {
    _count?.cancel();
    app.log(SosEvent(at: DateTime.now(), source: source, cancelled: true));
    phase = SosPhase.idle;
    notifyListeners();
  }

  Future<void> fire() async {
    _count?.cancel();
    if (phase == SosPhase.sending || phase == SosPhase.active) return;
    phase = SosPhase.sending;
    if (app.sirenOnSos) toggleSiren(true);
    notifyListeners();
    await sendAlert();
    if (phase != SosPhase.sending) return; // Marked safe while we were sending.
    phase = SosPhase.active;
    app.log(SosEvent(
        at: DateTime.now(),
        source: source,
        lat: where?.latitude,
        lon: where?.longitude,
        reached: delivery.values.where((d) => d == Delivery.sent).length));
    notifyListeners();
  }

  /// Sends by SMS in the background when allowed; otherwise opens the SMS app
  /// with everything filled in, and leaves the status as "waiting".
  Future<void> sendAlert() async {
    delivery = {for (final c in app.contacts) c.phone: Delivery.waiting};
    where = await app.locate();
    notifyListeners();
    if (app.contacts.isEmpty) return;
    final text = composeSos(app.messageBody(),
        lat: where?.latitude, lon: where?.longitude, blood: app.medical.blood);
    if (await Native.hasSms()) {
      final r = await Native.sendSms(delivery.keys.toList(), text);
      delivery = {for (final n in delivery.keys) n: r[n] == true ? Delivery.sent : Delivery.failed};
      notifyListeners();
      if (!delivery.values.contains(Delivery.failed)) return;
    }
    final rest = [
      for (final e in delivery.entries)
        if (e.value != Delivery.sent) e.key
    ];
    await openSms(rest, text);
  }

  Future<void> sendSafe() async {
    final text = t('আমি এখন নিরাপদে আছি। চিন্তার কিছু নেই।', 'I am safe now. No need to worry.');
    final all = [for (final c in app.contacts) c.phone];
    if (all.isEmpty) return;
    if (await Native.hasSms()) {
      await Native.sendSms(all, text);
    } else {
      await openSms(all, text);
    }
  }

  static Future<void> openSms(List<String> to, String text) async {
    final sep = defaultTargetPlatform == TargetPlatform.iOS ? '&' : '?';
    try {
      await launchUrl(Uri.parse('sms:${to.join(',')}${sep}body=${Uri.encodeComponent(text)}')).timeout(const Duration(seconds: 4));
    } catch (e) {
      debugPrint('sms: $e');
    }
  }

  static Future<void> dial(String number) async {
    try {
      await launchUrl(Uri(scheme: 'tel', path: number));
    } catch (e) {
      debugPrint('dial: $e');
    }
  }

  Future<void> toggleSiren([bool? on]) async {
    sirenOn = on ?? !sirenOn;
    notifyListeners();
    try {
      if (sirenOn) {
        await _siren.setReleaseMode(ReleaseMode.loop);
        await _siren.setAudioContext(AudioContext(
            android: const AudioContextAndroid(usageType: AndroidUsageType.alarm, contentType: AndroidContentType.sonification)));
        await _siren.play(AssetSource('audio/siren.wav'), volume: 1);
      } else {
        await _siren.stop();
      }
    } catch (e) {
      debugPrint('siren: $e');
    }
  }

  void toggleTorch([bool? on]) {
    torchOn = on ?? !torchOn;
    _strobe?.cancel();
    var lit = false;
    if (torchOn) {
      _strobe = Timer.periodic(const Duration(milliseconds: 180), (_) => Native.torch(lit = !lit));
    } else {
      Native.torch(false);
    }
    notifyListeners();
  }

  void markSafe() {
    toggleSiren(false);
    toggleTorch(false);
    phase = SosPhase.idle;
    delivery = {};
    notifyListeners();
  }

  @override
  void dispose() {
    app.removeListener(_onApp);
    _tick.cancel();
    _count?.cancel();
    _strobe?.cancel();
    _acc?.cancel();
    _siren.dispose();
    super.dispose();
  }
}
