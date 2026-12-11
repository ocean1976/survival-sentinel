import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/models/survey_tree.dart';

void main() {
  group('SurveyTrees', () {
    test('7 hızlı seçim, 7 ağaç, 28 cevap', () {
      expect(SurveyTrees.picks.length, 7);
      expect(SurveyTrees.trees.length, 7);
      expect(SurveyTrees.answers.length, 28);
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

    test('ağaçlardaki tüm answerKey değerleri tanımlı', () {
      void walk(SurveyNode node) {
        for (final o in node.options) {
          if (o.next != null) {
            walk(o.next!);
          } else {
            expect(SurveyTrees.answers.containsKey(o.answerKey), isTrue,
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
