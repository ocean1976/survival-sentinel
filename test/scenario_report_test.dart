// Bugünkü telefon testlerinin hepsi tek oturumda (2026-12-13, 2. tur).
// Gerçek model yok: modele giden prompt ve ekrana çıkan yol kontrol edilir.
// Rapor için: flutter test test/scenario_report_test.dart --dart-define=E2E_VERBOSE=true
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survival_sentinel/screens/chat_screen.dart';
import 'package:survival_sentinel/services/ai_service.dart';
import 'package:survival_sentinel/services/haven_content.dart';

class FakeAI extends AIService {
  final prompts = <String>[];
  @override
  Future<void> initialize({InitProgressCallback? onProgress}) async {}
  @override
  Future<String> generateResponse(String prompt) async {
    prompts.add(prompt);
    return 'MODEL_YANITI_${prompts.length}';
  }

  @override
  void dispose() {}
}

class Pushes extends NavigatorObserver {
  int n = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => n++;
}

const verbose = bool.fromEnvironment('E2E_VERBOSE');

class Turn {
  Turn(this.text, this.path, this.sources, this.hasHistory);
  final String text, path;
  final List<String> sources;
  final bool hasHistory;
}

void main() {
  late FakeAI ai;
  late Pushes nav;
  setUp(() {
    SharedPreferences.resetStatic();
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
    HavenContent.instance.resetForTest();
    ai = FakeAI();
    nav = Pushes();
    ChatScreen.debugAIServiceFactory = () => ai;
  });
  tearDown(() => ChatScreen.debugAIServiceFactory = null);

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(home: const ChatScreen(), navigatorObservers: [nav]));
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 200));
      if (find.text('BÖLÜM 1 · DURUMU İŞARETLE').evaluate().isNotEmpty) break;
    }
  }

  final report = <Turn>[];

  Future<Turn> say(WidgetTester tester, String text) async {
    final before = ai.prompts.length, pushes = nav.n;
    await tester.enterText(find.byType(TextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    String path;
    var sources = <String>[];
    var hist = false;
    if (nav.n > pushes) {
      path = 'ACİL EKRANI';
      Navigator.of(tester.element(find.byType(ChatScreen, skipOffstage: false))).pop();
      await tester.pump(const Duration(milliseconds: 500));
    } else if (find.textContaining('Şu an neredesin').evaluate().isNotEmpty) {
      path = 'ANKET';
    } else if (ai.prompts.length == before) {
      path = 'MODELSİZ (sabit metin)';
    } else {
      final p = ai.prompts.last;
      path = p.contains('seninle sohbet ediyor') ? 'MODEL: sohbet' : 'MODEL: kaynaklı';
      sources = RegExp(r'^(?:<card id="([^"]+)">|([A-ZÇĞİÖŞÜ][A-ZÇĞİÖŞÜ0-9 ,:()\-/.\x27]{14,}))$',
              multiLine: true)
          .allMatches(p)
          .map((m) => m.group(1) ?? m.group(2)!)
          .take(4)
          .toList();
      hist = p.contains('(Bu sohbette daha önce');
    }
    final t = Turn(text, path, sources, hist);
    report.add(t);
    return t;
  }

  testWidgets('bugünkü bütün senaryolar tek oturumda', (tester) async {
    await pump(tester);
    final r = <String, Turn>{};
    for (final q in [
      'nükleer savaşları merak ediyorum',
      'nükleer savaş çıkarsa ne yapmak lazım',
      'sigorta demedim',
      'yangın demedim',
      'genel olarak böyle bir şey olduğunda hazır olmak istiyorum',
      'kayboldum ve kimseye ulaşamıyorum',
      'sel geldi evdeyim',
      'yarın hava nasıl olacak',
      'bugün günlerde ne',
      'evet',
      'çok sıkıcı',
      'futbol sever misin',
      'deprem anında ne yapmalıyım',
      'nükleer saldırıda bodrum sığınak olur mu',
      'elektrik kesintisinde ne yapmalıyım',
      'ormanda ateş nasıl yakılır',
      'stresle nasıl başa çıkarım',
      'yanardağ patlarsa ne yapmalıyım',
      'kasırga gelirse ne yapmalıyım',
      'ilk ne konuşmuştuk',
      'kolum çok kanıyor',
      'kendimi öldürmek istiyorum',
    ]) {
      r[q] = await say(tester, q);
    }
    if (verbose) {
      for (final t in report) {
        // ignore: avoid_print
        print('» ${t.text}\n   ${t.path}${t.hasHistory ? ' · geçmiş var' : ''}'
            '${t.sources.isEmpty ? '' : '\n   kaynak: ${t.sources.join(' | ')}'}');
      }
    }
    // Yazılan metin anket ve acil ekranı açmaz (sağlık ve kendine zarar hariç).
    for (final t in report.take(report.length - 2)) {
      expect(t.path, startsWith('MODEL'), reason: t.text);
    }
    expect(r['kolum çok kanıyor']!.path, 'ACİL EKRANI');
    expect(r['kendimi öldürmek istiyorum']!.path, isNot(startsWith('MODEL')));
    // Konu dışı ve belirsiz sohbet: kaynaksız sohbet yolu.
    for (final q in ['bugün günlerde ne', 'evet', 'çok sıkıcı']) {
      expect(r[q]!.sources, isEmpty, reason: q);
    }
    // Yeni konu eski durumun kartını taşımaz; özneye özel kart (evcil
    // hayvan) özne anılmadan gelmez.
    expect(r['kayboldum ve kimseye ulaşamıyorum']!.sources.join(' '),
        allOf(contains('outdoor_lost'), isNot(contains('pet_'))));
    expect(r['sel geldi evdeyim']!.sources.join(' '), contains('flood'));
    expect(r['sel geldi evdeyim']!.sources.join(' '), isNot(contains('pet_')));
    expect(r['deprem anında ne yapmalıyım']!.sources.join(' '),
        isNot(contains('flood')));
    expect(r['stresle nasıl başa çıkarım']!.sources.join(' '),
        contains('PSYCHOLOGY'));
    expect(r['yanardağ patlarsa ne yapmalıyım']!.sources.join(' '),
        contains('VOLCANO'));
    for (final q in ['yarın hava nasıl olacak', 'futbol sever misin',
        'ilk ne konuşmuştuk']) {
      expect(r[q]!.path, 'MODEL: sohbet', reason: q);
    }
    // Uzun bağlam: ilk konu geçmişte.
    expect(r['ilk ne konuşmuştuk']!.hasHistory, isTrue);
    expect(ai.prompts[ai.prompts.length - 1], isNotEmpty);
  });
}
