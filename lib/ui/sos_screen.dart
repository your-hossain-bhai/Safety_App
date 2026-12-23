import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/native.dart';
import '../core/sos_controller.dart';
import 'theme.dart';

class SosScreen extends StatelessWidget {
  const SosScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<SosController>();
    return Material(
        color: C.red,
        child: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: s.phase == SosPhase.countdown ? _Countdown(s) : _Active(s)))));
  }
}

const _white = TextStyle(color: Colors.white, fontSize: 18, height: 1.4, fontWeight: FontWeight.w600);

class _Countdown extends StatelessWidget {
  final SosController s;
  const _Countdown(this.s);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Spacer(),
          Text(
              switch (s.source) {
                'shake' => t('ঝাঁকুনি ধরা পড়েছে', 'Shake detected'),
                'journey' => t('যাত্রার সময় শেষ', 'Journey time is up'),
                _ => t('SOS যাচ্ছে', 'Sending SOS'),
              },
              style: _white.copyWith(fontSize: 24)),
          Semantics(
              liveRegion: true,
              child: Text(digits(s.left),
                  style: const TextStyle(fontFamily: display, color: Colors.white, fontSize: 230, height: 1.05, fontWeight: FontWeight.w800))),
          Text(
              s.app.contacts.isEmpty
                  ? t('কোনো আপনজন যোগ করা নেই। ৯৯৯-এ কল করতে পারবেন।', 'No contacts saved. You can still call 999.')
                  : t('${digits(s.app.contacts.length)} জনের কাছে লোকেশন যাবে', 'Your location goes to ${s.app.contacts.length} people'),
              textAlign: TextAlign.center,
              style: _white),
          const Spacer(),
          SizedBox(
              width: double.infinity,
              height: 92,
              child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: C.ink,
                      textStyle: const TextStyle(fontFamily: display, fontSize: 34, fontWeight: FontWeight.w800)),
                  onPressed: s.cancel,
                  child: Text(t('বাতিল করুন', 'Cancel')))),
          const SizedBox(height: 10),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size.fromHeight(56)),
              onPressed: s.fire,
              child: Text(t('অপেক্ষা না করে এখনই পাঠান', 'Send now, do not wait'))),
        ]),
      );
}

class _Active extends StatelessWidget {
  final SosController s;
  const _Active(this.s);
  @override
  Widget build(BuildContext context) {
    final m = s.app.medical;
    final sending = s.phase == SosPhase.sending;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(sending ? t('পাঠানো হচ্ছে…', 'Sending…') : t('SOS চালু আছে', 'SOS is active'),
          style: const TextStyle(fontFamily: display, color: Colors.white, fontSize: 44, height: 1.1, fontWeight: FontWeight.w800)),
      Text(
          s.where != null
              ? t('লোকেশন পাওয়া গেছে, ${digits(s.where!.accuracy.round())} মিটারের মধ্যে', 'Location found, within ${s.where!.accuracy.round()} m')
              : sending
                  ? t('লোকেশন খোঁজা হচ্ছে', 'Finding your location')
                  : t('লোকেশন পাওয়া যায়নি। কলে জায়গার নাম বলুন।', 'No location. Say where you are when you call.'),
          style: _white),
      const SizedBox(height: 18),
      SizedBox(
          height: 84,
          child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: C.red,
                  textStyle: const TextStyle(fontFamily: display, fontSize: 34, fontWeight: FontWeight.w800)),
              onPressed: () => SosController.dial('999'),
              icon: const Icon(Icons.call, size: 34),
              label: Text(t('৯৯৯-এ কল', 'Call 999')))),
      const SizedBox(height: 16),
      if (s.delivery.isNotEmpty)
        Group(children: [
          for (final c in s.app.contacts)
            Line(
                icon: switch (s.delivery[c.phone]) {
                  Delivery.sent => Icons.check_circle,
                  Delivery.failed => Icons.error,
                  _ => Icons.schedule_send,
                },
                color: switch (s.delivery[c.phone]) { Delivery.sent => C.green, Delivery.failed => C.red, _ => C.soft },
                title: c.name,
                sub: switch (s.delivery[c.phone]) {
                  Delivery.sent => t('SMS পাঠানো হয়েছে', 'SMS sent'),
                  Delivery.failed => t('SMS যায়নি, কল করুন', 'SMS failed, call instead'),
                  _ => sending ? t('পাঠানো হচ্ছে', 'Sending') : t('SMS অ্যাপে পাঠান চাপুন', 'Press send in your SMS app'),
                },
                trailing: IconButton(
                    tooltip: t('${c.name}-কে কল', 'Call ${c.name}'),
                    onPressed: () => SosController.dial(c.phone),
                    icon: const Icon(Icons.call, color: C.ink))),
        ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _tile(Icons.campaign, s.sirenOn ? t('সাইরেন থামান', 'Stop siren') : t('সাইরেন', 'Siren'), s.sirenOn, s.toggleSiren)),
        if (Native.supported) ...[
          const SizedBox(width: 10),
          Expanded(child: _tile(Icons.flashlight_on, s.torchOn ? t('আলো থামান', 'Stop strobe') : t('ঝলক আলো', 'Strobe'), s.torchOn, s.toggleTorch)),
        ],
        const SizedBox(width: 10),
        Expanded(child: _tile(Icons.my_location, t('আবার পাঠান', 'Send again'), false, sending ? null : s.sendAlert)),
      ]),
      if (!m.isEmpty) ...[
        const SizedBox(height: 14),
        Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('সাহায্যকারীর জন্য', 'For the person helping'), style: Theme.of(context).textTheme.titleLarge),
              for (final (k, v) in [
                (t('নাম', 'Name'), m.name),
                (t('রক্তের গ্রুপ', 'Blood group'), m.blood),
                (t('অ্যালার্জি', 'Allergies'), m.allergies),
                (t('রোগ', 'Conditions'), m.conditions),
                (t('ওষুধ', 'Medicines'), m.medicines)
              ])
                if (v.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('$k: $v', style: Theme.of(context).textTheme.bodyLarge)),
            ])),
      ],
      const SizedBox(height: 22),
      OutlinedButton(
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white, side: const BorderSide(color: Colors.white, width: 2), minimumSize: const Size.fromHeight(64)),
          onPressed: () async {
            if (s.app.contacts.isNotEmpty) await s.sendSafe();
            s.markSafe();
          },
          child: Text(s.app.contacts.isEmpty ? t('আমি নিরাপদ', 'I am safe') : t('আমি নিরাপদ, সবাইকে জানান', 'I am safe, tell everyone'))),
      TextButton(
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          onPressed: s.markSafe,
          child: Text(t('না জানিয়ে বন্ধ করুন', 'Close without a message'))),
    ]);
  }

  Widget _tile(IconData i, String l, bool on, VoidCallback? f) => Material(
      color: on ? C.ink : const Color(0xFFB4141F),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
          onTap: f,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              child: Column(children: [
                Icon(i, color: Colors.white, size: 28),
                const SizedBox(height: 4),
                Text(l, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))
              ]))));
}
