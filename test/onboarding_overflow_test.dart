import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survival_sentinel/screens/onboarding_screen.dart';
import 'package:survival_sentinel/services/usage_service.dart';

/// Telefon testi (2026-12-13): "Dosya bütünlüğü doğrulanıyor (SHA-256)"
/// kutudan taşıyordu. Taşma testte hata olarak yakalanır.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (c) async => '/tmp/haven_test_docs');
  });
  tearDown(() => OnboardingScreen.debugVerifyingLabel = null);

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('doğrulama metni taşmaz (320px, yazı x$scale)',
        (tester) async {
      OnboardingScreen.debugVerifyingLabel =
          'Dosya bütünlüğü doğrulanıyor (SHA-256)';
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(
            size: const Size(320, 700),
            textScaler: TextScaler.linear(scale)),
        child: MaterialApp(
          home: OnboardingScreen(usage: UsageService(), onComplete: () {}),
        ),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('onb-stage-label')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
