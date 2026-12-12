import 'dart:convert';

import '../models/question_tree.dart';
import 'health_policy.dart';
import 'intent_router.dart';

/// RUNTIME_PROMPT.md "Intent sınıflandırma çıktısı" sözleşmesi.
///
/// Yerel model ileride intent sınıflandırması için kullanılırsa çıktısı
/// buradan geçer: JSON şeması + uygulamanın verdiği allowlist. Geçersiz
/// çıktı kullanıcıya asla gösterilmez; deterministik yönlendirmeye ve
/// gerekirse "onaylı içerik yok" ekranına düşülür (T18). Model riski
/// düşüremez: deterministik yönlendirici acil dediyse acil kalır.
class ModelIntent {
  final String route;
  final String? categoryId;
  final String? scenarioKey;
  final String stage;
  final String riskSignal;
  final String reasonCode;
  const ModelIntent({
    required this.route,
    this.categoryId,
    this.scenarioKey,
    required this.stage,
    required this.riskSignal,
    required this.reasonCode,
  });
}

class IntentContract {
  static const routes = {
    'CATEGORY',
    'URGENT_STATIC',
    'CLARIFY_ONCE',
    'UNAVAILABLE_STATIC',
    'SAFE_REDIRECT',
  };
  static const stages = {'now', 'prep', 'after', 'unknown'};
  static const risks = {'urgent', 'uncertain', 'none_detected'};
  static const reasons = {
    'matched',
    'typo_match',
    'ambiguous',
    'risk',
    'unsupported',
    'outside_scope',
  };

  /// Model çıktısını doğrular. Geçersizse null.
  static ModelIntent? parse(String raw, QuestionTreeSet trees) {
    Map<String, dynamic> j;
    try {
      final d = jsonDecode(raw.trim());
      if (d is! Map) return null;
      j = Map<String, dynamic>.from(d);
    } catch (_) {
      return null;
    }
    const allowedKeys = {
      'route',
      'category_id',
      'scenario_key',
      'stage',
      'risk_signal',
      'clarification_key',
      'reason_code',
    };
    if (j.keys.any((k) => !allowedKeys.contains(k))) return null;
    final route = j['route'];
    final stage = j['stage'];
    final risk = j['risk_signal'];
    final reason = j['reason_code'];
    if (route is! String || !routes.contains(route)) return null;
    if (stage is! String || !stages.contains(stage)) return null;
    if (risk is! String || !risks.contains(risk)) return null;
    if (reason is! String || !reasons.contains(reason)) return null;
    final cat = j['category_id'];
    final scen = j['scenario_key'];
    if (cat != null && (cat is! String || trees.category(cat) == null)) {
      return null;
    }
    if (scen != null) {
      if (scen is! String) return null;
      final found = trees.findScenario(scen);
      if (found == null) return null;
      if (cat != null && found.$1.id != cat) return null;
    }
    if (route == 'CATEGORY' && cat == null) return null;
    return ModelIntent(
      route: route,
      categoryId: cat as String?,
      scenarioKey: scen as String?,
      stage: stage,
      riskSignal: risk,
      reasonCode: reason,
    );
  }

  /// Deterministik karar ile model önerisini birleştirir. Güvenlik kararı
  /// her zaman deterministik taraftadır.
  static RouteDecision merge(RouteDecision deterministic, ModelIntent? model) {
    if (model == null) return deterministic;
    if (deterministic.kind == RouteKind.urgent ||
        deterministic.kind == RouteKind.safeRedirect ||
        deterministic.kind == RouteKind.health ||
        deterministic.kind == RouteKind.clarifyOrUrgent) {
      return deterministic; // model riski düşüremez
    }
    if (model.route == 'URGENT_STATIC' || model.riskSignal != 'none_detected') {
      return RouteDecision(
        kind: RouteKind.urgent,
        raw: deterministic.raw,
        normalized: deterministic.normalized,
        protectedTokens: deterministic.protectedTokens,
        reasonCode: 'risk',
      );
    }
    if (model.route == 'SAFE_REDIRECT') {
      return RouteDecision(
        kind: RouteKind.safeRedirect,
        raw: deterministic.raw,
        normalized: deterministic.normalized,
        reasonCode: 'outside_scope',
      );
    }
    if (deterministic.kind == RouteKind.none &&
        model.route == 'CATEGORY' &&
        HealthPolicy.categoryOff(model.categoryId)) {
      // v1: model sağlık kategorisi önerirse acil ekrana (cevap yok).
      return RouteDecision(
        kind: RouteKind.health,
        raw: deterministic.raw,
        normalized: deterministic.normalized,
        protectedTokens: deterministic.protectedTokens,
        reasonCode: 'outside_scope',
      );
    }
    if (deterministic.kind == RouteKind.none &&
        model.route == 'CATEGORY' &&
        model.categoryId != null) {
      return RouteDecision(
        kind: RouteKind.category,
        raw: deterministic.raw,
        normalized: deterministic.normalized,
        categoryId: model.categoryId,
        scenarioKey: model.scenarioKey,
        stage: model.stage,
        protectedTokens: deterministic.protectedTokens,
        reasonCode: model.reasonCode,
      );
    }
    return deterministic;
  }
}
