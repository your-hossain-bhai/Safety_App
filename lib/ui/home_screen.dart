import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/native.dart';
import '../core/sos_controller.dart';
import 'fake_call_screen.dart';
import 'journey_sheet.dart';
import 'medical_screen.dart';
import 'nearby_screen.dart';
import 'numbers_screen.dart';
import 'theme.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int) onTab;
  const HomeScreen({super.key, required this.onTab});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    final sos = context.watch<SosController>();
    final ready = a.contacts.isNotEmpty && a.locationOk && a.shakeOn;
    final zones = a.activeZones;
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: ListView(padding: EdgeInsets.zero, children: [
        Container(
          decoration: const BoxDecoration(color: C.sky, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
          padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 14, 20, 26),
          child: Column(children: [
            Row(children: [
              Image.asset('assets/images/mark_white.png', height: 38, semanticLabel: 'SafeShake'),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(ready ? t('আপনি প্রস্তুত', 'You are covered') : t('সেটআপ বাকি আছে', 'Setup is not finished'),
                      style: const TextStyle(fontFamily: display, fontSize: 27, height: 1.1, fontWeight: FontWeight.w800, color: C.ink))),
              IconButton(
                  tooltip: t('মেডিকেল কার্ড', 'Medical card'),
                  onPressed: () => push(const MedicalScreen()),
                  icon: const Icon(Icons.medical_information_outlined, color: C.ink, size: 28)),
            ]),
            const SizedBox(height: 18),
            SosButton(onFire: () => sos.trigger('button')),
            const SizedBox(height: 16),
            Text(
                a.shakeOn
                    ? t('চাপুন, অথবা ফোন ৩ বার ঝাঁকান', 'Press, or shake the phone 3 times')
                    : t('চাপুন। ঝাঁকিয়ে SOS এখন বন্ধ আছে।', 'Press. Shake to SOS is turned off.'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: C.ink)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (zones.isNotEmpty)
              _Banner(
                  color: C.amber,
                  fg: C.ink,
                  icon: Icons.warning_rounded,
                  title: t('আপনি চিহ্নিত ঝুঁকিপূর্ণ এলাকায় আছেন', 'You are inside a zone you marked'),
                  sub: zones.first.note,
                  onTap: () => onTab(1)),
            if (a.journeyEnd != null) const JourneyBanner(),
            if (!ready) ...[
              Heading(t('আগে এগুলো ঠিক করুন', 'Finish these first')),
              Group(children: [
                if (a.contacts.isEmpty)
                  Line(
                      icon: Icons.person_add_alt_1,
                      color: C.red,
                      title: t('আপনজন যোগ করুন', 'Add a contact'),
                      sub: t('SOS দিলে এদের কাছে লোকেশন যাবে', 'They get your location when you call SOS'),
                      onTap: () => onTab(2)),
                if (!a.locationOk)
                  Line(
                      icon: Icons.location_off,
                      color: C.red,
                      title: t('লোকেশন চালু করুন', 'Turn on location'),
                      sub: t('ছাড়া মেসেজে ম্যাপ লিংক থাকবে না', 'Without it the message has no map link'),
                      onTap: () => a.refreshPermissions(ask: true)),
                if (!a.shakeOn)
                  Line(
                      icon: Icons.vibration,
                      color: C.red,
                      title: t('ঝাঁকিয়ে SOS চালু করুন', 'Turn on shake to SOS'),
                      onTap: () => a.set('shakeOn', true)),
              ]),
            ],
            if (ready && Native.supported && !a.guardOn)
              _Banner(
                  color: Colors.white,
                  fg: C.ink,
                  icon: Icons.lock_clock,
                  title: t('স্ক্রিন বন্ধ থাকলেও সুরক্ষা চান?', 'Stay protected with the screen off?'),
                  sub: t('সেটিংস থেকে সার্বক্ষণিক পাহারা চালু করুন', 'Turn on the always-on guard in Settings'),
                  onTap: () => onTab(3)),
            Heading(t('এখনই কাজে লাগবে', 'Right now')),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Tool(Icons.ring_volume, t('নকল কল', 'Fake call'), () => showFakeCallSheet(context)),
              _Tool(Icons.directions_walk, t('নিরাপদ যাত্রা', 'Journey timer'), () => showJourneySheet(context)),
              _Tool(sos.sirenOn ? Icons.volume_off : Icons.campaign, sos.sirenOn ? t('সাইরেন থামান', 'Stop siren') : t('সাইরেন', 'Siren'),
                  () => sos.toggleSiren(),
                  on: sos.sirenOn),
              if (Native.supported)
                _Tool(Icons.flashlight_on, sos.torchOn ? t('আলো থামান', 'Stop strobe') : t('ঝলক আলো', 'Strobe'),
                    () => sos.toggleTorch(),
                    on: sos.torchOn),
            ]),
            Heading(t('কাছের সাহায্য', 'Help nearby')),
            Group(children: [
              Line(
                  icon: Icons.local_police,
                  title: t('থানা, হাসপাতাল, ফায়ার সার্ভিস', 'Police, hospitals, fire stations'),
                  sub: t('দূরত্বসহ, পথনির্দেশ ও কল', 'With distance, directions and call'),
                  onTap: () => push(const NearbyScreen())),
              Line(
                  icon: Icons.call,
                  title: t('জরুরি নম্বর', 'Emergency numbers'),
                  sub: digits('999, 109, 1098, 102'),
                  onTap: () => push(const NumbersScreen())),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color color, fg;
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  const _Banner(
      {required this.color, required this.fg, required this.icon, required this.title, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
          color: color,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Line(icon: icon, color: fg, title: title, sub: sub.isEmpty ? null : sub, onTap: onTap)));
}

class _Tool extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool on;
  const _Tool(this.icon, this.label, this.onTap, {this.on = false});
  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Column(children: [
            AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: on ? C.red : Colors.white, shape: BoxShape.circle),
                child: Icon(icon, size: 30, color: on ? Colors.white : C.ink)),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, height: 1.2, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
          ]),
        ),
      );
}

