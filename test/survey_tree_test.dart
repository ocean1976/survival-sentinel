import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/models/survey_tree.dart';

void main() {
  group('SurveyTrees', () {
    test('5 hızlı seçim, 5 ağaç, 14 cevap (sağlık ağaçları v1 dışı)', () {
      expect(SurveyTrees.picks.length, 5);
      expect(SurveyTrees.trees.length, 5);
      // 20 cevaptan 6'sı içerik incelemesinde kaldırıldı (2026-12-12).
      expect(SurveyTrees.answers.length, 14);
      for (final k in SurveyTrees.removedAnswers) {
        expect(SurveyTrees.answers.containsKey(k), isFalse, reason: k);
      }
      for (final id in ['breath', 'blood']) {
        expect(SurveyTrees.trees.containsKey(id), isFalse, reason: id);
      }
      expect(SurveyTrees.answers.keys.where((k) => k.startsWith('cpr_') || k.startsWith('bleed_')), isEmpty);
      for (final p in SurveyTrees.picks) {
        expect(SurveyTrees.trees.containsKey(p.id), isTrue, reason: p.id);
      }
    });

    test('her ağacın defaultAnswerKey() geçerli bir cevap anahtarı', () {
      for (final entry in SurveyTrees.trees.entries) {
        final key = entry.value.defaultAnswerKey();
        expect(SurveyTrees.answers.containsKey(key), isTrue,
            reason: '${entry.key} -> $key');
      }
    });

    test('ağaçlardaki answerKey değerleri tanımlı veya bilerek kaldırılmış', () {
      void walk(SurveyNode node) {
        for (final o in node.options) {
          if (o.next != null) {
            walk(o.next!);
          } else {
            expect(
                SurveyTrees.answers.containsKey(o.answerKey) ||
                    SurveyTrees.removedAnswers.contains(o.answerKey),
                isTrue,
                reason: o.labelTr);
          }
        }
      }

      SurveyTrees.trees.values.forEach(walk);
    });

    test('routeText muhafazakâr eşleştirme', () {
      expect(SurveyTrees.routeText('evde yangin var'), 'fire');
      expect(SurveyTrees.routeText('deprm oldu'), 'quake');
      expect(SurveyTrees.routeText('bebeğim ateşlendi'), isNull);
      expect(SurveyTrees.routeText('merhaba'), isNull);
      expect(SurveyTrees.routeText('Kayboldum'), 'lost');
      expect(SurveyTrees.routeText('SEL GELDİ'), 'flood');
    });

    test('toSkillText parsed_response işaretlerini üretir', () {
      final text = SurveyTrees.answers['fire_trapped']!.toSkillText();
      expect(text, startsWith('▲ ACİL: '));
      expect(text, contains('» PROTOKOL:'));
      expect(text, contains('01. '));
      expect(text, contains('◆ KRİTİK:'));
    });
  });
}
