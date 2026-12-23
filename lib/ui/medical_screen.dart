import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import 'theme.dart';

class MedicalScreen extends StatefulWidget {
  const MedicalScreen({super.key});
  @override
  State<MedicalScreen> createState() => _MedicalScreenState();
}

class _MedicalScreenState extends State<MedicalScreen> {
  late final MedicalCard m = context.read<AppState>().medical;
  late final _n = TextEditingController(text: m.name),
      _a = TextEditingController(text: m.allergies),
      _c = TextEditingController(text: m.conditions),
      _d = TextEditingController(text: m.medicines);
  late String _b = m.blood;

  @override
  void dispose() {
    for (final e in [_n, _a, _c, _d]) {
      e.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t('মেডিকেল কার্ড', 'Medical card'))),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
          Text(
              t('SOS চালু থাকলে পাশের মানুষ এটা দেখতে পাবে। SMS-এ শুধু নাম আর রক্তের গ্রুপ যায়। সবকিছু এই ফোনেই থাকে।',
                  'People helping you see this while SOS is active. The SMS carries only your name and blood group. Everything stays on this phone.'),
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          TextField(controller: _n, decoration: InputDecoration(labelText: t('আপনার নাম', 'Your name'))),
          Heading(t('রক্তের গ্রুপ', 'Blood group')),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final b in ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'])
              ChoiceChip(label: Text(b), selected: _b == b, onSelected: (s) => setState(() => _b = s ? b : '')),
          ]),
          const SizedBox(height: 16),
          TextField(controller: _a, decoration: InputDecoration(labelText: t('অ্যালার্জি', 'Allergies'))),
          const SizedBox(height: 12),
          TextField(controller: _c, decoration: InputDecoration(labelText: t('রোগ (যেমন অ্যাজমা, ডায়াবেটিস)', 'Conditions (asthma, diabetes)'))),
          const SizedBox(height: 12),
          TextField(controller: _d, decoration: InputDecoration(labelText: t('নিয়মিত ওষুধ', 'Regular medicines'))),
          const SizedBox(height: 20),
          FilledButton(
              onPressed: () {
                context.read<AppState>().saveMedical(MedicalCard(
                    name: _n.text.trim(), blood: _b, allergies: _a.text.trim(), conditions: _c.text.trim(), medicines: _d.text.trim()));
                Navigator.pop(context);
              },
              child: Text(t('সেভ করুন', 'Save'))),
        ]),
      );
}
