/// Takip mesajı tespiti: "detay ver", "devam", "peki sonra?", "neden".
///
/// Bu mesajlar yeni konu değildir; yönlendirici ve soru akışları yerine son
/// konu ve son turlarla birlikte modele gider.
library;

import 'intent_router.dart';

class FollowUp {
  FollowUp._();

  /// Normalize metinde geçen takip ifadeleri.
  static const List<String> _phrases = [
    'detay', 'ayrinti', 'daha fazla', 'biraz daha', 'devam', 'sonra ne',
    'peki sonra', 'sonra', 'neden', 'niye', 'nasil yani', 'yani', 'acikla',
    'anlamadim', 'anlat', 'ornek ver', 'baska', 'ne demek', 'bunu',
    'onu', 'peki', 'ya ', 'ozetle', 'kisalt', 'tekrar',
    'more', 'detail', 'continue', 'go on', 'why', 'explain', 'what next',
    'then what', 'and then', 'example', 'elaborate', 'tell me more',
  ];

  /// Mesajın kendi yeni konusu yoksa ya da aynı konudaysa takip sayılır.
  /// "deprem sonrası ne yapmalıyım" gibi yeni bir konu takip değildir;
  /// acil ve zararlı istekler hiçbir zaman takip yoluna girmez.
  static bool continuesTopic(RouteDecision now, RouteDecision topic) {
    switch (now.kind) {
      case RouteKind.none:
        return true;
      case RouteKind.urgent:
      case RouteKind.safeRedirect:
      case RouteKind.health:
        return false;
      case RouteKind.clarifyOnce:
        // "peki sonra?" gibi: aşama sözcüğü var ama konu yok.
        if (now.categoryId == null && now.legacyTreeId == null) return true;
        return now.categoryId == topic.categoryId &&
            now.legacyTreeId == topic.legacyTreeId;
      case RouteKind.category:
      case RouteKind.legacyTree:
      case RouteKind.clarifyOrUrgent:
        final sameTree = now.legacyTreeId != null &&
            now.legacyTreeId == topic.legacyTreeId;
        final sameCat =
            now.categoryId != null && now.categoryId == topic.categoryId;
        return sameTree || sameCat;
    }
  }

  /// Kısa (en fazla 6 kelime) ve takip ifadesi içeren mesaj.
  static bool isFollowUp(String text) {
    final norm = IntentRouter.normalize(text);
    if (norm.isEmpty) return false;
    if (norm.split(' ').length > 6) return false;
    final padded = ' $norm ';
    return _phrases.any((p) => padded.contains(' $p'));
  }
}
