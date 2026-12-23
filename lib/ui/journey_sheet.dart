import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';

void showJourneySheet(BuildContext context) {
  final a = context.read<AppState>();
  final note = TextEditingController();
  var min = 20.0;
  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
          builder: (c, set) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t('নিরাপদ যাত্রা', 'Journey timer'), style: Theme.of(c).textTheme.titleLarge),
                Text(
                    a.contacts.isEmpty
                        ? t('আগে একজন আপনজন যোগ করুন, নইলে সময় শেষে জানানোর কেউ থাকবে না।', 'Add a contact first, or there is nobody to alert.')
                        : t('এই সময়ের মধ্যে "পৌঁছে গেছি" না চাপলে SOS যাবে।', 'If you do not press "I arrived" in time, SOS goes out.'),
                    style: Theme.of(c).textTheme.bodyMedium),
                const SizedBox(height: 14),
                TextField(controller: note, decoration: InputDecoration(labelText: t('কোথায় যাচ্ছেন?', 'Where are you going?'))),
                const SizedBox(height: 16),
                Text(t('${digits(min.round())} মিনিট', '${min.round()} minutes'),
                    textAlign: TextAlign.center, style: Theme.of(c).textTheme.headlineMedium),
                Slider(value: min, min: 5, max: 180, divisions: 35, onChanged: (v) => set(() => min = v)),
                FilledButton(
                    onPressed: a.contacts.isEmpty
                        ? null
                        : () {
                            a.startJourney(Duration(minutes: min.round()), note.text.trim());
                            Navigator.pop(c);
                          },
                    child: Text(t('যাত্রা শুরু', 'Start journey'))),
              ]))));
}
