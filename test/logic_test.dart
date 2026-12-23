import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshake/core/app_state.dart';
import 'package:safeshake/core/models.dart';
import 'package:safeshake/core/nearby.dart';
import 'package:safeshake/core/shake_detector.dart';
import 'package:safeshake/core/sos_controller.dart';
import 'package:safeshake/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t0 = DateTime(2026);
  DateTime ms(int v) => t0.add(Duration(milliseconds: v));
  bool shake(ShakeDetector d, int at) {
    final r = d.add(30, 0, 0, ms(at));
    d.add(0, 0, 9.8, ms(at + 60));
    return r;
  }

  group('shake detector', () {
    test('one hard jolt does nothing', () => expect(shake(ShakeDetector(), 0), false));
    test('three quick shakes fire once', () {
      final d = ShakeDetector();
      expect([shake(d, 0), shake(d, 400), shake(d, 800)], [false, false, true]);
      expect([shake(d, 1200), shake(d, 1600), shake(d, 2000)], [false, false, false], reason: 'cooldown');
    });
    test('slow shakes do not add up', () {
      final d = ShakeDetector();
      expect([shake(d, 0), shake(d, 1500), shake(d, 3000), shake(d, 4500)], everyElement(false));
    });
    test('one long jolt counts once', () {
      final d = ShakeDetector();
      expect([for (var i = 0; i < 40; i++) d.add(30, 0, 0, ms(i * 30))], everyElement(false));
    });
  });

  test('phone cleaning accepts Bangla digits and rejects junk', () {
    expect(Contact.cleanPhone('০১৭১২-৩৪৫৬৭৮'), '01712345678');
    expect(Contact.cleanPhone('+880 1712 345678'), '+8801712345678');
    expect(Contact.cleanPhone('abc'), null);
  });

  test('sos text carries the map link', () {
    expect(composeSos('Help', lat: 22.5, lon: 91.8, blood: 'B+'), contains('q=22.500000,91.800000'));
    expect(composeSos('Help'), isNot(contains('maps')));
  });

  test('nearby parses nodes and ways, nearest first', () {
    final l = NearbyService.parse(
        '{"elements":[{"lat":23.9,"lon":90.4,"tags":{"amenity":"hospital","name":"Far"}},{"center":{"lat":23.801,"lon":90.4},"tags":{"amenity":"police","name":"Near"}}]}',
        23.8,
        90.4);
    expect(l.map((e) => e.name), ['Near', 'Far']);
  });

  testWidgets('sos button counts down and can be cancelled', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'onboarded': true, 'lang': 'en', 'shakeOn': false});
    final app = AppState(await SharedPreferences.getInstance());
    final sos = SosController(app);
    await tester.pumpWidget(SafeShakeApp(app: app, sos: sos));
    await tester.tap(find.text('SOS'));
    await tester.pump();
    expect(find.text('5'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(sos.phase, SosPhase.idle);
    expect(app.history.single.cancelled, true);
    await tester.pumpWidget(const SizedBox());
    sos.dispose();
  });
}
