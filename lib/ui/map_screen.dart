import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import 'theme.dart';

TileLayer osmTiles() => TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'bd.safeshake.safeshake');

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  LatLng? _pick;

  Color _c(ZoneLevel l) => l == ZoneLevel.danger ? C.red : C.amber;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    final p = a.position;
    final me = p == null ? null : LatLng(p.latitude, p.longitude);
    return Stack(children: [
      FlutterMap(
        mapController: _map,
        options: MapOptions(
            initialCenter: me ?? const LatLng(23.7806, 90.4074),
            initialZoom: me == null ? 11 : 15.5,
            onLongPress: (_, l) => _add(l)),
        children: [
          osmTiles(),
          CircleLayer(circles: [
            for (final z in a.zones)
              CircleMarker(
                  point: LatLng(z.lat, z.lon),
                  radius: z.radius,
                  useRadiusInMeter: true,
                  color: _c(z.level).withValues(alpha: .25),
                  borderColor: _c(z.level),
                  borderStrokeWidth: 2),
          ]),
          MarkerLayer(markers: [
            for (final z in a.zones)
              Marker(
                  point: LatLng(z.lat, z.lon),
                  width: 48,
                  height: 48,
                  child: IconButton(
                      tooltip: z.note,
                      onPressed: () => _show(z),
                      icon: Icon(Icons.warning_rounded, size: 32, color: z.level == ZoneLevel.danger ? C.red : const Color(0xFF9A6A00)))),
            if (_pick != null) Marker(point: _pick!, child: const Icon(Icons.place, color: C.ink, size: 34)),
            if (me != null)
              Marker(
                  point: me,
                  width: 26,
                  height: 26,
                  child: Container(
                      decoration: BoxDecoration(
                          color: C.skyDeep, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)))),
          ]),
          SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
        ],
      ),
      SafeArea(
          child: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Text(
                  a.zones.isEmpty
                      ? t('ঝুঁকিপূর্ণ জায়গায় আঙুল চেপে ধরে চিহ্ন দিন। সেখানে ঢুকলে অ্যাপ সতর্ক করবে।',
                          'Hold on a risky place to mark it. The app warns you when you enter.')
                      : t('${digits(a.zones.length)}টি এলাকা চিহ্নিত। নতুন যোগ করতে চেপে ধরুন।',
                          '${a.zones.length} zones marked. Hold the map to add one.'),
                  style: const TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w600)))),
      Positioned(
          right: 14,
          bottom: 34,
          child: FloatingActionButton(
              tooltip: t('আমার অবস্থান', 'My location'),
              backgroundColor: C.ink,
              foregroundColor: Colors.white,
              onPressed: () async {
                if (!a.locationOk) await a.refreshPermissions(ask: true);
                final q = await a.locate();
                if (!context.mounted) return;
                if (q == null) {
                  toast(context, t('লোকেশন পাওয়া যায়নি। ফোনের লোকেশন চালু আছে কি না দেখুন।', 'No location. Check that location is on.'));
                } else {
                  _map.move(LatLng(q.latitude, q.longitude), 16);
                }
              },
              child: const Icon(Icons.my_location))),
    ]);
  }

  void _show(DangerZone z) => showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(z.note.isEmpty ? t('চিহ্নিত এলাকা', 'Marked zone') : z.note, style: Theme.of(c).textTheme.titleLarge),
                Text(t('ব্যাসার্ধ ${digits(z.radius.round())} মিটার', '${z.radius.round()} m radius'), style: Theme.of(c).textTheme.bodyLarge),
                const SizedBox(height: 16),
                OutlinedButton(
                    onPressed: () {
                      context.read<AppState>().removeZone(z.id);
                      Navigator.pop(c);
                    },
                    child: Text(t('চিহ্ন মুছুন', 'Remove zone'))),
              ]))));

  Future<void> _add(LatLng at) async {
    setState(() => _pick = at);
    final note = TextEditingController();
    var level = ZoneLevel.danger;
    var radius = 200.0;
    final z = await showModalBottomSheet<DangerZone>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (c) => StatefulBuilder(
            builder: (c, set) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(t('এলাকাটি চিহ্নিত করুন', 'Mark this place'), style: Theme.of(c).textTheme.titleLarge),
                  const SizedBox(height: 14),
                  TextField(
                      controller: note,
                      decoration: InputDecoration(labelText: t('কেন ঝুঁকিপূর্ণ?', 'Why is it risky?'), hintText: t('যেমন: রাতে আলো থাকে না', 'Example: no street lights'))),
                  const SizedBox(height: 14),
                  SegmentedButton(
                      segments: [
                        ButtonSegment(value: ZoneLevel.caution, label: Text(t('সাবধান', 'Caution'))),
                        ButtonSegment(value: ZoneLevel.danger, label: Text(t('বিপজ্জনক', 'Danger'))),
                      ],
                      selected: {level},
                      onSelectionChanged: (s) => set(() => level = s.first)),
                  const SizedBox(height: 14),
                  Text(t('ব্যাসার্ধ: ${digits(radius.round())} মিটার', 'Radius: ${radius.round()} m'), style: Theme.of(c).textTheme.titleMedium),
                  Slider(value: radius, min: 50, max: 1000, divisions: 19, onChanged: (v) => set(() => radius = v)),
                  FilledButton(
                      onPressed: () => Navigator.pop(
                          c,
                          DangerZone(
                              id: '${DateTime.now().microsecondsSinceEpoch}',
                              note: note.text.trim(),
                              lat: at.latitude,
                              lon: at.longitude,
                              radius: radius,
                              level: level)),
                      child: Text(t('সেভ করুন', 'Save'))),
                ]))));
    if (!mounted) return;
    if (z != null) context.read<AppState>().addZone(z);
    setState(() => _pick = null);
  }
}
