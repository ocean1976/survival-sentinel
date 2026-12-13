// Telefon testindeki konuşmaların uçtan uca tekrarı (2026-12-13).
// Gerçek model yerine sahte servis: modele giden prompt yakalanır.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survival_sentinel/screens/chat_screen.dart';
import 'package:survival_sentinel/services/ai_service.dart';
import 'package:survival_sentinel/services/haven_content.dart';

class FakeAI extends AIService {
  final prompts = <String>[];

  /// Doluysa her çağrıda bu metin döner (döngü testi).
  String? fixed;
  @override
  Future<void> initialize({InitProgressCallback? onProgress}) async {}
  @override
  Future<String> generateResponse(String prompt) async {
    prompts.add(prompt);
    return fixed ?? 'MODEL_YANITI_${prompts.length}';
  }

  @override
  void dispose() {}
}

const verbose = bool.fromEnvironment('E2E_VERBOSE');

void main() {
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

  List<String> cardIds(String p) => RegExp(r'<card id="([^"]+)">')
      .allMatches(p)
      .map((m) => m.group(1)!)
      .toList();
  String history(String p) {
    final i = p.indexOf('(Bu sohbette daha önce');
    return i < 0 ? '' : p.substring(i);
  }

  void dump(String label) {
    if (!verbose) return;
    final p = ai.prompts.last;
    // ignore: avoid_print
    print('--- $label\ncards: ${cardIds(p)}\nchunks: ${RegExp(r'Kaynak:[^\n]*').allMatches(p).map((m) => m.group(0)).toList()}\n${history(p)}\n');
  }

  testWidgets('nükleer bilgi sorusu, takip ve düzeltme', (tester) async {
    await pump(tester);
    await say(tester, 'nükleer savaş çıkarsa ne yapmak lazım');
    expect(find.textContaining('Şu an neredesin'), findsNothing);
    expect(find.textContaining('tehlikede misin'), findsNothing);
    expect(ai.prompts, hasLength(1));
    expect(find.textContaining('MODEL_YANITI_1'), findsOneWidget);
    dump('nükleer çıkarsa');
    expect(cardIds(ai.prompts.last).join(' '),
        anyOf(contains('nuclear'), contains('fallout')));

    await say(tester, 'nükleer serpinti olduğunda ne yapmak lazım');
    expect(find.textContaining('Şu an neredesin'), findsNothing);
    expect(ai.prompts, hasLength(2));
    dump('serpinti olduğunda');
    expect(history(ai.prompts.last), contains('nükleer savaş çıkarsa'));

    await say(tester, 'detay ver');
    expect(ai.prompts, hasLength(3));
    dump('detay ver');
    expect(history(ai.prompts.last), contains('serpinti'));

    await say(tester, 'yangin demedim');
    expect(find.text('> Yangın nerede?'), findsNothing);
    expect(ai.prompts, hasLength(4));
    dump('yangin demedim');
    expect(history(ai.prompts.last), contains('serpinti'));
    expect(cardIds(ai.prompts.last).where((c) => c.startsWith('fire')),
        isEmpty);
  });

  testWidgets('doğada kayboldum, sonra ulaşamıyorum', (tester) async {
    await pump(tester);
    await say(tester, 'nükleer savaş çıkarsa ne yapmak lazım');
    await say(tester, 'doğada kayboldum');
    // yazılan mesaj anket açmaz: model kayıp kartıyla cevaplar
    expect(ai.prompts, hasLength(2));
    expect(cardIds(ai.prompts.last), contains('outdoor_lost_01'));
    await say(tester, 'arama kurtarmaya ulaşamıyorum telefon çekmiyor');
    expect(ai.prompts, hasLength(3));
    dump('ulaşamıyorum');
    expect(history(ai.prompts.last), contains('kayboldum'));
    // Hâlâ kayıp: kayıp kartı bağlamda kalır, yalnız iletişim kartı değil.
    expect(cardIds(ai.prompts.last).where((c) => c.startsWith('outdoor')),
        isNotEmpty);
    await say(tester, 'ulaşamıyorum');
    expect(ai.prompts, hasLength(4));
    dump('ulaşamıyorum (kısa)');
    // Konu nükleere kaymaz (telefon testi 2026-12-13).
    final ids = cardIds(ai.prompts.last).join(' ');
    expect(ids, isNot(contains('nuclear')));
    expect(ids, contains('outdoor'));
  });

  testWidgets('deprem: dışarıdayım ve çök-kapan-tutun sorusu', (tester) async {
    await pump(tester);
    await say(tester, 'deprem sırasında nasıl çök kapan tutun yapabilirim');
    expect(ai.prompts, hasLength(1));
    dump('çök kapan tutun');
    expect(cardIds(ai.prompts.last).join(' '), contains('quake'));
    await say(tester, 'dışarıdayım');
    expect(ai.prompts, hasLength(2));
    dump('dışarıdayım');
    expect(cardIds(ai.prompts.last).join(' '), contains('quake'));
  });

  testWidgets('çöp poşeti ve bant sorusu kaynak bulur', (tester) async {
    await pump(tester);
    await say(tester,
        'diyorlarki nukleer savas icin hazirliklar arasonda cop poseti ve bant lazim dogrumu');
    dump('çöp poşeti bant');
    expect(cardIds(ai.prompts.last), contains('disaster_kit_ready_01'));
    expect(ai.prompts.last, contains('Evet'));
  });

  testWidgets('konu dışı sohbet ve uzun hafıza', (tester) async {
    await pump(tester);
    await say(tester, 'nükleer serpinti olursa ne yapmalıyım');
    for (var i = 1; i <= 5; i++) {
      await say(tester, 'bana uzay hakkında bir bilgi daha söyle $i');
    }
    final p = ai.prompts.last;
    // 12 turluk pencere: ilk konu hâlâ geçmişte.
    expect(history(p), contains('nükleer serpinti'));
    expect(p, contains('Hayatta kalma dışı konularda da sohbet'));
    // Konu dışı cevap "kaynak doğrulaması yok" damgası taşımaz.
    expect(find.textContaining('KAYNAK DOĞRULAMASI'), findsNothing);
  });

  testWidgets('hazırlık, sonra "sigorta demedim": sigorta bağlamdan çıkar',
      (tester) async {
    await pump(tester);
    await say(tester, 'hazırlık yapmak istiyorum');
    await say(tester, 'sigorta demedim');
    final p = ai.prompts.last;
    expect(p.toLowerCase().contains('sigorta ve afet sonrası belge'), isFalse);
  });

  testWidgets('aynı cevap tekrar gelirse bir kez yeniden üretilir',
      (tester) async {
    await pump(tester);
    ai.fixed = 'İstanbul için hava durumunu kontrol ediyorum.';
    await say(tester, 'hava durumunu öğrenmek istiyorum');
    expect(ai.prompts, hasLength(1));
    await say(tester, 'hava nasıl olacak');
    expect(ai.prompts, hasLength(3));
    expect(ai.prompts.last, contains('Önceki cevabını tekrarlama'));
    // Hava durumu gündelik sohbet yolundan: internet olmadığını söyler.
    expect(ai.prompts.first, contains('internetin olmadığı'));
  });

  testWidgets('sohbette aynı soru tekrarlanmaz (evet döngüsü)', (tester) async {
    await pump(tester);
    ai.fixed = 'Bugün günlerde ne hakkında bilgi almak istiyorsun?';
    await say(tester, 'bugün günlerde ne');
    await say(tester, 'evet');
    // İkinci cevap: yeniden üretildi, yine aynı geldi: tekrar yerine öneri.
    expect(ai.prompts.last, contains('aynı soruyu tekrar sorma'));
    expect(ai.prompts.first, contains('Soruya soruyla karşılık verme'));
    expect(find.textContaining('afet çantanı', findRichText: true),
        findsWidgets);
    expect(find.textContaining('ne hakkında bilgi almak', findRichText: true),
        findsOneWidget);
  });

  testWidgets('LLM ile görüşmek istiyorum: sohbet', (tester) async {
    await pump(tester);
    await say(tester, 'llm ile görüşmek istiyorum');
    expect(ai.prompts, hasLength(1));
    expect(ai.prompts.last, contains('seninle sohbet ediyor'));
  });

  testWidgets('CERT kitabı: Türkçe soruya İngilizce özgün bölüm bağlamda',
      (tester) async {
    await pump(tester);
    await say(tester, 'yanardağ patlarsa ne yapmalıyım');
    expect(ai.prompts, hasLength(1));
    expect(ai.prompts.last, contains('CERT VOLCANO'));
    expect(ai.prompts.last, contains('FEMA'));
    // Eğitim gerektiren (DİKKAT) bölüm modele gitmez.
    await say(tester, 'çığ altında kaldım');
    expect(ai.prompts.last.contains('DİKKAT, EĞİTİMLİ'), isFalse);
  });

  // Telefon testi 2026-12-13 (2): "böyle" bulanık eşlemeyle "bayıl"a
  // düşüp ilk yardım acil kartı açıyordu; yazım hatalı konu kart
  // bulmuyordu; her balonda iki uyarı notu vardı.
  testWidgets('"böyle bir şey olduğunda hazır olmak" acil değil, model cevaplar',
      (tester) async {
    await pump(tester);
    await say(tester, 'genel olRak boyle bir sey oldugunda hazir olmak istiyorum');
    expect(ai.prompts, hasLength(1));
    expect(find.textContaining('Önce yerel acil servisi', skipOffstage: false),
        findsNothing);
  });

  testWidgets('yazım hatalı konu ("nekleer") kaynak bulur', (tester) async {
    await pump(tester);
    await say(tester, 'pekala nekleer savalsri merak ediyorum');
    expect(ai.prompts, hasLength(1));
    final p = ai.prompts.last;
    expect(cardIds(p).any((c) => c.contains('nuclear')) || p.contains('CERT NUCLEAR'),
        isTrue);
  });

  testWidgets('cevap balonunda tek uyarı notu', (tester) async {
    await pump(tester);
    await say(tester, 'deprem için hazırlık nasıl yapılır');
    expect(
        find.textContaining('Bu bilgi profesyonel yardımın yerini almaz. İmkân',
            skipOffstage: false),
        findsNothing);
  });
}
