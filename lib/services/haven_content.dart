import 'package:flutter/services.dart';

import '../models/question_tree.dart';
import 'content_store.dart';
import 'emergency_contacts.dart';
import 'guided_flow.dart';

/// v2 içerik katmanı: karar ağaçları, onaylı kart deposu, acil numaralar.
/// Uygulama başında bir kez yüklenir; model ve ağ gerektirmez. Bozuk veri
/// paketi uygulamayı durdurmaz: ağaçlar yüklenemezse [trees] null kalır ve
/// eski 7 senaryo akışı çalışmaya devam eder.
class HavenContent {
  HavenContent._();
  static final HavenContent instance = HavenContent._();

  QuestionTreeSet? trees;
  ContentStore store = ContentStore();
  EmergencyContacts contacts = EmergencyContacts();
  String? country;
  final List<String> errors = [];
  Future<void>? _loading;

  bool get ready => trees != null;

  Future<void> load({AssetBundle? bundle}) =>
      _loading ??= _load(bundle ?? rootBundle);

  Future<void> _load(AssetBundle b) async {
    try {
      trees = QuestionTreeSet.parse(
          await b.loadString('assets/haven/question_trees.json'));
    } catch (e) {
      errors.add('trees: $e');
    }
    await store.loadFromAssets(bundle: b);
    errors.addAll(store.loadErrors);
    await contacts.loadFromAssets(bundle: b);
    try {
      country = await EmergencyContacts.savedCountry();
    } catch (_) {
      country = null;
    }
  }

  GuidedFlow? newFlow() => trees == null
      ? null
      : GuidedFlow(trees: trees!, store: store, country: country);

  /// Testler için: yeniden yüklemeye izin ver.
  void resetForTest() {
    trees = null;
    store = ContentStore();
    contacts = EmergencyContacts();
    country = null;
    errors.clear();
    _loading = null;
  }
}
