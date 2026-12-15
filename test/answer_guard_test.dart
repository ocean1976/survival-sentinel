// Telefon testi 2026-12-15'in gerçek kötü cevaplarıyla AnswerGuard,
// cevap dili, acil numara yer tutucusu ve süren tehlikede kritik adımlar.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survival_sentinel/models/content_card.dart';
import 'package:survival_sentinel/screens/chat_screen.dart';
import 'package:survival_sentinel/services/ai_service.dart';
import 'package:survival_sentinel/services/answer_guard.dart';
import 'package:survival_sentinel/services/haven_content.dart';
import 'package:survival_sentinel/services/reply_language.dart';

class FakeAI extends AIService {
  final prompts = <String>[];
  final replies = <String>[];
  @override
  Future<void> initialize({InitProgressCallback? onProgress}) async {}
  @override
  Future<String> generateResponse(String prompt) async {
    prompts.add(prompt);
    return replies.isNotEmpty ? replies.removeAt(0) : 'Model cevabı ${prompts.length}.';
  }

  @override
  void dispose() {}
}

ContentCard card(String id) {
  final list = jsonDecode(File('assets/haven/cards.json').readAsStringSync())
      as List;
  return ContentCard.fromJson(
      list.cast<Map<String, dynamic>>().firstWhere((c) => c['card_id'] == id));
}

void main() {
  group('AnswerGuard', () {
    test('kullanıcının cümlesini geri yazan ilk cümle silinir', () {
      expect(
          AnswerGuard.stripEcho(
              'Sel geldi su eve giriyor. 1. En üst kata çıkın.',
              'sel geldi su eve giriyor'),
          '1. En üst kata çıkın.');
      expect(
          AnswerGuard.stripEcho(
              'Deprem oldu bina çatladı, çıkayım mı? Sarsıntı bittiyse merdivenle çık.',
              'DEPREM OLDU BİNA ÇATLADI ÇIKAYIM MI'),
          startsWith('Sarsıntı'));
      // Gerçek cevap ilk cümleyse dokunulmaz.
      expect(
          AnswerGuard.stripEcho('Evet, kaynatmak mikropları öldürür. 1 dakika kaynat.',
              'mikropları öldürmek için suyu kaynatayım mı'),
          startsWith('Evet'));
    });

    test('cevap içinde tekrar eden cümleler silinir', () {
      const a = 'Derin nefes al. Derin nefes al.\nDerin nefes al.\n'
          'Ambalajlı su kullan. Derin nefes al.';
      final c = AnswerGuard.dedupeSentences(a);
      expect('Derin nefes al'.allMatches(c).length, 1);
      expect(c, contains('Ambalajlı su kullan.'));
    });

    test('önceki cevabın tekrarı yakalanır', () {
      const prev = 'Durduğun yerde kal. Yardım çağır ve konumunu bildir. '
          'Bilmediğin alana rastgele ilerleme.';
      const same = 'Durduğun yerde kal. Yardım çağır ve konumunu bildir. '
          'Bilmediğin alana rastgele ilerleme. Ayrıca sakin ol.';
      expect(AnswerGuard.repeats(same, prev), isTrue);
      expect(
          AnswerGuard.repeats(
              'Ekran parlaklığını düşür ve gereksiz uygulamaları kapat.', prev),
          isFalse);
    });

    test('kritik adımlar kartın kendi cümleleri, numara yoksa düzgün', () {
      final c = AnswerGuard.criticalSteps(card('flood_trapped_01'), 'tr')!;
      expect(c, startsWith('ÖNCE ŞUNLAR:'));
      expect(c, contains('en üst kata çıkın'));
      expect(c, contains('tavan arasına'));
      final s = AnswerGuard.criticalSteps(card('transport_stranded_winter_01'), 'tr')!;
      expect(s, contains('Araçta kalın'));
      expect(s, contains('Motoru camlar kapalıyken'));
    });
  });

  test('acil numara yer tutucusu: ülke yoksa bozuk cümle yok', () {
    final t = ContentCard.fill('{EMERGENCY_NUMBER} numarasını arayın. '
        '{EMERGENCY_NUMBER} üzerinden yardım isteyin.', 'tr');
    expect(t, 'acil yardım numarasını arayın. '
        'acil yardım numarası üzerinden yardım isteyin.');
    expect(ContentCard.fill('{EMERGENCY_NUMBER} numarasını arayın.', 'tr',
        emergencyNumber: '112'), '112 numarasını arayın.');
  });

  test('cevap dili soru dili', () {
    expect(ReplyLanguage.of('earthquake what should i do', 'tr'), 'en');
    expect(ReplyLanguage.of('how to purify water without fire', 'tr'), 'en');
    expect(ReplyLanguage.of('I have chest pain', 'tr'), 'en');
    expect(ReplyLanguage.of('flood geldi help', 'tr'), 'tr');
    expect(ReplyLanguage.of('deprem kit list please', 'tr'), 'tr');
    expect(ReplyLanguage.of('su yok', 'tr'), 'tr');
    expect(ReplyLanguage.of('ok', 'tr'), 'tr');
  });

  group('sohbet ekranı', () {
    late FakeAI ai;
    setUp(() {
      SharedPreferences.resetStatic();
      rootBundle.clear();
      SharedPreferences.setMockInitialValues({});
      HavenContent.instance.resetForTest();
      ai = FakeAI();
      ChatScreen.debugAIServiceFactory = () => ai;
    });
    tearDown(() => ChatScreen.debugAIServiceFactory = null);

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: ChatScreen()));
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 200));
        if (find.text('BÖLÜM 1 · DURUMU İŞARETLE').evaluate().isNotEmpty) break;
      }
    }

    Future<void> say(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets('selde kritik adımlar başta, geri yazma silinir, ülke sorulur',
        (tester) async {
      await pump(tester);
      ai.replies.add('Sel geldi su eve giriyor. Hemen dışarı çıkın.');
      await say(tester, 'sel geldi su eve giriyor');
      expect(ai.prompts.last, contains('ÖNCE ŞUNLAR:'));
      expect(find.textContaining('ÖNCE ŞUNLAR', findRichText: true),
          findsWidgets);
      expect(find.textContaining('Sel geldi su eve giriyor.', findRichText: true),
          findsNothing);
      expect(find.textContaining('hangi ülkedesin', findRichText: true),
          findsOneWidget);
      // Bilgi sorusunda blok yok.
      HavenContent.instance.resetForTest();
    });

    testWidgets('bilgi sorusunda kritik adım bloğu yok', (tester) async {
      await pump(tester);
      await say(tester, 'deprem olursa ne yapmalıyım');
      expect(ai.prompts.last, isNot(contains('ÖNCE ŞUNLAR:')));
    });

    testWidgets('İngilizce soru İngilizce prompt alır', (tester) async {
      await pump(tester);
      await say(tester, 'earthquake what should i do');
      expect(ai.prompts.last, contains('HOW TO ANSWER'));
    });
  });
}