/// Red button with calm rings; the rings ripple only while it is armed.
class SosButton extends StatefulWidget {
  final VoidCallback onFire;
  const SosButton({super.key, required this.onFire});
  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  bool _down = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: t('SOS পাঠান', 'Send SOS'),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: widget.onFire,
          child: SizedBox.square(
            dimension: 264,
            child: CustomPaint(
              painter: _Rings(_c),
              child: Center(
                child: AnimatedScale(
                  scale: _down ? .95 : 1,
                  duration: const Duration(milliseconds: 110),
                  child: Container(
                    width: 184,
                    height: 184,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: C.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 9)),
                    child: const ExcludeSemantics(
                        child: Text('SOS',
                            style: TextStyle(fontFamily: display, fontSize: 76, height: 1, fontWeight: FontWeight.w800, color: Colors.white))),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Rings extends CustomPainter {
  final Animation<double> a;
  _Rings(this.a) : super(repaint: a);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final p = (a.value + i / 3) % 1;
      canvas.drawCircle(
          c, 92 + 40 * p, Paint()..color = Colors.white.withValues(alpha: .38 * math.pow(1 - p, 1.4).toDouble()));
    }
  }

  @override
  bool shouldRepaint(_Rings old) => false;
}

class JourneyBanner extends StatefulWidget {
  const JourneyBanner({super.key});
  @override
  State<JourneyBanner> createState() => _JourneyBannerState();
}

class _JourneyBannerState extends State<JourneyBanner> {
  late final Timer _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  @override
  void initState() {
    super.initState();
    _t;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    if (a.journeyEnd == null) return const SizedBox();
    var d = a.journeyEnd!.difference(DateTime.now());
    if (d.isNegative) d = Duration.zero;
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${d.inHours > 0 ? '${d.inHours}:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(a.journeyNote.isEmpty ? t('নিরাপদ যাত্রা চলছে', 'Journey in progress') : a.journeyNote,
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600))),
          Text(digits(time),
              style: const TextStyle(color: Colors.white, fontFamily: display, fontSize: 38, height: 1, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 4),
        Text(t('সময় শেষ হলে নিজে থেকেই SOS যাবে', 'SOS goes out by itself when time runs out'),
            style: const TextStyle(color: Color(0xFFB9CAD4), fontSize: 15)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: C.ink),
                  onPressed: a.endJourney,
                  child: Text(t('পৌঁছে গেছি', 'I arrived')))),
          const SizedBox(width: 10),
          OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
              onPressed: () => a.extendJourney(const Duration(minutes: 10)),
              child: Text(t('+১০ মিনিট', '+10 min'))),
        ]),
      ]),
    );
  }
}
