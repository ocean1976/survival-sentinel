import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/services/content_store.dart';

/// CERT Hazard Annexes (FEMA 2019): özgün İngilizce metin, tıbbi kısımlar
/// çıkarılmış; Türkçe kullanıcıya model bağlamı olarak verilir.
ContentStore load() {
  final s = ContentStore(gate: ContentGate.production);
  s.loadSources(File('assets/haven/sources.csv').readAsStringSync());
  s.loadCardsJson(File('assets/haven/cards.json').readAsStringSync());
  s.loadChunksJson(File('assets/haven/rag_chunks.json').readAsStringSync());
  s.rebuildIndex();
  return s;
}

void main() {
  final cert =
      load().allChunks.where((c) => c.chunkId.startsWith('cert.')).toList();

  test('13 afetin bölümleri onaylı ve indeksli', () {
    final s = load();
    expect(s.rejected.where((r) => r.toString().contains('cert.')).map((r) => r.toString()),
        isEmpty);
    expect(cert.length, greaterThan(90));
    final annexes = cert.map((c) => c.chunkId.split('.')[1]).toSet();
    expect(annexes, hasLength(13));
    for (final c in cert) {
      expect(s.chunkApprovalProblems(c), isEmpty, reason: c.chunkId);
      expect(s.isChunkIndexed(c.chunkId), isTrue, reason: c.chunkId);
      expect(c.crossLocale, isTrue);
      expect(c.locale, 'en');
    }
  });

  test('tıbbi müdahale blokları çıkarılmış', () {
    for (final c in cert) {
      for (final bad in [
        'Heat stroke: Heat stroke',
        'Heat cramps:',
        'Frostbite: Frostbite',
        'recovery position',
        'Treatment for suffocation',
        'Table 3: Abbreviated',
      ]) {
        expect(c.body.contains(bad), isFalse, reason: '${c.chunkId}: $bad');
      }
    }
    final rec = jsonDecode(File('docs/haven_v2/review/cert_annexes_2026-12-13.json')
        .readAsStringSync()) as Map<String, dynamic>;
    expect((rec['cuts'] as List), isNotEmpty);
  });

  test('Türkçe soru, model için İngilizce özgün bölümü bulur', () {
    final s = load();
    final m = s.searchChunks('yanardağ patlarsa ne yapmalıyım',
        lang: 'tr', forModel: true);
    expect(m.map((c) => c.chunkId).join(' '), contains('cert.volcano'));
    // Kullanıcıya doğrudan gösterilecek liste kendi dilinde kalır.
    final shown = s.searchChunks('yanardağ patlarsa ne yapmalıyım', lang: 'tr');
    expect(shown.where((c) => c.chunkId.startsWith('cert.')), isEmpty);
    final quake = s.searchChunks('deprem sonrası binaya girmeli miyim',
        lang: 'tr', forModel: true, limit: 4);
    expect(quake.map((c) => c.chunkId).join(' '), contains('cert.'));
  });

  test('eğitim gerektiren bölüm DİKKAT etiketli, modele gitmez', () {
    final s = load();
    final trained = cert.where((c) => c.trainedOnly).toList();
    expect(trained, isNotEmpty);
    for (final c in trained) {
      expect(c.title, startsWith('DİKKAT'));
    }
    final m = s.searchChunks('avalanche buried beacon what do I do',
        lang: 'en', forModel: true, limit: 5);
    expect(m.where((c) => c.trainedOnly), isEmpty);
    final shown = s.searchChunks('avalanche buried beacon what do I do',
        lang: 'en', limit: 5);
    expect(shown.where((c) => c.trainedOnly), isNotEmpty);
  });
}
