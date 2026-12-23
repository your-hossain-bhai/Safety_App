import 'dart:convert';

class Contact {
  final String id, name, phone, relation;
  const Contact({required this.id, required this.name, required this.phone, this.relation = ''});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone, 'relation': relation};
  factory Contact.fromJson(Map<String, dynamic> j) =>
      Contact(id: j['id'], name: j['name'], phone: j['phone'], relation: j['relation'] ?? '');

  /// Digits only, keeping a leading +. Returns null when it cannot be a phone number.
  static String? cleanPhone(String raw) {
    const bn = '০১২৩৪৫৬৭৮৯';
    final s = raw.trim().split('').map((c) => bn.contains(c) ? '${bn.indexOf(c)}' : c).join();
    final p = (s.startsWith('+') ? '+' : '') + s.replaceAll(RegExp(r'[^0-9]'), '');
    final digits = p.replaceAll('+', '');
    return digits.length >= 6 && digits.length <= 15 ? p : null;
  }
}

enum ZoneLevel { caution, danger }

class DangerZone {
  final String id, note;
  final double lat, lon, radius;
  final ZoneLevel level;
  const DangerZone(
      {required this.id, required this.note, required this.lat, required this.lon, required this.radius, required this.level});
  Map<String, dynamic> toJson() =>
      {'id': id, 'note': note, 'lat': lat, 'lon': lon, 'radius': radius, 'level': level.name};
  factory DangerZone.fromJson(Map<String, dynamic> j) => DangerZone(
      id: j['id'],
      note: j['note'],
      lat: (j['lat'] as num).toDouble(),
      lon: (j['lon'] as num).toDouble(),
      radius: (j['radius'] as num).toDouble(),
      level: ZoneLevel.values.byName(j['level']));
}

class SosEvent {
  final DateTime at;
  final String source;
  final double? lat, lon;
  final int reached;
  final bool cancelled;
  const SosEvent({required this.at, required this.source, this.lat, this.lon, this.reached = 0, this.cancelled = false});
  Map<String, dynamic> toJson() =>
      {'at': at.toIso8601String(), 'source': source, 'lat': lat, 'lon': lon, 'reached': reached, 'cancelled': cancelled};
  factory SosEvent.fromJson(Map<String, dynamic> j) => SosEvent(
      at: DateTime.parse(j['at']),
      source: j['source'],
      lat: (j['lat'] as num?)?.toDouble(),
      lon: (j['lon'] as num?)?.toDouble(),
      reached: j['reached'] ?? 0,
      cancelled: j['cancelled'] ?? false);
}

class MedicalCard {
  final String name, blood, allergies, conditions, medicines;
  const MedicalCard({this.name = '', this.blood = '', this.allergies = '', this.conditions = '', this.medicines = ''});
  bool get isEmpty => '$name$blood$allergies$conditions$medicines'.trim().isEmpty;
  Map<String, dynamic> toJson() =>
      {'name': name, 'blood': blood, 'allergies': allergies, 'conditions': conditions, 'medicines': medicines};
  factory MedicalCard.fromJson(Map<String, dynamic> j) => MedicalCard(
      name: j['name'] ?? '',
      blood: j['blood'] ?? '',
      allergies: j['allergies'] ?? '',
      conditions: j['conditions'] ?? '',
      medicines: j['medicines'] ?? '');
}

List<T> decodeList<T>(String? raw, T Function(Map<String, dynamic>) f) {
  if (raw == null) return [];
  try {
    return [for (final e in jsonDecode(raw) as List) f(Map<String, dynamic>.from(e))];
  } catch (_) {
    return [];
  }
}
