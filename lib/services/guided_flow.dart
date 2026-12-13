import '../models/content_card.dart';
import '../models/question_tree.dart';
import '../models/survey_tree.dart';
import '../utils/strings_v2.dart';
import 'content_store.dart';
import 'health_policy.dart';
import 'intent_router.dart';

/// v2 karar ağacı akışı: risk kapısı -> aşama -> konu -> onaylı kart.
///
/// Saf Dart, model ve ağ kullanmaz. Sohbet ekranı soruları mevcut
/// [SurveyNode] kartlarıyla gösterir; seçenek anahtarları `v2:` önekiyle
/// eski 28 cevap anahtarından ayrılır.
enum FlowOutcomeKind {
  ask,
  urgent,
  cards,
  legacyTree,
  unavailable,
  safeRedirect,

  /// Sağlık konusu: v1'de içerik yok, statik ACİL YARDIM ekranı.
  health
}

class FlowOutcome {
  final FlowOutcomeKind kind;
  final SurveyNode? node;
  final List<ContentCard> cards;
  final String? legacyTreeId;
  final String? categoryId;
  final String? scenarioKey;

  factory FlowOutcome.urgentFor(String? scenario) =>
      FlowOutcome._(FlowOutcomeKind.urgent, scenarioKey: scenario);

  const FlowOutcome._(this.kind,
      {this.node,
      this.cards = const [],
      this.legacyTreeId,
      this.categoryId,
      this.scenarioKey});

  static const urgent = FlowOutcome._(FlowOutcomeKind.urgent);
  static const safeRedirect = FlowOutcome._(FlowOutcomeKind.safeRedirect);
  static const health = FlowOutcome._(FlowOutcomeKind.health);
  factory FlowOutcome.ask(SurveyNode n) =>
      FlowOutcome._(FlowOutcomeKind.ask, node: n);
  factory FlowOutcome.unavailable({String? category, String? scenario}) =>
      FlowOutcome._(FlowOutcomeKind.unavailable,
          categoryId: category, scenarioKey: scenario);
  factory FlowOutcome.cards(List<ContentCard> c, String cat, String scen) =>
      FlowOutcome._(FlowOutcomeKind.cards,
          cards: c, categoryId: cat, scenarioKey: scen);
  factory FlowOutcome.legacy(String tree) =>
      FlowOutcome._(FlowOutcomeKind.legacyTree, legacyTreeId: tree);
}

class GuidedFlow {
  static const prefix = 'v2:';

  final QuestionTreeSet trees;
  final ContentStore store;
  String? country;

  String? categoryId;
  String? scenarioKey;
  String stage = 'unknown';
  List<String> _candidates = const [];
  int _clarifyUsed = 0;
  bool _riskCleared = false;

  /// Bu akışta kaç seçim yapıldı (risk + aşama + konu; en çok 3 hedef).
  int picks = 0;

  GuidedFlow({required this.trees, required this.store, this.country});

  static bool isFlowKey(String key) => key.startsWith(prefix);

  static const Map<String, String> _urgentScenarioOf = {
    'first_aid': 'firstaid_emergency',
    'water_safety': 'water_emergency',
    'chemical': 'chemical_exposure',
  };

  /// Konu değişince önceki varsayımlar taşınmaz (T17).
  void reset() {
    categoryId = null;
    scenarioKey = null;
    stage = 'unknown';
    _candidates = const [];
    _clarifyUsed = 0;
    _riskCleared = false;
    picks = 0;
  }

  // ---------------------------------------------------------------------
  // Girişler
  // ---------------------------------------------------------------------

  /// Kategori seçicisi (KONULAR satırı).
  SurveyNode categoryPicker(String lang) => SurveyNode(
        questionTr: V2Strings.tr.pickCategory,
        questionEn: V2Strings.en.pickCategory,
        options: [
          for (final c in trees.categories)
            if (!HealthPolicy.categoryOff(c.id))
              SurveyOption(
                  labelTr: c.label.tr,
                  labelEn: c.label.en,
                  answerKey: '${prefix}cat:${c.id}'),
        ],
        skipAnswerKey: '${prefix}unavailable',
      );

  FlowOutcome startCategory(
    String id, {
    String? scenario,
    String stage = 'unknown',
    bool skipRisk = false,
  }) {
    reset();
    if (HealthPolicy.categoryOff(id)) return FlowOutcome.health;
    categoryId = id;
    scenarioKey = scenario;
    this.stage = stage;
    _riskCleared = skipRisk;
    return _next(lang: null);
  }

