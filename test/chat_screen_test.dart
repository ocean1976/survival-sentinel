import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survival_sentinel/models/survey_tree.dart';
import 'package:survival_sentinel/screens/chat_screen.dart';
import 'package:survival_sentinel/services/haven_content.dart';

/// Mock modda anket akışı ve büyük yazı boyutunda taşma kontrolü.
/// Taşma (RenderFlex overflow) testte hata olarak yakalanır.
void main() {
  setUp(() {
    SharedPreferences.resetStatic();
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
    HavenContent.instance.resetForTest();
  });

  Future<void> pumpChat(
    WidgetTester tester, {
    required Size size,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: ThemeData(fontFamily: 'SpaceMono'),
          home: const ChatScreen(),
        ),
      ),
    );
    // AI init başarısız olur (test ortamında model yok) ve mock'a düşer.
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('BÖLÜM 1 · DURUMU İŞARETLE').evaluate().isNotEmpty) break;
    }
  }

  Future<void> tapText(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    for (final size in [const Size(412, 900), const Size(880, 780)]) {
      testWidgets('yangın anketi ${size.width.toInt()}px, yazı x$scale',
          (tester) async {
        await pumpChat(tester, size: size, textScale: scale);
        expect(find.textContaining('SENTINEL'), findsWidgets);

        await tapText(tester, find.text('Yangın').first);
        await settle(tester);
        expect(find.text('> Yangın nerede?'), findsOneWidget);

        await tapText(tester, find.text('[1] Bina içi'));
        await settle(tester);
        expect(find.text('> Çıkış yolun açık mı?'), findsOneWidget);

        await tapText(tester, find.text('[2] Mahsur kaldım'));
        await settle(tester);
        // RAG v5: yangın hızlı seçimi onaylı kaynaklı karta (fire_escape)
        // gider; acil senaryo olduğu için statik acil ekranda açılır.
        // "Mahsur kaldım": önce odada korunma ve işaret kartı (2026-12-13).
        expect(find.byKey(const ValueKey('urgent-card-fire_trapped_room_01')),
            findsOneWidget);
        expect(find.textContaining('açık renkli bir bez'), findsOneWidget);
        expect(find.textContaining('Sıcak kapıyı açma'), findsNothing);
      });
    }
  }

  testWidgets('yazıdan anket tetiklenir, merhaba tetiklemez', (tester) async {
    await pumpChat(tester, size: const Size(412, 900));
    await tester.enterText(find.byType(TextField), 'deprm oldu');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.text('> Şu an neredesin?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'merhaba');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.text('SENTINEL> Şu an neredesin?'), findsOneWidget);
    expect(find.text('> Şu an neredesin?'), findsNothing);
  });

  testWidgets('bilgi sorusu ve düzeltme anket açmaz (telefon testi)',
      (tester) async {
    await pumpChat(tester, size: const Size(412, 900));
    await tester.enterText(
        find.byType(TextField), 'nükleer savaş çıkarsa ne yapmak lazım');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.textContaining('Şu an neredesin'), findsNothing);
    expect(find.textContaining('tehlikede misin'), findsNothing);

    await tester.enterText(find.byType(TextField), 'yangın demedim');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.text('> Yangın nerede?'), findsNothing);

    // Gerçek yangın hâlâ anket açar.
    await tester.enterText(find.byType(TextField), 'evde yangın çıktı');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    expect(find.text('> Yangın nerede?'), findsOneWidget);
  });

  testWidgets('bilmiyorum ilk seçeneği seçer', (tester) async {
    await pumpChat(tester, size: const Size(412, 900));
    await tapText(tester, find.text('Kayboldum').first);
    await settle(tester);
    await tapText(tester, find.text('[0] bilmiyorum, geç'));
    await settle(tester);
    // lost -> ilk seçenek "Az önce fark ettim" -> lost_fresh
    expect(find.text('ACİL'), findsOneWidget);
    expect(find.textContaining(SurveyTrees.answers['lost_fresh']!.important),
        findsOneWidget);
  });
}
