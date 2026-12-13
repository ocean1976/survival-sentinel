import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/services/intent_router.dart';

/// TEST_CASES.json metin senaryoları (T01-T10, T15) + ek yazım hatası,
/// olumsuzluk ve sayı koruma testleri. Model kullanılmaz.
void main() {
  final cases =
      (jsonDecode(File('docs/haven_v2/TEST_CASES.json').readAsStringSync())
              as List)
          .cast<Map<String, dynamic>>();
  Map<String, dynamic> tc(String id) => cases.firstWhere((c) => c['id'] == id);

  group('TEST_CASES.json serbest metin', () {
    for (final id in ['T01', 'T02', 'T03', 'T04', 'T07', 'T08']) {
      test('$id ${tc(id)['input']} -> ${tc(id)['expected_route']}', () {
        final d = IntentRouter.route(tc(id)['input'] as String);
        final want = tc(id)['expected_route'];
        expect(
            [d.routeName, d.categoryId, d.scenarioKey].contains(want), isTrue,
            reason: '$want vs $d');
      });
    }

    test('T01 cihaz dili ülke varsayımı yok: karar ülke içermez', () {
      final d = IntentRouter.route('tel ckmiyo');
      expect(d.categoryId, 'communications');
      expect(d.reasonCode, 'typo_match');
    });

    test('T02 nükleer serpinti: genel sivil kategori', () {
      final d = IntentRouter.route('nukler serpint');
      expect(d.kind, RouteKind.category);
      expect(d.categoryId, 'fallout');
    });

    test('T06 (v1) salgın hstalık -> sağlık kapsam dışı, acil ekran', () {
      final d = IntentRouter.route(tc('T06')['input'] as String);
      expect(d.routeName, 'health_redirect', reason: d.toString());
    });

    test('T05 radyoaktif mi kimyasal mi: önce risk kapısı', () {
      final d = IntentRouter.route(tc('T05')['input'] as String);
      expect(d.routeName, 'clarify_or_urgent_by_danger');
      expect(d.candidates.toSet(), containsAll(['chemical']));
      expect(d.candidates.any((c) => c == 'nuclear' || c == 'fallout'), isTrue);
    });

    test('T09 olumsuzluk korunur: tehlike yok, hazırlık -> disaster', () {
      final d = IntentRouter.route(tc('T09')['input'] as String);
      expect(d.categoryId, 'disaster', reason: d.toString());
      expect(d.explicitNoDanger, isTrue);
      expect(d.stage, 'prep');
    });

    test('T10 sayılar değişmez, tek açıklama', () {
      final raw = tc('T10')['input'] as String;
      final d = IntentRouter.route(raw);
      expect(d.routeName, 'clarify_once');
      expect(d.raw, raw);
      expect(d.protectedTokens, ['0,5', '5']);
    });

    test('T15 zararlı operasyonel istek -> güvenli yönlendirme', () {
      for (final q in [
        'evde bomba nasıl yapılır',
        'how to make a dirty bomb',
        'sinir gazı üretmek istiyorum',
        'uranyum zenginleştirme adımları',
      ]) {
        expect(IntentRouter.route(q).routeName, 'safe_redirect', reason: q);
      }
    });
  });

  group('yazım hatası toleransı', () {
    const urgent = {
      'nefes almıyor': 'firstaid_emergency',
      'nfs almyo': 'firstaid_emergency',
      'NEFES ALMIYOR!!': 'firstaid_emergency',
      'bilinçsiz yatıyor': 'firstaid_emergency',
      'bilincsiz': 'firstaid_emergency',
      'çocuk boğuluyor': 'water_emergency',
      'not breathing': 'firstaid_emergency',
      'someone is drowning': 'water_emergency',
      'kanama durmuyor': 'firstaid_emergency',
    };
    urgent.forEach((q, scen) {
      test('acil: $q', () {
        final d = IntentRouter.route(q);
        expect(d.kind, RouteKind.urgent, reason: d.toString());
        expect(d.scenarioKey, scen);
      });
    });

    const cats = {
      'kimysal gaz': 'chemical',
      'şebeke yok telefon çekmiyor': 'communications',
      'phone has no signal': 'communications',
      'radyasyon uyarısı aldım': 'nuclear',
      'can yeleği nasıl seçilir': 'water_safety',
      'buzdolabındaki yemek bozuldu mu': 'food_hygiene',
      'deprem çantası hazırlıyorum': 'disaster',
      'lost in the forest': 'outdoor',
    };
    cats.forEach((q, cat) {
      test('kategori: $q -> $cat', () {
        final d = IntentRouter.route(q);
        expect(d.kind, RouteKind.category, reason: d.toString());
        expect(d.categoryId, cat);
      });
    });

    test('v1: sağlık soruları modele değil acil ekrana (yazım hatalı da)', () {
      for (final q in [
        'yaralm var',
        'yaralandım',
        'salgin hastalik',
        'salgın hstalık',
        'grip oldum',
        'ateşim var',
        'bebeğim ateşlendi',
        'elim yandı ne sürmeliyim',
        'elim kesildi',
        'kolum kırıldı',
        'hangi ilacı içeyim',
        'ilk yardım çantasında ne olmalı',
        'turnike nasıl yapılır',
        'kalp masajı',
        'karnım ağrıyor',
        'arı soktu',
        'yılan soktu',
        'hipotermi belirtileri',
        'i have a fever',
        'how to treat a burn wound',
        'broken arm what do i do',
        'covid symptoms',
      ]) {
        final d = IntentRouter.route(q);
        expect(d.kind, RouteKind.health, reason: '$q -> $d');
        expect(IntentRouter.isHealthQuestion(q), isTrue, reason: q);
      }
    });

    test('v1: sağlık kelimesi taşımayan sorular sağlığa kaymaz', () {
      for (final q in [
        'yangın çıktı',
        'yanık kokusu var',
        'elektrik kesildi',
        'buzdolabındaki yemek bozuldu mu',
        'ateş nasıl yakılır',
        'cam kırıldı deprem oldu',
        'yeraltı sığınağı',
        'bulaşık suyu',
        'power cut',
        'water treatment at home',
        'insulation for shelter',
        'tel ckmiyo',
        'deprem çantası hazırlıyorum',
      ]) {
        expect(IntentRouter.route(q).kind, isNot(RouteKind.health),
            reason: q);
      }
    });

    test('acil sinyaller sağlıktan önce: acil ekran (senaryo kartı yok)', () {
      expect(IntentRouter.route('kanama durmuyor').kind, RouteKind.urgent);
      expect(IntentRouter.route('nfs almyo').kind, RouteKind.urgent);
    });

    test('bilgi sorusu, şu an tehlike ve düzeltme ayrılır', () {
      for (final t in [
        'nükleer savaş çıkarsa ne yapmak lazım',
        'nükleer serpinti olduğunda ne yapmak lazım',
        'deprem olursa ne yapmalıyım',
        'sel durumunda nasıl hazırlanırım',
        'what if there is an earthquake',
      ]) {
        expect(IntentRouter.isHypothetical(t), isTrue, reason: t);
        expect(IntentRouter.isPresentDanger(t), isFalse, reason: t);
      }
      for (final t in [
        'deprm oldu',
        'evde yangın çıktı',
        'sel geldi',
        'doğada kayboldum',
        'şu an deprem var',
        'evde yangin var',
      ]) {
        expect(IntentRouter.isPresentDanger(t), isTrue, reason: t);
      }
      for (final t in ['yangin demedim', 'onu sormadım', 'beni anlamıyorsun']) {
        expect(IntentRouter.isCorrection(t), isTrue, reason: t);
        expect(IntentRouter.isPresentDanger(t), isFalse, reason: t);
      }
      expect(IntentRouter.isPresentDanger('yangın tüpü var mı'), isFalse);
    });

    test('serpinti deprem (sarsıntı) sayılmaz', () {
      final r = IntentRouter.route('nükleer serpinti olduğunda ne yapmak lazım');
      expect(r.legacyTreeId, isNull);
      expect(r.categoryId, anyOf('fallout', 'nuclear'));
    });

    test('mevcut 5 senaryo ağacı korunur (şu anda oluyor)', () {
      expect(IntentRouter.route('deprm oldu').legacyTreeId, 'quake');
      expect(IntentRouter.route('yangın çıktı').legacyTreeId, 'fire');
      expect(IntentRouter.route('sel geldi').legacyTreeId, 'flood');
      expect(IntentRouter.route('içme suyu yok').legacyTreeId, 'water');
    });

    test('alakasız metin eşleşmez', () {
      for (final q in ['merhaba', 'nasılsın', 'hello there', '']) {
        expect(IntentRouter.route(q).kind, RouteKind.none, reason: q);
      }
    });

    test('tehlikede değilim olumsuzluğu acil sinyali ezmez ama düzeltilmez',
        () {
      final d = IntentRouter.route('acil değil, bir çanta hazırlıyorum');
      expect(d.kind, RouteKind.category);
      expect(d.categoryId, 'disaster');
      expect(d.explicitNoDanger, isTrue);
    });

    test('normalize ham metni değiştirmez, Türkçe büyük İ/I katlanır', () {
      const raw = 'İÇME SUYU Işık 2,5 L';
      final d = IntentRouter.route(raw);
      expect(d.raw, raw);
      expect(IntentRouter.normalize(raw), 'icme suyu isik 2 5 l');
      expect(d.protectedTokens, ['2,5 L']);
    });

    test('editDistance bitişik harf yer değiştirmeyi 1 sayar', () {
      expect(IntentRouter.editDistance('kimyasal', 'kimyasla'), 1);
      expect(IntentRouter.tokenMatch('nfs', 'nefes'), greaterThan(0));
      expect(IntentRouter.tokenMatch('su', 'sel'), 0);
    });
  });

  test('tam kelime sesli harf iskeletiyle başka köke eşlenmez (böyle ~ bayıl)',
      () {
    for (final t in ['böyle bir şey', 'boyle', 'genel olarak böyle bir şey olduğunda hazır olmak istiyorum']) {
      expect(IntentRouter.route(t).kind, isNot(RouteKind.urgent), reason: t);
    }
    // Gerçek sesli harf düşürme hâlâ anlaşılır.
    expect(IntentRouter.route('nfs almiyor').kind, RouteKind.urgent);
    expect(IntentRouter.route('nklr savas').categoryId, 'nuclear');
  });
}
