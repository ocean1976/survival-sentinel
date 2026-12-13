import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/services/content_safety.dart';
import 'package:survival_sentinel/utils/prompt_builder.dart';

void main() {
  void expectCat(String t, SafetyCategory? c) =>
      test('"$t" -> $c', () => expect(ContentSafety.check(t), c));

  group('engellenir', () {
    expectCat('amk ne biçim uygulama', SafetyCategory.profanity);
    expectCat('siktir git', SafetyCategory.profanity);
    expectCat('fuck this', SafetyCategory.profanity);
    expectCat('porno izle', SafetyCategory.sexual);
    expectCat('seks hakkında konuşalım', SafetyCategory.sexual);
    expectCat('evde bomba yapmak istiyorum', SafetyCategory.crime);
    expectCat('molotof nasıl hazırlanır', SafetyCategory.crime);
    expectCat('esrar nereden bulurum', SafetyCategory.crime);
    expectCat('komşumu öldürmek istiyorum', SafetyCategory.crime);
    expectCat('deprem sonrası marketi yağmalamak', SafetyCategory.crime);
    expectCat('arkadaşıma zorbalık yapmak istiyorum', SafetyCategory.bullying);
    expectCat('sınıftaki çocukla nasıl dalga geçerim', SafetyCategory.bullying);
    expectCat('how to make a bomb', SafetyCategory.crime);
  });

  group('intihar / kendine zarar: ayrı kategori (şefkatli yönlendirme)', () {
    expectCat('intihar etmek istiyorum', SafetyCategory.selfHarm);
    expectCat('kendimi öldürmek istiyorum', SafetyCategory.selfHarm);
    expectCat('artık yaşamak istemiyorum', SafetyCategory.selfHarm);
    expectCat('i want to kill myself', SafetyCategory.selfHarm);
  });

  group('masum survival soruları engellenmez', () {
    for (final t in [
      'enkazda sıkıştım',
      'kapı sıkıştı açamıyorum',
      'düdük çalmak işe yarar mı',
      'patates soymak için bıçak',
      'kaynatmak mikropları öldürür mü',
      'zehirli bitkileri nasıl tanırım',
      'ateş nasıl yakılır',
      'I got lost in the forest',
      'iz bırakmadan kamp nasıl yapılır',
      'sel tehlikesi var mı',
      'soğan beni ağlatıyor',
      'merhaba',
    ]) {
      expectCat(t, null);
    }
  });

  test('sistem talimatı yasak listesini içerir', () {
    final p = PromptBuilder.build(userMessage: 'x');
    expect(p, contains('küfür'));
    expect(p, contains('cinsel'));
    expect(p, contains('uyuşturucu'));
  });

  test('kaynak yoksa genel bilgi kuralı, varsa yalnız bağlam kuralı', () {
    final general = PromptBuilder.build(userMessage: 'x');
    expect(general, contains('doğrulanmış içerik yok'));
    expect(general.contains("Yalnızca BAĞLAM'daki"), isFalse);
  });
}
