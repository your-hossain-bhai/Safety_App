import 'package:material_ui/material_ui.dart';

/// SafeShake palette: logo sky blue, road-sign red for danger only, ink for text.
class C {
  static const sky = Color(0xFF35B3FF);
  static const skyDeep = Color(0xFF0A6FB5);
  static const ink = Color(0xFF10222E);
  static const soft = Color(0xFF50646F);
  static const ground = Color(0xFFEDF4F8);
  static const line = Color(0xFFD5E1E8);
  static const red = Color(0xFFD91F2B);
  static const amber = Color(0xFFFFB800);
  static const green = Color(0xFF12805C);
}

const display = 'AnekCond';

ThemeData buildTheme() {
  final cs = ColorScheme.fromSeed(seedColor: C.sky).copyWith(
      primary: C.skyDeep, onPrimary: Colors.white, error: C.red, surface: Colors.white, onSurface: C.ink, outline: C.line);
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: w));
  final base = ThemeData(colorScheme: cs, fontFamily: 'Anek', scaffoldBackgroundColor: C.ground);
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink).copyWith(
          headlineMedium: const TextStyle(fontFamily: display, fontSize: 34, height: 1.1, fontWeight: FontWeight.w800, color: C.ink),
          titleLarge: const TextStyle(fontFamily: display, fontSize: 25, height: 1.15, fontWeight: FontWeight.w800, color: C.ink),
          titleMedium: const TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w600, color: C.ink),
          bodyLarge: const TextStyle(fontSize: 17, height: 1.45, color: C.ink),
          bodyMedium: const TextStyle(fontSize: 15, height: 1.4, color: C.soft),
        ),
    appBarTheme: const AppBarTheme(
        backgroundColor: C.ground,
        foregroundColor: C.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: display, fontSize: 27, fontWeight: FontWeight.w800, color: C.ink)),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            backgroundColor: C.ink,
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontFamily: 'Anek', fontSize: 17, fontWeight: FontWeight.w600))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            foregroundColor: C.ink,
            minimumSize: const Size(64, 54),
            side: const BorderSide(color: C.ink, width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontFamily: 'Anek', fontSize: 17, fontWeight: FontWeight.w600))),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            foregroundColor: C.skyDeep,
            minimumSize: const Size(48, 48),
            textStyle: const TextStyle(fontFamily: 'Anek', fontSize: 16, fontWeight: FontWeight.w600))),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: b(C.line),
        enabledBorder: b(C.line),
        focusedBorder: b(C.skyDeep, 2),
        contentPadding: const EdgeInsets.all(16)),
    navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: C.sky.withValues(alpha: .25),
        height: 78,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Anek', fontSize: 14, height: 1.6, fontWeight: FontWeight.w600, color: C.ink))),
    bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
    snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: C.ink,
        contentTextStyle: TextStyle(fontFamily: 'Anek', fontSize: 16, color: Colors.white)),
    switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.skyDeep : C.soft),
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : C.soft)),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
  );
}

/// White group that holds related rows, split by hairlines.
class Group extends StatelessWidget {
  final List<Widget> children;
  const Group({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 60),
            children[i],
          ]
        ]),
      );
}

class Heading extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const Heading(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 26, 4, 10),
      child: Row(children: [
        Expanded(child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
        ?trailing,
      ]));
}

class Line extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? sub;
  final Widget? trailing;
  final VoidCallback? onTap;
  const Line({super.key, required this.icon, required this.title, this.sub, this.trailing, this.onTap, this.color = C.skyDeep});
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
          child: Row(children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 18),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (sub != null) Text(sub!, style: Theme.of(context).textTheme.bodyMedium),
            ])),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!]
            else if (onTap != null) const Icon(Icons.chevron_right, color: C.soft),
          ])));
}

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(m)));
