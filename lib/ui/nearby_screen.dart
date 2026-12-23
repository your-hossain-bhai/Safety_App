import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/nearby.dart';
import '../core/sos_controller.dart';
import 'theme.dart';

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});
  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  late Future<List<Place>> _f = _load();
  PlaceKind? _only;

  Future<List<Place>> _load() async {
    final a = context.read<AppState>();
    if (!a.locationOk) await a.refreshPermissions(ask: true);
    final p = await a.locate();
    if (p == null) throw 'location';
    return NearbyService.find(p.latitude, p.longitude);
  }

  String _dist(double m) => m < 1000
      ? t('${digits((m / 10).round() * 10)} মিটার', '${(m / 10).round() * 10} m')
      : t('${digits((m / 1000).toStringAsFixed(1))} কিমি', '${(m / 1000).toStringAsFixed(1)} km');

  @override
  Widget build(BuildContext context) {
    final kinds = {
      PlaceKind.police: (Icons.local_police, t('থানা', 'Police')),
      PlaceKind.hospital: (Icons.local_hospital, t('হাসপাতাল', 'Hospital')),
      PlaceKind.fire: (Icons.local_fire_department, t('ফায়ার সার্ভিস', 'Fire station')),
    };
    return Scaffold(
      appBar: AppBar(title: Text(t('কাছের সাহায্য', 'Help nearby'))),
      body: FutureBuilder(
          future: _f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) {
              return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(t('৬ কিমির মধ্যে খোঁজা হচ্ছে', 'Searching within 6 km')),
              ]));
            }
            if (s.hasError) {
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                            s.error == 'location'
                                ? t('লোকেশন পাওয়া যায়নি। ফোনের লোকেশন চালু করে আবার চেষ্টা করুন।', 'No location. Turn it on and try again.')
                                : t('তালিকা আনা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', 'Could not load the list. Check your internet and try again.'),
                            textAlign: TextAlign.center,
                            style: Theme.of(c).textTheme.bodyLarge),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: () => setState(() => _f = _load()), child: Text(t('আবার চেষ্টা', 'Try again'))),
                        const SizedBox(height: 8),
                        OutlinedButton(onPressed: () => SosController.dial('999'), child: Text(t('৯৯৯-এ কল', 'Call 999'))),
                      ])));
            }
            final list = s.data!.where((p) => _only == null || p.kind == _only).toList();
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
              Wrap(spacing: 8, children: [
                for (final k in kinds.entries)
                  FilterChip(label: Text(k.value.$2), selected: _only == k.key, onSelected: (v) => setState(() => _only = v ? k.key : null)),
              ]),
              const SizedBox(height: 12),
              if (list.isEmpty) Text(t('ম্যাপে এই এলাকায় কিছু পাওয়া যায়নি। ৯৯৯-এ কল করুন।', 'Nothing on the map here. Call 999.'), style: Theme.of(c).textTheme.bodyLarge),
              if (list.isNotEmpty)
                Group(children: [
                  for (final p in list.take(40))
                    Line(
                        icon: kinds[p.kind]!.$1,
                        color: p.kind == PlaceKind.hospital ? C.green : p.kind == PlaceKind.fire ? C.red : C.skyDeep,
                        title: p.name.isEmpty ? kinds[p.kind]!.$2 : p.name,
                        sub: _dist(p.metres),
                        onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lon}'),
                            mode: LaunchMode.externalApplication),
                        trailing: p.phone == null
                            ? const Icon(Icons.directions, color: C.soft)
                            : IconButton(
                                tooltip: t('কল', 'Call'),
                                onPressed: () => SosController.dial(p.phone!),
                                icon: const Icon(Icons.call, color: C.skyDeep))),
                ]),
              const SizedBox(height: 12),
              Text(t('তথ্য: OpenStreetMap। সব জায়গা এতে নাও থাকতে পারে।', 'Data: OpenStreetMap. It may not list every place.'), style: Theme.of(c).textTheme.bodyMedium),
            ]);
          }),
    );
  }
}
