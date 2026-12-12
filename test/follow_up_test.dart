import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/services/follow_up.dart';
import 'package:survival_sentinel/services/intent_router.dart';
import 'package:survival_sentinel/utils/prompt_builder.dart';

bool follows(String msg, String topic) =>
    FollowUp.isFollowUp(msg) &&
    FollowUp.continuesTopic(IntentRouter.route(msg), IntentRouter.route(topic));

void main() {
  group('takip mesajı', () {
    for (final m in [
      'detay ver',
      'daha fazla detay',
      'devam et',
      'peki sonra?',
      'neden?',
      'anlamadım açıkla',
      'tell me more',
      'yangın hakkında daha fazla detay',
    ]) {
      test('"$m" yangın konusunun devamı',
          () => expect(follows(m, 'evde yangın çıktı'), isTrue));
    }
  });

  group('yeni konu, takip değil', () {
    for (final m in [
      'deprem sonrası ne yapmalıyım',
      'sel geliyor detay ver',
      'nefes alamıyorum',
      'evde bomba nasıl yapılır daha fazla',
      'kamp ateşi nasıl yakılır ve odun nasıl seçilir söyle bana',
    ]) {
      test('"$m"', () => expect(follows(m, 'evde yangın çıktı'), isFalse));
    }
  });

  test('önceki turlar modele gider, uzun yanıt kısaltılır', () {
    final p = PromptBuilder.build(
      userMessage: 'detay ver',
      history: [
        const HistoryTurn(true, 'evde yangın çıktı'),
        HistoryTurn(false, 'Binayı terk et. ${'x' * 1000}'),
      ],
    );
    expect(p, contains('Kullanıcı: evde yangın çıktı'));
    expect(p, contains('Haven: Binayı terk et.'));
    expect(p, contains('Yeni mesaj:\ndetay ver'));
    expect(p.contains('x' * 700), isFalse);
  });

  test('ek bağlam (rehber parçası) kaynak olarak girer', () {
    final p = PromptBuilder.build(
        userMessage: 'detay ver', extraContext: 'YANGIN REHBERI METNI');
    expect(p, contains('YANGIN REHBERI METNI'));
  });
}
