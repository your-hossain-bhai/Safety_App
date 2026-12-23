import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/sos_controller.dart';
import 'theme.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(t('আপনজন', 'Contacts'))),
      floatingActionButton: a.contacts.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: C.ink,
              foregroundColor: Colors.white,
              onPressed: () => editContact(context),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(t('যোগ করুন', 'Add'))),
      body: a.contacts.isEmpty
          ? Center(
              child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(t('বিপদে কাকে জানাবেন?', 'Who should know first?'),
                        textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 10),
                    Text(
                        t('এমন ২-৩ জনকে রাখুন যারা ফোন ধরেন এবং কাছাকাছি থাকেন।',
                            'Pick two or three people who answer their phone and live close by.'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                        onPressed: () => editContact(context),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: Text(t('প্রথম জনকে যোগ করুন', 'Add the first person'))),
                  ])))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
              Group(children: [
                for (final c in a.contacts)
                  Line(
                      icon: Icons.person,
                      title: c.name,
                      sub: [c.phone, if (c.relation.isNotEmpty) c.relation].join('  '),
                      onTap: () => editContact(context, c),
                      trailing: IconButton(
                          tooltip: t('কল করুন', 'Call'), onPressed: () => SosController.dial(c.phone), icon: const Icon(Icons.call, color: C.skyDeep))),
              ]),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                  onPressed: () => SosController.openSms(
                      [for (final c in a.contacts) c.phone],
                      t('আমি SafeShake অ্যাপে আপনাকে জরুরি যোগাযোগ হিসেবে রেখেছি। বিপদে পড়লে এখান থেকে লোকেশনসহ SMS পাবেন।',
                          'I added you as my emergency contact in SafeShake. If I am in trouble you will get an SMS with my location.')),
                  icon: const Icon(Icons.sms_outlined),
                  label: Text(t('তাদের আগে থেকে জানিয়ে রাখুন', 'Let them know in advance'))),
            ]),
    );
  }
}

Future<void> editContact(BuildContext context, [Contact? c]) => showModalBottomSheet(
    context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _Editor(c));

class _Editor extends StatefulWidget {
  final Contact? c;
  const _Editor(this.c);
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  final _f = GlobalKey<FormState>();
  late final _n = TextEditingController(text: widget.c?.name), _p = TextEditingController(text: widget.c?.phone);
  late String _r = widget.c?.relation ?? '';

  @override
  void dispose() {
    _n.dispose();
    _p.dispose();
    super.dispose();
  }

  void _save() {
    if (!_f.currentState!.validate()) return;
    context.read<AppState>().upsertContact(Contact(
        id: widget.c?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: _n.text.trim(),
        phone: Contact.cleanPhone(_p.text)!,
        relation: _r));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
            key: _f,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(widget.c == null ? t('নতুন আপনজন', 'New contact') : t('তথ্য বদলান', 'Edit contact'),
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _n,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: t('নাম', 'Name')),
                  validator: (v) => (v ?? '').trim().isEmpty ? t('নাম লিখুন', 'Enter a name') : null),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _p,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: t('মোবাইল নম্বর', 'Mobile number'), hintText: '01XXXXXXXXX'),
                  validator: (v) => Contact.cleanPhone(v ?? '') == null ? t('সঠিক নম্বর লিখুন', 'Enter a valid number') : null),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                for (final r in [t('মা', 'Mother'), t('বাবা', 'Father'), t('ভাই', 'Brother'), t('বোন', 'Sister'), t('বন্ধু', 'Friend'), t('স্বামী/স্ত্রী', 'Spouse')])
                  ChoiceChip(label: Text(r), selected: _r == r, onSelected: (s) => setState(() => _r = s ? r : '')),
              ]),
              const SizedBox(height: 18),
              FilledButton(onPressed: _save, child: Text(t('সেভ করুন', 'Save'))),
              if (widget.c != null)
                TextButton(
                    style: TextButton.styleFrom(foregroundColor: C.red),
                    onPressed: () {
                      context.read<AppState>().removeContact(widget.c!.id);
                      Navigator.pop(context);
                    },
                    child: Text(t('তালিকা থেকে সরান', 'Remove from the list'))),
            ])),
      );
}
