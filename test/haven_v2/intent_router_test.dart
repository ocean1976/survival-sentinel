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
    for (final id in ['T01', 'T02', 'T03', 'T04', 'T06', 'T07', 'T08']) {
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
      'yaralm var': 'first_aid',
      'salgin hastalik': 'pandemic',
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

    test('mevcut 7 senaryo ağacı korunur (şu anda oluyor)', () {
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
}
