import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:survival_sentinel/utils/prompt_builder.dart';
import 'package:survival_sentinel/widgets/typing_text.dart';

void main() {
  tearDown(() => TypingText.debugInstant = null);

  testWidgets('daktilo sabit hızla yazar, dokununca tamamlanır',
      (tester) async {
    TypingText.debugInstant = false;
    var done = false;
    const text = 'Sakin ol. Önce güvenli bir yere geç ve etrafına bak.';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TypingText(
          text: text,
          style: const TextStyle(fontSize: 14),
          cursorColor: Colors.black,
          onComplete: () => done = true,
        ),
      ),
    ));
    String shown() => tester.widget<Text>(find.byType(Text)).textSpan!
        .toPlainText()
        .replaceAll('█', '')
        .trim();
    await tester.pump(const Duration(milliseconds: 300));
    // 30 ms/karakter: 300 ms'de ~10 karakter, metnin tamamı değil.
    expect(shown().length, inInclusiveRange(5, 15));
    expect(done, isFalse);
    await tester.tap(find.byType(TypingText));
    await tester.pump();
    expect(shown(), text);
    expect(done, isTrue);
  });

  test('prompt: bilgi sorusu, hafıza ve düzeltme kuralları', () {
    final p = PromptBuilder.build(
        userMessage: 'yangın demedim',
        extraContext: '<card id="x">adım</card>',
        history: const [HistoryTurn(true, 'nükleer serpinti olursa?')]);
    expect(p, contains('İlk cümlen sorunun cevabı olsun'));
    expect(p, contains('Durumunuzu anlıyorum'));  // yasak kalıp listesinde
    expect(p, contains('aynı öneriyi tekrarlama'));
    expect(p, contains('kısaca özür dile'));
    expect(p, contains('onaylı kaynaklara dayan'));
    expect(p, contains('nükleer serpinti olursa?'));
    final chat = PromptBuilder.buildChat(
        userMessage: 'sağol',
        history: const [HistoryTurn(true, 'deprem çantası')]);
    expect(chat, contains('Kullanıcı: deprem çantası'));
  });
}
