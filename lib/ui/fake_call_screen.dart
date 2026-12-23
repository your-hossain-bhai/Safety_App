import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import 'theme.dart';

void showFakeCallSheet(BuildContext context) {
  final a = context.read<AppState>();
  final name = TextEditingController(text: a.contacts.isEmpty ? t('আম্মু', 'Mum') : a.contacts.first.name);
  final nav = Navigator.of(context);
  void start(int sec) {
    final who = name.text.trim();
    nav.pop();
    if (sec > 0) toast(context, t('${digits(sec)} সেকেন্ড পর কল আসবে। অ্যাপ খোলা রাখুন।', 'The call comes in $sec seconds. Keep the app open.'));
    Timer(Duration(seconds: sec), () => nav.push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => FakeCallScreen(name: who))));
  }

  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(t('নকল কল', 'Fake call'), style: Theme.of(c).textTheme.titleLarge),
            Text(t('অস্বস্তিকর জায়গা থেকে সরে আসার অজুহাত।', 'An excuse to walk away from an uncomfortable place.'), style: Theme.of(c).textTheme.bodyMedium),
            const SizedBox(height: 14),
            TextField(controller: name, decoration: InputDecoration(labelText: t('কে কল করছে?', 'Who is calling?'))),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => start(0), child: Text(t('এখনই', 'Now'))),
            const SizedBox(height: 10),
            Row(children: [
              for (final (s, l) in [(10, t('১০ সেকেন্ড', '10 sec')), (30, t('৩০ সেকেন্ড', '30 sec')), (120, t('২ মিনিট', '2 min'))]) ...[
                if (s != 10) const SizedBox(width: 8),
                Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(padding: EdgeInsets.zero), onPressed: () => start(s), child: Text(l))),
              ]
            ]),
          ])));
}

class FakeCallScreen extends StatefulWidget {
  final String name;
  const FakeCallScreen({super.key, required this.name});
  @override
  State<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends State<FakeCallScreen> {
  final _ring = AudioPlayer();
  Timer? _t;
  int? _sec;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await _ring.setReleaseMode(ReleaseMode.loop);
      await _ring.play(AssetSource('audio/ring.wav'));
    } catch (e) {
      debugPrint('ring: $e');
    }
  }

  void _answer() {
    _ring.stop();
    setState(() => _sec = 0);
    _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _sec = _sec! + 1));
  }

  @override
  void dispose() {
    _t?.cancel();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String two(int n) => n.toString().padLeft(2, '0');
    Widget btn(Color c, IconData i, String l, VoidCallback f) => Column(children: [
          IconButton.filled(
              tooltip: l,
              style: IconButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, fixedSize: const Size(76, 76)),
              onPressed: f,
              icon: Icon(i, size: 34)),
          const SizedBox(height: 8),
          Text(l, style: const TextStyle(color: Colors.white, fontSize: 16)),
        ]);
    return Scaffold(
      backgroundColor: const Color(0xFF16242D),
      body: SafeArea(
          child: Center(
              child: Column(children: [
        const SizedBox(height: 70),
        Text(widget.name, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w400)),
        const SizedBox(height: 8),
        Text(_sec == null ? t('মোবাইল থেকে কল আসছে', 'Incoming mobile call') : digits('${two(_sec! ~/ 60)}:${two(_sec! % 60)}'),
            style: const TextStyle(color: Color(0xFFB9CAD4), fontSize: 18)),
        const SizedBox(height: 50),
        CircleAvatar(
            radius: 66,
            backgroundColor: const Color(0xFF2E4350),
            child: Text(widget.name.isEmpty ? '?' : widget.name.characters.first, style: const TextStyle(color: Colors.white, fontSize: 54))),
        const Spacer(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          btn(C.red, Icons.call_end, _sec == null ? t('কাটুন', 'Decline') : t('শেষ', 'End'), () => Navigator.pop(context)),
          if (_sec == null) btn(C.green, Icons.call, t('ধরুন', 'Answer'), _answer),
        ]),
        const SizedBox(height: 56),
      ]))),
    );
  }
}
