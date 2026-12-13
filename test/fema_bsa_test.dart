import 'package:flutter_test/flutter_test.dart';

import 'cert_annexes_test.dart' as cert;

/// FEMA P-2064 (Are You Ready?) ve 1911 İzci El Kitabı'ndan alınan kısımlar.
void main() {
  final s = cert.load();
  List<dynamic> ids(String prefix) =>
      s.allChunks.where((c) => c.chunkId.startsWith(prefix)).toList();

  test('bölümler onaylı ve indeksli, reddedilen yok', () {
    expect(ids('fema2064.').length, greaterThan(25));
    expect(ids('bsa1911.').length, 2);
    expect(
        s.rejected.where((r) =>
            r.toString().contains('fema2064.') || r.toString().contains('bsa1911.')),
        isEmpty);
    for (final c in [...ids('fema2064.'), ...ids('bsa1911.')]) {
      expect(s.chunkApprovalProblems(c), isEmpty, reason: c.chunkId);
      expect(s.isChunkIndexed(c.chunkId), isTrue, reason: c.chunkId);
    }
  });

  test('sağlık, sigorta ve eski dil yok', () {
    for (final c in [...ids('fema2064.'), ...ids('bsa1911.')]) {
      for (final bad in ['heat stroke', 'COVID', 'discard any medication',
          'Treat others for suffocation', 'Proof of Loss', 'crisis counseling',
          'Indian']) {
        expect(c.body.contains(bad), isFalse, reason: '${c.chunkId}: $bad');
      }
    }
  });

  test('Türkçe soru doğru bölümü modele verir', () {
    String q(String t) => s
        .searchChunks(t, lang: 'tr', forModel: true, limit: 5)
        .map((c) => c.chunkId)
        .join(' ');
    expect(q('elektrik kesintisinde ne yapmalıyım'), contains('fema2064.power_outage'));
    expect(q('ormanda kayboldum ne yapmalıyım'), contains('bsa1911.'));
  });

  test('ABD acil numarası kullanıcının numarasına dönüşür', () {
    final c = ids('fema2064.').firstWhere((c) => c.body.contains('9-1-1'));
    final t = c.display('tr', emergencyNumber: '112') as String;
    expect(t, contains('112'));
    expect(t.contains('9-1-1'), isFalse);
  });
}
