import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'cert_annexes_test.dart' as cert;

/// ABD Ordusu ATP 3-50.21 Survival (2018): özgün İngilizce metin; tıbbi
/// bölüm, askerî kurtarma, yenebilir bitki, silah ve kimyasal
/// doz çıkarılmış. Türkçe kullanıcıya model bağlamı olarak gider.
void main() {
  final s = cert.load();
  final atp = s.allChunks.where((c) => c.chunkId.startsWith('atp.')).toList();

  test('bölümler onaylı, indeksli, reddedilen yok', () {
    expect(s.rejected.where((r) => r.toString().startsWith('atp.')), isEmpty);
    expect(atp.length, greaterThan(100));
    for (final c in atp) {
      expect(s.chunkApprovalProblems(c), isEmpty, reason: c.chunkId);
      expect(s.isChunkIndexed(c.chunkId), isTrue, reason: c.chunkId);
      expect(c.crossLocale, isTrue);
    }
  });

  test('çıkarılan kısımlar metinde yok', () {
    for (final c in atp) {
      for (final bad in [
        'tincture of iodine',
        'drops of chlorine bleach',
        'Giardia',
        'PLANT EDIBILITY TESTING',
        'EDGED WEAPONS',
        'rotenone',
        'Debridement',
        'suicide',
        'PERSONNEL RECOVERY',
      ]) {
        expect(c.body.contains(bad), isFalse, reason: '${c.chunkId}: $bad');
      }
    }
    final rec = jsonDecode(
            File('docs/haven_v2/review/atp_3_50_21_2026-12-13.json')
                .readAsStringSync()) as Map<String, dynamic>;
    expect((rec['dropped'] as List).length, 6);
  });

  test('Türkçe soru doğru bölümü bulur; riskli bölüm modele gitmez', () {
    List<String> ids(String q) => s
        .searchChunks(q, lang: 'tr', forModel: true, limit: 3)
        .map((c) => c.chunkId)
        .toList();
    expect(ids('ormanda ateş nasıl yakılır').join(' '), contains('atp.fire'));
    expect(ids('kuzeyi nasıl bulurum').join(' '),
        contains('atp.movement_and_navigation'));
    expect(ids('ip ile düğüm nasıl atılır').join(' '), contains('atp.knots'));
    for (final q in ['tuzak nasıl kurulur', 'nehirden nasıl geçerim']) {
      final m = s.searchChunks(q, lang: 'tr', forModel: true, limit: 5);
      expect(m.where((c) => c.trainedOnly), isEmpty, reason: q);
    }
    for (final c in atp.where((c) => c.trainedOnly)) {
      expect(c.title, startsWith('DİKKAT'));
    }
  });

  test('hayatta kalma psikolojisi uyarıyla modele gider', () {
    final psy = atp.where((c) => c.chunkId.contains('psychology')).toList();
    expect(psy, isNotEmpty);
    for (final c in psy) {
      expect(c.title, startsWith('UYARI, psikolojik destek yerine geçmez'));
      expect(c.trainedOnly, isFalse);
      expect(c.body.toLowerCase().contains('suicide'), isFalse);
    }
    for (final q in ['stresle nasıl başa çıkarım', 'panik oldum korkuyorum']) {
      final m = s.searchChunks(q, lang: 'tr', forModel: true, limit: 3);
      expect(m.map((c) => c.chunkId).join(' '), contains('psychology'),
          reason: q);
    }
  });
}
