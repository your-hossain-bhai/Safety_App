import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

enum PlaceKind { police, hospital, fire }

class Place {
  final PlaceKind kind;
  final String name;
  final String? phone;
  final double lat, lon, metres;
  const Place(this.kind, this.name, this.phone, this.lat, this.lon, this.metres);
}

/// Police, hospitals and fire stations from OpenStreetMap. No API key needed.
class NearbyService {
  static const _hosts = ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter'];

  static Future<List<Place>> find(double lat, double lon, {int radius = 6000}) async {
    final q = '[out:json][timeout:20];nwr(around:$radius,$lat,$lon)[amenity~"^(police|hospital|fire_station)\$"];out center tags 120;';
    Object? last;
    for (final h in _hosts) {
      try {
        final r = await http.post(Uri.parse(h), body: {'data': q}).timeout(const Duration(seconds: 22));
        if (r.statusCode == 200) return parse(utf8.decode(r.bodyBytes), lat, lon);
        last = 'HTTP ${r.statusCode}';
      } catch (e) {
        last = e;
      }
    }
    throw Exception(last);
  }

  static List<Place> parse(String body, double lat, double lon) {
    final out = <Place>[];
    for (final e in (jsonDecode(body)['elements'] as List)) {
      final tags = Map<String, dynamic>.from(e['tags'] ?? {});
      final la = (e['lat'] ?? e['center']?['lat']) as num?, lo = (e['lon'] ?? e['center']?['lon']) as num?;
      final kind = {
        'police': PlaceKind.police,
        'hospital': PlaceKind.hospital,
        'fire_station': PlaceKind.fire
      }[tags['amenity']];
      if (la == null || lo == null || kind == null) continue;
      out.add(Place(kind, tags['name:bn'] ?? tags['name'] ?? tags['name:en'] ?? '', tags['phone'] ?? tags['contact:phone'],
          la.toDouble(), lo.toDouble(), Geolocator.distanceBetween(lat, lon, la.toDouble(), lo.toDouble())));
    }
    return out..sort((a, b) => a.metres.compareTo(b.metres));
  }
}
