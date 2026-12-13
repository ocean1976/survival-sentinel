import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/services/content_store.dart';
import 'package:survival_sentinel/services/synonyms.dart';

ContentStore loadRealProductionStore() {
  final s = ContentStore(gate: ContentGate.production);
  s.loadSources(File('assets/haven/sources.csv').readAsStringSync());
  s.loadCardsJson(File('assets/haven/cards.json').readAsStringSync());
  s.rebuildIndex();
  return s;
}

void main() {
  test('eş anlamlı ve halk dili soruları doğru kartı bulur', () {
    final s = loadRealProductionStore();
    List<String> ids(String q) =>
        s.search(q, relaxed: true).map((h) => h.card.cardId).toList();
    expect(ids('zelzele olunca ne yapılır').join(' '), contains('quake'));
    expect(ids('evi su bastı ne yapayım').join(' '), contains('flood'));
    expect(ids('naylon örtü ve koli bandı gerekli mi'),
        contains('disaster_kit_ready_01'));
    expect(ids('dogalgaz kokusu geliyor').join(' '), contains('gas'));
    expect(ids('what should I do in a quake').join(' '), contains('quake'));
  });

  test('genel kelime tek başına kart getirmez', () {
    final s = loadRealProductionStore();
    expect(s.search('hava durumunu öğrenmek istiyorum', relaxed: true),
        isEmpty);
  });

  test('ifade ve kök eşlemesi', () {
    expect(Synonyms.phrases('evi su basti', replace: true), 'evi sel');
    expect(Synonyms.canonical(Synonyms.stem('zelzele')), 'depre');
    expect(Synonyms.topics, contains('depre'));
  });
}
