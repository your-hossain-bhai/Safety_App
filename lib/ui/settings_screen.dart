import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/native.dart';
import 'medical_screen.dart';
import 'theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _guard(BuildContext context, AppState a, bool on) async {
    if (!on) {
      await Native.stopGuard();
      return a.set('guardOn', false);
    }
    await Native.askNotifications();
    if (!a.smsOk) await Native.askSms();
    await a.refreshPermissions(ask: true);
    final ok = await Native.startGuard();
    if (!context.mounted) return;
    if (!ok) return toast(context, t('পাহারা চালু করা যায়নি। নোটিফিকেশনের অনুমতি দিন।', 'Could not start the guard. Allow notifications.'));
    a.set('guardOn', true);
    if (!await Native.batteryUnrestricted()) await Native.askBattery();
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    final sw = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: Text(t('সেটিংস', 'Settings'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        Group(children: [
          SwitchListTile(
              value: a.shakeOn,
              onChanged: (v) => a.set('shakeOn', v),
              title: Text(t('ঝাঁকিয়ে SOS', 'Shake to SOS'), style: sw),
              subtitle: Text(t('২ সেকেন্ডে ৩ বার ঝাঁকান', '3 shakes within 2 seconds'))),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t('কত জোরে ঝাঁকাতে হবে', 'How hard to shake'), style: sw),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: 0, label: Text(t('জোরে', 'Hard'))),
                      ButtonSegment(value: 1, label: Text(t('মাঝারি', 'Medium'))),
                      ButtonSegment(value: 2, label: Text(t('আস্তে', 'Light'))),
                    ],
                    selected: {a.sensitivity},
                    onSelectionChanged: a.shakeOn ? (s) => a.set('sensitivity', s.first) : null),
              ])),
          if (Native.supported)
            SwitchListTile(
                value: a.guardOn,
                onChanged: (v) => _guard(context, a, v),
                title: Text(t('সার্বক্ষণিক পাহারা', 'Always-on guard'), style: sw),
                subtitle: Text(t('অ্যাপ বন্ধ বা স্ক্রিন লক থাকলেও ঝাঁকুনি ধরবে। ব্যাটারি একটু বেশি খরচ হয়।',
                    'Detects shakes with the app closed or screen locked. Uses a little more battery.'))),
        ]),
        Heading(t('SOS মেসেজ', 'SOS message')),
        Group(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t('বাতিল করার সময়', 'Time to cancel'), style: sw),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      for (final s in [3, 5, 10]) ButtonSegment(value: s, label: Text(t('${digits(s)} সেকেন্ড', '$s sec')))
                    ],
                    selected: {a.countdown},
                    onSelectionChanged: (s) => a.set('countdown', s.first)),
              ])),
          Line(icon: Icons.edit_note, title: t('মেসেজের লেখা', 'Message text'), sub: a.messageBody(), onTap: () => _message(context, a)),
          SwitchListTile(
              value: a.sirenOnSos,
              onChanged: (v) => a.set('siren', v),
              title: Text(t('SOS-এর সাথে সাইরেন', 'Siren with SOS'), style: sw),
              subtitle: Text(t('গোপনে সাহায্য চাইলে বন্ধ রাখুন', 'Keep this off to ask for help quietly'))),
          if (Native.supported && !a.smsOk)
            Line(
                icon: Icons.sms_failed_outlined,
                color: C.red,
                title: t('নিজে থেকে SMS পাঠানোর অনুমতি দিন', 'Allow automatic SMS'),
                sub: t('না দিলে SMS অ্যাপ খুলবে, আপনাকে পাঠান চাপতে হবে', 'Otherwise the SMS app opens and you press send'),
                onTap: () async {
                  await Native.askSms();
                  a.refreshPermissions();
                }),
        ]),
        Heading(t('আরও', 'More')),
        Group(children: [
          Line(
              icon: Icons.medical_information_outlined,
              title: t('মেডিকেল কার্ড', 'Medical card'),
              sub: a.medical.isEmpty ? t('এখনো খালি', 'Empty') : [a.medical.name, a.medical.blood].where((e) => e.isNotEmpty).join('  '),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedicalScreen()))),
          Line(
              icon: Icons.history,
              title: t('SOS-এর ইতিহাস', 'SOS history'),
              sub: t('${digits(a.history.length)}টি', '${a.history.length} entries'),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
          Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(child: Text('ভাষা / Language', style: sw)),
                SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [ButtonSegment(value: 'bn', label: Text('বাংলা')), ButtonSegment(value: 'en', label: Text('English'))],
                    selected: {a.lang},
                    onSelectionChanged: (s) => a.set('lang', s.first)),
              ])),
        ]),
        const SizedBox(height: 18),
        Text(
            t('আপনার আপনজন, লোকেশন ও মেডিকেল তথ্য শুধু এই ফোনে থাকে। কোনো সার্ভারে যায় না।',
                'Your contacts, location and medical details stay on this phone. Nothing is uploaded to a server.'),
            style: Theme.of(context).textTheme.bodyMedium),
      ]),
    );
  }

  void _message(BuildContext context, AppState a) {
    final c = TextEditingController(text: a.customMessage);
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (x) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(x).bottom),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(t('মেসেজের লেখা', 'Message text'), style: Theme.of(x).textTheme.titleLarge),
              Text(t('ম্যাপ লিংক নিজে থেকেই যোগ হবে। খালি রাখলে ডিফল্ট লেখা যাবে।', 'The map link is added for you. Leave empty for the default text.')),
              const SizedBox(height: 14),
              TextField(controller: c, maxLines: 4, maxLength: 200, decoration: const InputDecoration()),
              FilledButton(
                  onPressed: () {
                    a.set('message', c.text.trim());
                    Navigator.pop(x);
                  },
                  child: Text(t('সেভ করুন', 'Save'))),
            ])));
  }
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(t('SOS-এর ইতিহাস', 'SOS history')), actions: [
        if (a.history.isNotEmpty) TextButton(onPressed: a.clearHistory, child: Text(t('মুছুন', 'Clear'))),
      ]),
      body: a.history.isEmpty
          ? Center(child: Text(t('এখনো কোনো SOS পাঠানো হয়নি', 'No SOS sent yet'), style: Theme.of(context).textTheme.bodyLarge))
          : ListView(padding: const EdgeInsets.all(16), children: [
              Group(children: [
                for (final e in a.history)
                  Line(
                      icon: e.cancelled ? Icons.cancel_outlined : Icons.sos,
                      color: e.cancelled ? C.soft : C.red,
                      title: digits(DateFormat('d/M/yyyy, h:mm a').format(e.at)),
                      sub: e.cancelled
                          ? t('বাতিল করা হয়েছে', 'Cancelled')
                          : t('${digits(e.reached)} জনের কাছে SMS গেছে', 'SMS sent to ${e.reached}')),
              ]),
            ]),
    );
  }
}
