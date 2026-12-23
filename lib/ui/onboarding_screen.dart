import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/native.dart';
import 'contacts_screen.dart';
import 'theme.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    Widget step(String n, String title, String sub, bool done, String action, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: done ? null : f,
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      SizedBox(
                          width: 36,
                          child: done
                              ? const Icon(Icons.check_circle, color: C.green, size: 30)
                              : Text(digits(n), style: Theme.of(context).textTheme.headlineMedium)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium),
                        Text(sub, style: Theme.of(context).textTheme.bodyMedium),
                      ])),
                      if (!done) Text(action, style: const TextStyle(color: C.skyDeep, fontSize: 16, fontWeight: FontWeight.w600)),
                    ])))));
    return Scaffold(
      backgroundColor: C.sky,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 20), children: [
          Row(children: [
            Image.asset('assets/images/mark_white.png', height: 52, semanticLabel: 'SafeShake'),
            const Spacer(),
            TextButton(
                style: TextButton.styleFrom(foregroundColor: C.ink),
                onPressed: () => a.set('lang', a.lang == 'bn' ? 'en' : 'bn'),
                child: Text(a.lang == 'bn' ? 'English' : 'বাংলা')),
          ]),
          const SizedBox(height: 26),
          Text(t('বিপদে পড়লে\nফোনটা তিনবার\nঝাঁকান।', 'In trouble?\nShake your phone\nthree times.'),
              style: const TextStyle(fontFamily: display, fontSize: 52, height: 1.08, fontWeight: FontWeight.w800, color: C.ink)),
          const SizedBox(height: 12),
          Text(t('আপনার লোকেশন আপনজনের কাছে চলে যাবে।', 'Your location goes straight to people you trust.'),
              style: const TextStyle(fontSize: 19, height: 1.4, color: C.ink)),
          const SizedBox(height: 26),
          step('1', t('আপনজন যোগ করুন', 'Add a contact'), t('যিনি SMS পাবেন', 'The person who gets the SMS'), a.contacts.isNotEmpty, t('যোগ', 'Add'),
              () => editContact(context)),
          step('2', t('লোকেশন দিন', 'Allow location'), t('ম্যাপ লিংক পাঠাতে লাগে', 'Needed for the map link'), a.locationOk, t('অনুমতি', 'Allow'),
              () => a.refreshPermissions(ask: true)),
          if (Native.supported)
            step('3', t('SMS-এর অনুমতি দিন', 'Allow SMS'), t('যেন নিজে থেকেই মেসেজ যায়', 'So the message goes by itself'), a.smsOk, t('অনুমতি', 'Allow'), () async {
              await Native.askSms();
              a.refreshPermissions();
            }),
          const SizedBox(height: 10),
          FilledButton(onPressed: () => a.set('onboarded', true), child: Text(a.contacts.isEmpty ? t('পরে করব', 'Do this later') : t('শুরু করুন', 'Get started'))),
        ]),
      ),
    );
  }
}