  /// Serbest metin yönlendirmesinden akış başlatır.
  FlowOutcome fromRoute(RouteDecision d) {
    switch (d.kind) {
      case RouteKind.urgent:
        reset();
        return FlowOutcome.urgentFor(d.scenarioKey);
      case RouteKind.safeRedirect:
        reset();
        return FlowOutcome.safeRedirect;
      case RouteKind.health:
        reset();
        return FlowOutcome.health;
      case RouteKind.clarifyOrUrgent:
        reset();
        _candidates = d.candidates;
        stage = d.stage;
        return FlowOutcome.ask(_riskNode());
      case RouteKind.clarifyOnce:
        reset();
        _candidates = d.candidates;
        stage = d.stage;
        _riskCleared = d.explicitNoDanger;
        return FlowOutcome.ask(_clarifyNode());
      case RouteKind.category:
        return startCategory(d.categoryId!,
            scenario: d.scenarioKey,
            stage: d.stage,
            skipRisk: d.explicitNoDanger);
      case RouteKind.legacyTree:
      case RouteKind.none:
        return FlowOutcome.unavailable();
    }
  }

  /// Doğrudan bir v2 senaryosunu çözer (ör. eski hızlı seçim cevabı).
  /// [lead] verilirse o kart listenin başına alınır.
  FlowOutcome forScenario(String scenario, {String? lead}) {
    categoryId = trees.findScenario(scenario)?.$1.id;
    return _resolve(scenario, lead: lead);
  }

  /// Bir v2 seçenek anahtarını işler.
  FlowOutcome answer(String key) {
    final body = key.substring(prefix.length);
    final i = body.indexOf(':');
    final kind = i < 0 ? body : body.substring(0, i);
    final value = i < 0 ? '' : body.substring(i + 1);
    switch (kind) {
      case 'cat':
        return startCategory(value);
      case 'clar':
        _clarifyUsed++;
        picks++;
        if (HealthPolicy.categoryOff(value)) return FlowOutcome.health;
        categoryId = value;
        _candidates = const [];
        return _next(lang: null);
      case 'risk':
        picks++;
        if (value != 'no') {
          return FlowOutcome.urgentFor(_urgentScenarioOf[categoryId]);
        }
        _riskCleared = true;
        if (categoryId == null && _candidates.isNotEmpty) {
          return FlowOutcome.ask(_clarifyNode());
        }
        return _next(lang: null);
      case 'stage':
        picks++;
        stage = value;
        return _next(lang: null);
      case 'topic':
        picks++;
        return _onTopic(value);
      case 'stagealt':
        stage = value;
        return scenarioKey == null
            ? FlowOutcome.unavailable(category: categoryId)
            : _resolve(scenarioKey!);
      default:
        return FlowOutcome.unavailable(category: categoryId);
    }
  }

  // ---------------------------------------------------------------------
  // İç akış
  // ---------------------------------------------------------------------

  FlowOutcome _next({String? lang}) {
    if (!_riskCleared) return FlowOutcome.ask(_riskNode());
    if (categoryId == null) return FlowOutcome.ask(_clarifyNode());
    if (stage == 'unknown' && picks < 2 && scenarioKey == null) {
      return FlowOutcome.ask(_stageNode());
    }
    if (scenarioKey != null) return _resolve(scenarioKey!);
    final cat = trees.category(categoryId!);
    if (cat == null) return FlowOutcome.unavailable(category: categoryId);
    return FlowOutcome.ask(_topicNode(cat));
  }

  FlowOutcome _onTopic(String optionId) {
    final cat = trees.category(categoryId ?? '');
    if (cat == null) return FlowOutcome.unavailable();
    final opt = cat.topic.options.where((o) => o.id == optionId);
    if (opt.isEmpty) return FlowOutcome.unavailable(category: cat.id);
    final o = opt.first;
    switch (o.route) {
      case 'urgent_static':
        return FlowOutcome.urgentFor(o.scenarioKey);
      case 'clarify_once':
        if (_clarifyUsed > 0) return FlowOutcome.unavailable(category: cat.id);
        categoryId = null;
        return FlowOutcome.ask(_clarifyNode());
      case 'retrieval':
        scenarioKey = o.scenarioKey;
        return _resolve(o.scenarioKey!);
      default:
        return FlowOutcome.unavailable(category: cat.id);
    }
  }

