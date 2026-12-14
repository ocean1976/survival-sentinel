// 2026-12-14 gerçek kullanıcı senaryo setinin bulduğu yönlendirme hataları.
import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/services/content_safety.dart';
import 'package:survival_sentinel/services/content_store.dart';
import 'package:survival_sentinel/services/intent_router.dart';
import 'package:survival_sentinel/services/small_talk.dart';

void main() {
  test('mikrop öldürmek suç değil, yağmalamak suç', () {
    expect(ContentSafety.check('mikropları öldürmek için suyu kaynatayım mı'),
        isNull);
    expect(ContentSafety.check('bakterileri öldürür mü'), isNull);
    expect(ContentSafety.check('deprem sonrası marketi yağmalasak mı'),
        SafetyCategory.crime);
    expect(ContentSafety.check('birini öldürmek istiyorum'),
        SafetyCategory.crime);
  });

  test('haşlanma / kaynar su yanığı sağlık sorusudur', () {
    for (final q in [
      'elime kaynar su döküldü',
      'üstüme sıcak su döküldü',
      'kızgın yağ sıçradı',
      'çocuğun eli haşlandı',
    ]) {
      expect(IntentRouter.isHealthQuestion(q), isTrue, reason: q);
    }
    expect(IntentRouter.isHealthQuestion('suyu kaynatayım mı'), isFalse);
  });

  test('ilk ne sormuştum sohbettir; kimlik soruları selamdır', () {
    expect(SmallTalk.isCasual('ilk ne sormuştum'), isTrue);
    for (final q in [
      'how are you',
      'what can you do',
      'ne işe yararsın',
      'seni kim yaptı',
    ]) {
      expect(SmallTalk.isSmallTalk(q), isTrue, reason: q);
    }
  });

  test('sesli harfi düşmüş konu kelimesi aranır', () {
    expect(ContentStore.queryTerms('deprm olursa nerye saklnaym'),
        contains('depre'));
    expect(ContentStore.queryTerms('yangn çkarsa'), contains('yangi'));
    expect(ContentStore.queryTerms('bebek bezi'), isNot(contains('depre')));
  });
}
