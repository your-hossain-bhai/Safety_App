import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/sos_controller.dart';
import 'theme.dart';

class NumbersScreen extends StatelessWidget {
  const NumbersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final list = [
      ('999', t('জাতীয় জরুরি সেবা', 'National emergency'), t('পুলিশ, ফায়ার সার্ভিস, অ্যাম্বুলেন্স', 'Police, fire, ambulance')),
      ('109', t('নারী ও শিশু নির্যাতন প্রতিরোধ', 'Violence against women and children'), t('টোল ফ্রি, ২৪ ঘণ্টা', 'Toll free, 24 hours')),
      ('1098', t('চাইল্ড হেল্পলাইন', 'Child helpline'), t('শিশুর যেকোনো বিপদে', 'For any child in danger')),
      ('102', t('ফায়ার সার্ভিস', 'Fire service'), t('আগুন ও উদ্ধার', 'Fire and rescue')),
      ('16263', t('স্বাস্থ্য বাতায়ন', 'Health helpline'), t('ডাক্তারের পরামর্শ', 'Talk to a doctor')),
      ('333', t('সরকারি তথ্য ও সেবা', 'Government information'), t('সামাজিক সমস্যা জানাতে', 'Report local problems')),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(t('জরুরি নম্বর', 'Emergency numbers'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
        Group(children: [
          for (final (n, title, sub) in list)
            InkWell(
                onTap: () => SosController.dial(n),
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      SizedBox(
                          width: 92,
                          child: Text(digits(n),
                              style: TextStyle(fontFamily: display, fontSize: 34, height: 1, fontWeight: FontWeight.w800, color: n == '999' ? C.red : C.ink))),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium),
                        Text(sub, style: Theme.of(context).textTheme.bodyMedium),
                      ])),
                      const Icon(Icons.call, color: C.skyDeep),
                    ]))),
        ]),
      ]),
    );
  }
}
