import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'native.dart';

String _lang = 'bn';

/// Picks the text for the current language.
String t(String bn, String en) => _lang == 'bn' ? bn : en;

String digits(Object v) {
  final s = '$v';
  if (_lang != 'bn') return s;
  const d = '০১২৩৪৫৬৭৮৯';
  return s.replaceAllMapped(RegExp('[0-9]'), (m) => d[int.parse(m[0]!)]);
}

class AppState extends ChangeNotifier {
  AppState(this._p) {
    _lang = _p.getString('lang') ?? 'bn';
    contacts = decodeList(_p.getString('contacts'), Contact.fromJson);
    zones = decodeList(_p.getString('zones'), DangerZone.fromJson);
    history = decodeList(_p.getString('history'), SosEvent.fromJson);
    final m = _p.getString('medical');
    if (m != null) medical = MedicalCard.fromJson(jsonDecode(m));
    final j = _p.getInt('journeyEnd');
    if (j != null) journeyEnd = DateTime.fromMillisecondsSinceEpoch(j);
    journeyNote = _p.getString('journeyNote') ?? '';
    if (guardOn) Native.startGuard();
  }

  final SharedPreferences _p;
  late List<Contact> contacts;
  late List<DangerZone> zones;
  late List<SosEvent> history;
  MedicalCard medical = const MedicalCard();
  DateTime? journeyEnd;
  String journeyNote = '';

  Position? position;
  bool locationOk = false;
  bool smsOk = false;
  StreamSubscription<Position>? _posSub;

  String get lang => _lang;
  bool get onboarded => _p.getBool('onboarded') ?? false;
  bool get shakeOn => _p.getBool('shakeOn') ?? true;
  bool get guardOn => _p.getBool('guardOn') ?? false;
  bool get sirenOnSos => _p.getBool('siren') ?? false;
  int get countdown => _p.getInt('countdown') ?? 5;

  /// 0 low, 1 normal, 2 high.
  int get sensitivity => _p.getInt('sensitivity') ?? 1;
  double get thresholdG => const [3.0, 2.4, 1.9][sensitivity];
  String get customMessage => _p.getString('message') ?? '';

  Future<void> set(String key, Object value) async {
    switch (value) {
      case bool v:
        await _p.setBool(key, v);
      case int v:
        await _p.setInt(key, v);
      case String v:
        await _p.setString(key, v);
    }
    if (key == 'lang') _lang = value as String;
    _syncGuard();
    notifyListeners();
  }

  void _saveList(String key, List<dynamic> l) => _p.setString(key, jsonEncode([for (final e in l) e.toJson()]));

  void upsertContact(Contact c) {
    final i = contacts.indexWhere((e) => e.id == c.id);
    i < 0 ? contacts.add(c) : contacts[i] = c;
    _saveList('contacts', contacts);
    _syncGuard();
    notifyListeners();
  }

  void removeContact(String id) {
    contacts.removeWhere((e) => e.id == id);
    _saveList('contacts', contacts);
    _syncGuard();
    notifyListeners();
  }

  void addZone(DangerZone z) {
    zones.add(z);
    _saveList('zones', zones);
    notifyListeners();
  }

  void removeZone(String id) {
    zones.removeWhere((e) => e.id == id);
    _saveList('zones', zones);
    notifyListeners();
  }

  void log(SosEvent e) {
    history.insert(0, e);
    if (history.length > 50) history.removeLast();
    _saveList('history', history);
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    _saveList('history', history);
    notifyListeners();
  }

  void saveMedical(MedicalCard m) {
    medical = m;
    _p.setString('medical', jsonEncode(m.toJson()));
    notifyListeners();
  }

  void startJourney(Duration d, String note) {
    journeyEnd = DateTime.now().add(d);
    journeyNote = note;
    _p.setInt('journeyEnd', journeyEnd!.millisecondsSinceEpoch);
    _p.setString('journeyNote', note);
    Native.setDeadline(journeyEnd);
    notifyListeners();
  }

  void extendJourney(Duration d) => startJourney(journeyEnd!.difference(DateTime.now()) + d, journeyNote);

  void endJourney() {
    journeyEnd = null;
    _p.remove('journeyEnd');
    Native.setDeadline(null);
    notifyListeners();
  }

  /// Danger zones the person is inside right now, nearest centre first.
  List<DangerZone> get activeZones {
    final p = position;
    if (p == null) return [];
    double d(DangerZone z) => Geolocator.distanceBetween(p.latitude, p.longitude, z.lat, z.lon);
    return zones.where((z) => d(z) <= z.radius).toList()..sort((a, b) => d(a).compareTo(d(b)));
  }

  Future<void> refreshPermissions({bool ask = false}) async {
    smsOk = await Native.hasSms();
    try {
      var p = await Geolocator.checkPermission();
      if (ask && p == LocationPermission.denied) p = await Geolocator.requestPermission();
      final granted = p == LocationPermission.always || p == LocationPermission.whileInUse;
      locationOk = granted && await Geolocator.isLocationServiceEnabled();
      if (locationOk) _watch();
    } catch (e) {
      debugPrint('location: $e');
      locationOk = false;
    }
    _syncGuard();
    notifyListeners();
  }

  void _watch() {
    _posSub ??= Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 15),
    ).listen((p) {
      position = p;
      notifyListeners();
    }, onError: (Object e) {
      _posSub?.cancel();
      _posSub = null;
      locationOk = false;
      notifyListeners();
    });
  }

  /// Best position we can get inside [limit]; falls back to the last known one.
  Future<Position?> locate({Duration limit = const Duration(seconds: 8)}) async {
    try {
      return position = await Geolocator.getCurrentPosition(
              locationSettings: LocationSettings(accuracy: LocationAccuracy.best, timeLimit: limit))
          // Some platforms ignore timeLimit, and an SOS must never wait forever.
          .timeout(limit + const Duration(seconds: 1));
    } catch (_) {
      if (position != null || kIsWeb) return position;
      try {
        return position = await Geolocator.getLastKnownPosition().timeout(const Duration(seconds: 2));
      } catch (_) {
        return null;
      }
    }
  }

  void _syncGuard() => Native.syncGuard({
        'numbers': [for (final c in contacts) c.phone],
        'message': messageBody(),
        'threshold': thresholdG,
        'countdown': countdown,
        'shake': shakeOn,
        'bangla': _lang == 'bn',
      });

  String messageBody() {
    final who = medical.name.trim();
    if (customMessage.trim().isNotEmpty) return customMessage.trim();
    return who.isEmpty
        ? t('জরুরি! আমি বিপদে আছি, সাহায্য দরকার।', 'EMERGENCY! I am in danger and need help.')
        : t('জরুরি! আমি $who, বিপদে আছি। সাহায্য দরকার।', 'EMERGENCY! This is $who. I am in danger and need help.');
  }

  @override
  void dispose() {
    _posSub?.cancel();
    super.dispose();
  }
}

/// Full SMS text: body, map link when we have one, then blood group.
String composeSos(String body, {double? lat, double? lon, String blood = ''}) => [
      body,
      if (lat != null && lon != null)
        'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}',
      if (lat == null) t('(লোকেশন পাওয়া যায়নি)', '(Location unavailable)'),
      if (blood.isNotEmpty) t('রক্তের গ্রুপ: $blood', 'Blood group: $blood'),
    ].join('\n');
