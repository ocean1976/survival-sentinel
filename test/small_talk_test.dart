import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/models/parsed_response.dart';
import 'package:survival_sentinel/services/small_talk.dart';
import 'package:survival_sentinel/utils/prompt_builder.dart';

void main() {
  group('SmallTalk', () {
    for (final t in [
      'merhaba',
      'mdrhaba',
      'Merhaba!',
      'selam nasılsın',
      'slm',
      'günaydın',
      'teşekkürler',
      'sağol',
      'sen kimsin',
      'ne yapabilirsin',
      'hello',
      'thanks',
      'tamam',
    ]) {
      test('sohbet: "$t"', () => expect(SmallTalk.isSmallTalk(t), isTrue));
    }
    for (final t in [
      'merhaba yangın var',
      'deprem oldu',
      'su nasıl arıtılır',
      'kayboldum',
      'nefes alamıyorum',
      'merhaba kanamam var',
      'evet',
      '',
      'ne',
    ]) {
      test('sohbet değil: "$t"',
          () => expect(SmallTalk.isSmallTalk(t), isFalse));
    }
  });

  test('buildChat acil formatı istemez', () {
    final p = PromptBuilder.buildChat(userMessage: 'merhaba');
    expect(p.contains('FORMAT:'), isFalse);
    expect(p.endsWith('merhaba'), isTrue);
  });

  test('parser ham ** işaretlerini ve içeriksiz adımları atar', () {
    final r = ParsedResponse.parse(
        '📋 ADIMLAR:\n1. 🧘\n2. **Durumu Değerlendir:** Etrafına bak.\n* **Öncelik Belirle:** Su mu?');
    final steps = r.blocks.whereType<ProtocolBlock>().single.steps;
    expect(steps, ['Durumu Değerlendir: Etrafına bak.', 'Öncelik Belirle: Su mu?']);
  });

  test('düz sohbet yanıtı acil blok üretmez', () {
    final r = ParsedResponse.parse('Merhaba! Buradayım, nasıl yardımcı olabilirim?');
    expect(r.blocks.whereType<UrgentBlock>(), isEmpty);
    expect(r.blocks.whereType<ProtocolBlock>(), isEmpty);
  });

  test('"LLM ile görüşmek istiyorum" sohbettir', () {
    expect(SmallTalk.isSmallTalk('llm ile görüşmek istiyorum'), isTrue);
    expect(SmallTalk.isSmallTalk('yapay zeka ile konuşmak istiyorum'), isTrue);
    expect(SmallTalk.isSmallTalk('I want to talk to the AI'), isTrue);
    expect(SmallTalk.isSmallTalk('arama kurtarma ile konuşamıyorum'), isFalse);
  });
}
