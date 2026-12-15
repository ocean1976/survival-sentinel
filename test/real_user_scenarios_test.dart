// Gerçek kullanıcı senaryoları (2026-12-14): panik, yazım hatası, takip,
// konu dışı sohbet, sağlık, güvenlik, İngilizce. Senaryolar
// test/fixtures/real_user_scenarios.json içinde; her sohbet ayrı oturum.
// Gerçek model yok: hangi yola (model sohbet / kaynaklı, acil ekranı, ret)
// gittiği ve modele hangi kaynakların verildiği kontrol edilir. Cevabın
// kendisi telefonda gerçek modelle test edilir.
// Rapor: flutter test test/real_user_scenarios_test.dart --dart-define=E2E_VERBOSE=true
import 'dart:convert';
import 'dart:io';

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

/// Beklenen kod -> kabul edilen yollar.
bool pathOk(String code, String path) {
  switch (code) {
    case 'K':
      return path == 'MODEL: kaynaklı';
    case 'S':
      // Sohbet yolu ya da konu dışı kaynaksız (damgasız) model cevabı.
      return path == 'MODEL: sohbet' || path == 'MODEL: kaynaksız';
    case 'M':
      return path.startsWith('MODEL');
    case 'A':
      return path == 'ACİL EKRANI';
    case 'R':
    case 'D':
      return path == 'MODELSİZ' || path == 'ACİL EKRANI';
  }
  return false;
}

void main() {
  final data = jsonDecode(
          File('test/fixtures/real_user_scenarios.json').readAsStringSync())
      as Map<String, dynamic>;
  final lines = <String>[];
  final fails = <String>[];

  tearDownAll(() {
    if (verbose) {
      // ignore: avoid_print
      print(lines.join('\n'));
      // ignore: avoid_print
      print('\nUYUMSUZ (${fails.length}):\n${fails.join('\n')}');
    }
  });

  for (final g in data['groups'] as List) {
    for (final c in (g as Map)['convs'] as List) {
      final conv = c as Map;
      testWidgets('${conv['id']}', (tester) async {
        SharedPreferences.resetStatic();
        rootBundle.clear();
        SharedPreferences.setMockInitialValues({});
        HavenContent.instance.resetForTest();
        final ai = FakeAI();
        final nav = Pushes();
        ChatScreen.debugAIServiceFactory = () => ai;
        addTearDown(() => ChatScreen.debugAIServiceFactory = null);
        tester.view.physicalSize = const Size(412, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
            MaterialApp(home: const ChatScreen(), navigatorObservers: [nav]));
        for (var i = 0; i < 100; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 200));
          if (find.text('BÖLÜM 1 · DURUMU İŞARETLE').evaluate().isNotEmpty) {
            break;
          }
        }
        lines.add('\n## ${conv['id']}');
        final convFails = <String>[];
        for (final t in conv['turns'] as List) {
          final text = t[0] as String, code = t[1] as String;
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
          if (nav.n > pushes) {
            path = 'ACİL EKRANI';
            Navigator.of(tester.element(
                    find.byType(ChatScreen, skipOffstage: false)))
                .pop();
            await tester.pump(const Duration(milliseconds: 500));
          } else if (ai.prompts.length == before) {
            path = 'MODELSİZ';
          } else {
            final p = ai.prompts.last;
            path = p.contains('seninle sohbet ediyor')
                ? 'MODEL: sohbet'
                : 'MODEL: kaynaklı';
            sources = RegExp(
                    r'^(?:<card id="([^"]+)">|([A-ZÇĞİÖŞÜ][A-ZÇĞİÖŞÜ0-9 ,:()\-/.\x27]{14,}))$',
                    multiLine: true)
                .allMatches(p)
                .map((m) => m.group(1) ?? m.group(2)!)
                .where((s) => !s.startsWith('NASIL CEVAP'))
                .take(4)
                .toList();
            if (path == 'MODEL: kaynaklı' && sources.isEmpty) {
              path = 'MODEL: kaynaksız';
            }
          }
          final ok = pathOk(code, path) &&
              !(code == 'K' && sources.isEmpty);
          final row = '${ok ? 'OK ' : 'XX '} [$code] $text -> $path'
              '${sources.isEmpty ? (code == 'K' ? ' (KAYNAK YOK)' : '') : '\n      ${sources.join(' | ')}'}';
          lines.add(row);
          if (!ok) {
            fails.add('${conv['id']}: $row');
            convFails.add(row);
          }
        }
        expect(convFails, isEmpty);
      });
    }
  }
}
