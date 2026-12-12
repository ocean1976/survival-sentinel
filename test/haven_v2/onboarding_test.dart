import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survival_sentinel/main.dart';
import 'package:survival_sentinel/screens/chat_screen.dart';
import 'package:survival_sentinel/screens/urgent_screen.dart';
import 'package:survival_sentinel/services/haven_content.dart';

/// İlk açılış: ACİL düğmesi (floatingActionButton) ekranı kaplamamalı;
/// onboarding düğmeleri çalışmalı. Hata: Fold 7'de her dokunuş acil
/// ekranını açıyordu (2026-12-12).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    HavenContent.instance.resetForTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (c) async => '/tmp/haven_test_docs');
  });

  for (final size in [const Size(412, 915), const Size(884, 1040)]) {
    testWidgets('onboarding -> modelsiz test -> sohbet ($size)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const HavenProtocolApp());
      Future<void> spin() async {
        for (var i = 0; i < 30; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await spin();
      final fab = find.byKey(const ValueKey('haven-emergency-button'));
      final r = tester.getRect(fab);
      expect(r.height, lessThan(80));
      expect(r.width, lessThan(size.width / 2));

      await tester.tap(find.text('BAŞLA →'));
      await spin();
      expect(find.byType(UrgentScreen), findsNothing);
      expect(find.text('DEVAM →'), findsOneWidget);
      await tester.tap(find.text('DEVAM →'));
      await spin();
      await tester.tap(find.byKey(const ValueKey('onb-skip-test')));
      await spin();
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.byType(UrgentScreen), findsNothing);

      // ACİL düğmesi hâlâ açılır ve GERİ ile dönülür.
      await tester.tap(find.byKey(const ValueKey('haven-emergency-button')));
      await spin();
      expect(find.byType(UrgentScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('urgent-back')));
      await spin();
      expect(find.byType(UrgentScreen), findsNothing);
    });
  }
}
