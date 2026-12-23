import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_state.dart';
import 'core/sos_controller.dart';
import 'ui/contacts_screen.dart';
import 'ui/home_screen.dart';
import 'ui/map_screen.dart';
import 'ui/onboarding_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/sos_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState(await SharedPreferences.getInstance());
  runApp(SafeShakeApp(app: app, sos: SosController(app)));
}

class SafeShakeApp extends StatefulWidget {
  final AppState app;
  final SosController sos;
  const SafeShakeApp({super.key, required this.app, required this.sos});
  @override
  State<SafeShakeApp> createState() => _SafeShakeAppState();
}

class _SafeShakeAppState extends State<SafeShakeApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.sos.setForeground(true);
    if (widget.app.onboarded) widget.app.refreshPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      widget.sos.setForeground(true);
      widget.app.refreshPermissions();
    } else if (s == AppLifecycleState.paused || s == AppLifecycleState.detached) {
      widget.sos.setForeground(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: widget.app),
          ChangeNotifierProvider.value(value: widget.sos),
        ],
        child: MaterialApp(
          title: 'SafeShake',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          // The SOS layer sits above every route, so an alarm always wins.
          builder: (context, child) => Stack(children: [
            child!,
            if (context.select<SosController, bool>((s) => s.phase != SosPhase.idle)) const Positioned.fill(child: SosScreen()),
          ]),
          home: Builder(builder: (c) => c.select<AppState, bool>((a) => a.onboarded) ? const Shell() : const OnboardingScreen()),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> {
  int tab = 0;
  void go(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return Scaffold(
      body: switch (tab) {
        0 => HomeScreen(onTab: go),
        1 => const MapScreen(),
        2 => const ContactsScreen(),
        _ => const SettingsScreen(),
      },
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: go, destinations: [
        NavigationDestination(icon: const Icon(Icons.shield_outlined), selectedIcon: const Icon(Icons.shield), label: t('হোম', 'Home')),
        NavigationDestination(icon: const Icon(Icons.map_outlined), selectedIcon: const Icon(Icons.map), label: t('ম্যাপ', 'Map')),
        NavigationDestination(icon: const Icon(Icons.group_outlined), selectedIcon: const Icon(Icons.group), label: t('আপনজন', 'Contacts')),
        NavigationDestination(icon: const Icon(Icons.tune), label: t('সেটিংস', 'Settings')),
      ]),
    );
  }
}
