import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/models/content_card.dart';
import 'package:survival_sentinel/models/guide_chunk.dart';
import 'package:survival_sentinel/services/clarifier.dart';

void main() {
  void expectTopic(String t, String? id, {bool? typo}) => test('"$t" -> $id', () {
        final m = Clarifier.match(t);
        expect(m?.$1.id, id);
        if (typo != null) expect(m!.$2, typo);
      });

  expectTopic('su', 'water', typo: false);
  expectTopic('Su', 'water', typo: false);
  expectTopic('içme suyu', 'water', typo: false);
  expectTopic('nkler', 'nuclear', typo: true);
  expectTopic('nükleer', 'nuclear', typo: false);
  expectTopic('elektrk', 'power', typo: true);
  expectTopic('ateş', 'fire', typo: false);
  expectTopic('yemek', 'food', typo: false);
  expectTopic('merhaba', null);
  expectTopic('su nasıl temizlenir', null);

  test('seçenek tam soruya dönüşür (TR / EN)', () {
    final node = Clarifier.nodeFor(Clarifier.topics.first, typo: false);
    final key = node.options.first.answerKey!;
    expect(Clarifier.questionFromKey(key, 'tr'), 'İçme suyu nasıl bulurum?');
    expect(Clarifier.questionFromKey(key, 'en'), 'How do I find drinking water?');
    expect(node.question('tr'), 'Su ile ilgili ne lazım?');
  });

  test('yazım hatalı eşleşmede "mi demek istedin" sorusu', () {
    final m = Clarifier.match('nkler')!;
    expect(Clarifier.nodeFor(m.$1, typo: m.$2).question('tr'),
        contains('mi demek istedin'));
  });

  test('rehber metnindeki "?." düzelir', () {
    const c = GuideChunk(
      chunkId: 'x',
      canonicalId: 'x',
      sectionId: 's',
      category: 'water',
      locale: 'tr',
      title: 'Güvenli su',
      body: 'Hangi faaliyetler güvenli su gerektirir?. İçme suyu.',
      scenarioKeys: [],
      cardIds: [],
      stages: [],
      sourceId: 'X',
      reviewState: ReviewState.draft,
      publicationAllowed: false,
      clinicalReviewRequired: false,
    );
    final d = c.display('tr');
    expect(d, contains('gerektirir? İçme'));
    expect(d.contains('?.'), isFalse);
  });
}
