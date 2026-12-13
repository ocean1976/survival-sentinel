import 'package:flutter_test/flutter_test.dart';

import 'cert_annexes_test.dart' as cert;

/// FM 3-4 NBC Protection: yalnız 4. bölümün sivile uygun nükleer korunma
/// kısımları; tıbbi, biyolojik, askerî araç ve teçhizat kısımları yok.
void main() {
  final s = cert.load();
  final fm = s.allChunks.where((c) => c.chunkId.startsWith('fm34.')).toList();

  test('bölümler onaylı ve indeksli', () {
    expect(fm.length, greaterThan(5));
    for (final c in fm) {
      expect(s.chunkApprovalProblems(c), isEmpty, reason: c.chunkId);
      expect(s.isChunkIndexed(c.chunkId), isTrue, reason: c.chunkId);
      expect(c.crossLocale, isTrue);
    }
  });

  test('çıkarılan kısımlar yok', () {
    for (final c in fm) {
      for (final bad in ['Nuclear Casualties', 'First aid', 'Armored Vehicles',
          'Tents', 'antidote', 'MOPP', 'Immunizations']) {
        expect(c.body.contains(bad), isFalse, reason: '${c.chunkId}: $bad');
      }
    }
  });

  test('Türkçe sığınak sorusu bu kaynağı modele verir', () {
    final m = s.searchChunks('nükleer saldırıda bodrum sığınak olur mu',
        lang: 'tr', forModel: true, limit: 5);
    expect(m.map((c) => c.chunkId).join(' '), contains('fm34.'));
  });
}