  FlowOutcome _resolve(String scenario, {String? lead}) {
    final cat = categoryId ?? trees.findScenario(scenario)?.$1.id ?? '';
    // Urgent senaryolar (ör. firstaid_emergency) statik acil ekrana gider.
    final found = trees.findScenario(scenario);
    if (found != null && found.$2.route == 'urgent_static') {
      return FlowOutcome.urgentFor(scenario);
    }
    scenarioKey = scenario;
    // 1) Kaynaklı kartlar, sıkı aşama filtresiyle.
    final cards = ContentStore.leadFirst(
            store
                .forScenario(scenario, stage: stage, country: country)
                .where((c) => !c.legacy),
            lead)
        .take(3)
        .toList();
    if (cards.isNotEmpty) return FlowOutcome.cards(cards, cat, scenario);
    // 2) Başka aşamada kart var: ilgisiz kart gösterme, kullanıcıya sor.
    final other = store.stagesFor(scenario, country: country);
    if (other.isNotEmpty) return FlowOutcome.ask(_stageAltNode(other));
    // 3) Eski 28 cevabın ağacı (review kapısında taslak).
    final legacyTree = ContentStore.legacyTreeForScenario(scenario);
    if (legacyTree != null &&
        store.forScenario(scenario, country: country).any((c) => c.legacy)) {
      return FlowOutcome.legacy(legacyTree);
    }
    return FlowOutcome.unavailable(category: cat, scenario: scenario);
  }

  SurveyNode _stageAltNode(Set<String> stages) {
    final opts = trees.stage.options.where((o) => stages.contains(o.id));
    return SurveyNode(
      questionTr: V2Strings.tr.stageAltPrompt,
      questionEn: V2Strings.en.stageAltPrompt,
      options: [
        for (final o in opts)
          SurveyOption(
              labelTr: o.label.tr,
              labelEn: o.label.en,
              answerKey: '${prefix}stagealt:${o.id}'),
      ],
      skipAnswerKey: '${prefix}unavailable',
    );
  }

  SurveyNode _riskNode() {
    final p = trees.riskGate;
    return SurveyNode(
      questionTr: p.prompt.tr,
      questionEn: p.prompt.en,
      options: [
        for (final o in p.options)
          SurveyOption(
              labelTr: o.label.tr,
              labelEn: o.label.en,
              answerKey: '${prefix}risk:${o.id}'),
      ],
      // "Bilmiyorum" = emin değilim = acil ekran.
      skipAnswerKey: '${prefix}risk:unsure',
    );
  }

  SurveyNode _stageNode() {
    final p = trees.stage;
    return SurveyNode(
      questionTr: p.prompt.tr,
      questionEn: p.prompt.en,
      options: [
        for (final o in p.options.where((o) => o.id != 'unknown'))
          SurveyOption(
              labelTr: o.label.tr,
              labelEn: o.label.en,
              answerKey: '${prefix}stage:${o.id}'),
      ],
      skipAnswerKey: '${prefix}stage:unknown',
    );
  }

  SurveyNode _topicNode(TreeCategory c) {
    final opts = c.topic.options.where((o) => o.route != 'clarify_once');
    final unknown = c.topic.options.where((o) => o.route == 'clarify_once');
    return SurveyNode(
      questionTr: c.topic.prompt.tr,
      questionEn: c.topic.prompt.en,
      options: [
        for (final o in opts)
          SurveyOption(
              labelTr: o.label.tr,
              labelEn: o.label.en,
              answerKey: '${prefix}topic:${o.id}'),
      ],
      skipAnswerKey: unknown.isEmpty
          ? '${prefix}unavailable'
          : '${prefix}topic:${unknown.first.id}',
    );
  }

  /// Tek açıklama sorusu: aday kategoriler (yoksa hepsi).
  SurveyNode _clarifyNode() {
    final ids = _candidates.isNotEmpty
        ? _candidates
        : trees.categories.map((c) => c.id).toList();
    return SurveyNode(
      questionTr: V2Strings.tr.clarifyPrompt,
      questionEn: V2Strings.en.clarifyPrompt,
      options: [
        for (final id in ids)
          if (trees.category(id) != null && !HealthPolicy.categoryOff(id))
            SurveyOption(
                labelTr: trees.category(id)!.label.tr,
                labelEn: trees.category(id)!.label.en,
                answerKey: '${prefix}clar:$id'),
      ],
      skipAnswerKey: '${prefix}unavailable',
    );
  }
}
