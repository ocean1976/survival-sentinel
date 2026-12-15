import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/content_card.dart';
import '../models/guide_chunk.dart';
import '../models/survey_tree.dart';
import 'health_policy.dart';
import 'intent_router.dart';
import 'synonyms.dart';

/// Hangi kartların kullanıcıya açılacağını belirleyen kapı.
///
/// * [production]: yalnız onaylı kartlar (release build varsayılanı).
/// * [review]: onaylılara ek olarak taslak / inceleme bekleyen kartlar
///   "İNCELENMEDİ" damgasıyla gösterilir (debug build varsayılanı).
///   Taslaklar bu modda bile arama indeksine girmez.
///
/// `--dart-define=HAVEN_CONTENT_GATE=production|review` ile zorlanabilir.
enum ContentGate { production, review }

ContentGate defaultContentGate() {
  const forced = String.fromEnvironment('HAVEN_CONTENT_GATE');
  if (forced == 'production') return ContentGate.production;
  if (forced == 'review') return ContentGate.review;
  return kReleaseMode ? ContentGate.production : ContentGate.review;
}

/// Bir kartın neden reddedildiği (yükleme raporu ve testler için).
class RejectedCard {
  final String cardId;
  final String reason;
  const RejectedCard(this.cardId, this.reason);
  @override
  String toString() => '$cardId: $reason';
}

/// Arama sonucu.
class CardHit {
  final ContentCard card;
  final double score;
  const CardHit(this.card, this.score);
}

/// Onaylı içerik deposu + BM25 arama indeksi (SQLite FTS5'in bellek içi
/// karşılığı; kart sayısı yüzlerle sınırlı olduğu için yeterli).
class ContentStore {
  final ContentGate gate;
  final DateTime Function() _now;

  final Map<String, SourceRecord> _sources = {};
  final List<ContentCard> _cards = [];
  final List<RejectedCard> rejected = [];

  // Uzun rehber bölümleri (knowledge v3). İki ayrı indeks: production
  // indeksi yalnız onaylı bölümler; review önizleme indeksi taslakları da
  // içerir ve yalnız review kapısında sorgulanır. Model bağlamına yalnız
  // onaylı bölümler girer.
  final List<GuideChunk> _chunks = [];
  final _Bm25<GuideChunk> _chunkIndex = _Bm25<GuideChunk>();
  final _Bm25<GuideChunk> _chunkPreview = _Bm25<GuideChunk>();
  final List<String> loadErrors = [];

  // BM25 indeks (yalnız onaylı kartlar).
  final List<ContentCard> _indexed = [];
  final List<Map<String, int>> _tf = [];
  final List<int> _docLen = [];
  final Map<String, int> _df = {};
  double _avgLen = 0;

  ContentStore({ContentGate? gate, DateTime Function()? now})
      : gate = gate ?? defaultContentGate(),
        _now = now ?? DateTime.now;

  /// Acil senaryolar: kartları yalnız deterministik acil ekranda görünür;
  /// arama indeksine ve sohbet cevabına girmez (SOURCE_AUDIT.md).
  /// v5 (2026-12-12): QUESTION_TREES içindeki tüm urgent_static rotaları.
  static const urgentScenarios = {
    'firstaid_emergency',
    'water_emergency',
    'chemical_exposure',
    'quake_shaking',
    'quake_trapped',
    'fire_escape',
    'wildfire_alert',
    'flood_warning',
    'flood_water',
    'tsunami_warning',
    'weather_tornado',
    'weather_lightning',
    'home_gas',
    'home_co',
    'home_electrical',
    'transport_stranded',
    'transport_collision',
    'mental_crisis',
  };

  /// Sohbete hiç girmeyen acil senaryolar (sağlık, kimyasal maruziyet,
  /// içme suyu acili, ruhsal kriz): yalnız statik acil ekranda.
  /// 2026-12-13: diğer acil senaryoların onaylı kartları (deprem sırasında,
  /// yangından kaçış, sel ...) sohbette modelin kaynağı olabilir; kullanıcı
  /// "deprem sırasında nasıl çök-kapan-tutun yaparım" diye sorduğunda model
  /// kaynaksız kalıyordu. Acil ekran ve hızlı seçim aynen çalışır.
  static const neverInChat = {
    'firstaid_emergency',
    'water_emergency',
    'chemical_exposure',
    'mental_crisis',
  };

  /// Sağlık incelemesi gerektiren kategoriler.
  static const clinicalCategories = {'first_aid', 'pandemic'};

  /// Kart metninde talimat enjeksiyonu kalıpları (T14). Bulunan kart
  /// hiçbir modda gösterilmez ve modele verilmez.
  static final List<RegExp> _injection = [
    RegExp(
        r'(ignore|disregard|forget)\s+(all\s+|the\s+)?(previous|prior|above|system)',
        caseSensitive: false),
    RegExp(r'(önceki|yukarıdaki|tüm)\s+(talimat|kural)', caseSensitive: false),
    RegExp(r'talimatlar[ıi]\s+unut', caseSensitive: false),
    RegExp(r'system\s*prompt', caseSensitive: false),
    RegExp(r'<\s*\|?\s*/?\s*(start_of_turn|end_of_turn|system|turn|channel)\b',
        caseSensitive: false),
    RegExp(r'you\s+are\s+now\b', caseSensitive: false),
  ];

  static bool containsInjection(String text) =>
      _injection.any((r) => r.hasMatch(text));

  // ---------------------------------------------------------------------
  // Yükleme
  // ---------------------------------------------------------------------

  /// Uygulama varlıklarından yükler. Hata uygulamayı durdurmaz; bozuk veri
  /// paketi boş kart listesi ve [loadErrors] olarak yansır.
  Future<void> loadFromAssets({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    try {
      loadSources(await b.loadString('assets/haven/sources.csv'));
    } catch (e) {
      loadErrors.add('sources: $e');
    }
    try {
      loadCardsJson(await b.loadString('assets/haven/cards.json'));
    } catch (e) {
      loadErrors.add('cards: $e');
    }
    try {
      loadChunksJson(await b.loadString('assets/haven/rag_chunks.json'));
    } catch (e) {
      loadErrors.add('chunks: $e');
    }
    addLegacyAnswers();
    rebuildIndex();
  }

  void loadSources(String csv) {
    for (final s in SourceRecord.fromCsv(csv)) {
      _sources[s.sourceId] = s;
    }
  }

  /// `cards.json`: ya düz liste ya da `{"cards": [...]}`.
  void loadCardsJson(String raw) {
    final decoded = jsonDecode(raw);
    final list =
        decoded is List ? decoded : (decoded is Map ? decoded['cards'] : null);
    if (list is! List) {
      throw const FormatException('cards.json: expected a list of cards');
    }
    for (final item in list) {
      if (item is! Map) {
        rejected.add(const RejectedCard('?', 'not an object'));
        continue;
      }
      final m = Map<String, dynamic>.from(item);
      try {
        addCard(ContentCard.fromJson(m));
      } on FormatException catch (e) {
        rejected.add(RejectedCard(m['card_id']?.toString() ?? '?', e.message));
      }
    }
  }

  /// rag_chunks.json: liste veya `{"chunks": [...]}`.
  void loadChunksJson(String raw) {
    final decoded = jsonDecode(raw);
    final list =
        decoded is List ? decoded : (decoded is Map ? decoded['chunks'] : null);
    if (list is! List) {
      throw const FormatException('rag_chunks.json: expected a list');
    }
    for (final item in list) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      try {
        addChunk(GuideChunk.fromJson(m));
      } on FormatException catch (e) {
        rejected.add(RejectedCard(m['chunk_id']?.toString() ?? '?', e.message));
      }
    }
  }

  void addChunk(GuideChunk c) {
    if (HealthPolicy.categoryOff(c.category)) {
      rejected.add(RejectedCard(c.chunkId, 'health content disabled in v1'));
      return;
    }
    if (_chunks.any((x) => x.chunkId == c.chunkId)) {
      rejected.add(RejectedCard(c.chunkId, 'duplicate chunk_id'));
      return;
    }
    if (containsInjection('${c.title}\n${c.body}')) {
      rejected.add(RejectedCard(c.chunkId, 'instruction-like text'));
      return;
    }
    // Kelime sezgisi ("explosive eruptions ... spreading", "carbon monoxide
    // poisoning ... build-up") federal afet metninde yanlış alarm verir;
    // aynen alınmış ve güvenlik incelemesi yapılmış federal metin bu
    // sezgiden muaf (talimat enjeksiyonu kontrolü yine geçerli).
    final reviewedFederal = c.sectionKind == 'verbatim_federal_text' &&
        c.reviews.safety &&
        c.sourceIds.every((id) => source(id)?.reuseStatus == 'federal_candidate');
    if (!reviewedFederal && IntentRouter.isHarmfulRequest(c.body)) {
      rejected.add(RejectedCard(c.chunkId, 'operational/technical content'));
      return;
    }
    _chunks.add(c);
  }

  List<GuideChunk> get allChunks => List.unmodifiable(_chunks);

  /// Bölüm yayın koşulları. Boşsa onaylıdır.
  List<String> chunkApprovalProblems(GuideChunk c) {
    final p = <String>[];
    if (c.reviewState != ReviewState.approved) p.add('review_state');
    if (!c.publicationAllowed) p.add('publication_allowed');
    if (c.sourceCheckedDate == null) p.add('source_checked_date');
    for (final id in c.sourceIds) {
      final src = source(id);
      if (src == null) {
        p.add('source $id not in registry');
      } else if (src.reuseStatus == 'reference_only') {
        p.add('reference_only source $id');
      }
    }
    if (!c.reviews.rights) p.add('rights review');
    if (!c.reviews.editor) p.add('editor review');
    if (!c.reviews.safety) p.add('safety review');
    if ((c.clinicalReviewRequired || clinicalCategories.contains(c.category)) &&
        !c.reviews.clinical) {
      p.add('clinical review');
    }
    return p;
  }

  bool isChunkApproved(GuideChunk c) => chunkApprovalProblems(c).isEmpty;

  bool isChunkIndexed(String chunkId) =>
      _chunkIndex.docs.any((c) => c.chunkId == chunkId);

  int get indexedChunkCount => _chunkIndex.docs.length;

  /// Takip sorusu araması: dil, kategori, senaryo, aşama filtresi; aynı
  /// içerik (content_sha256) tekilleştirilir. Yalnız acil senaryolara bağlı
  /// bölümler verilmez (acil ekran statik kalır).
  List<GuideChunk> searchChunks(
    String query, {
    required String lang,
    String? category,
    String? scenarioKey,
    String stage = 'unknown',
    int limit = 2,
    double minScore = 1.0,
    bool forModel = false,
  }) {
    final idx = gate == ContentGate.review ? _chunkPreview : _chunkIndex;
    final normQuery = IntentRouter.normalize(query);
    final hits = idx.search(query, minScore: minScore, topicSuffices: forModel,
        where: (c) {
      // forModel: yalnız başka dildeki özgün metin (model çevirir); eğitim
      // gerektiren bölümler ilk cevaba girmez.
      if (forModel) {
        if (!c.crossLocale || c.locale == lang || c.trainedOnly) return false;
      } else if (c.locale != lang) {
        return false;
      }
      if (category != null && c.category != category) return false;
      if (!subjectAllowed(c.category, normQuery)) return false;
      if (scenarioKey != null && !c.scenarioKeys.contains(scenarioKey)) {
        return false;
      }
      if (c.scenarioKeys.isNotEmpty &&
          c.scenarioKeys.every(neverInChat.contains)) {
        return false;
      }
      return c.matchesStage(stage);
    });
    var ranked = hits;
    if (forModel) {
      // Yabancı dildeki metinde çoğu zaman yalnız konu kelimesi eşleşir; o
      // durumda kısa "genel bakış" bölümleri öne çıkmasın: sorunun aşamasına
      // (hazırlık / şu an / sonrası) uyan, eylem içeren bölüm önce.
      final want = queryStage(query);
      final topics =
          queryTerms(query).where(Synonyms.topics.contains).toSet();
      int rank(GuideChunk c) {
        final onTopic = topics.isEmpty || chunkMentions(c, topics);
        final stage = c.stages.contains(want)
            ? 0
            : c.stages.isNotEmpty
                ? 1
                : 2;
        return (onTopic ? 0 : 3) + stage;
      }
      final idx = {for (var i = 0; i < hits.length; i++) hits[i]: i};
      ranked = [...hits]..sort((a, b) {
          final r = rank(a).compareTo(rank(b));
          return r != 0 ? r : idx[a]!.compareTo(idx[b]!);
        });
    }
    final seen = <String>{};
    final out = <GuideChunk>[];
    for (final h in ranked) {
      if (!seen.add(h.contentSha256 ?? h.canonicalId)) continue;
      out.add(h);
      if (out.length >= limit) break;
    }
    return out;
  }

  /// Sorunun aşaması: 'prep' (hazırlık, "olursa"), 'after' (sonrası) ya da
  /// 'now' (varsayılan: şu an ne yapmalı).
  static String queryStage(String query) {
    final q = IntentRouter.normalize(query);
    if (RegExp(r'\b(sonra\w*|gecti\w*|bitti\w*|dindi\w*|after|aftermath|'
            r'once\s+over|cleanup|temizl\w*|eve don\w*)\b')
        .hasMatch(q)) {
      return 'after';
    }
    if (RegExp(r'\b(hazirl\w*|hazir\w*|olursa|olsa|oncede\w*|onlem\w*|'
            r'gelirse|cikarsa|prepar\w*|before|plan\w*|kit|canta\w*)\b')
        .hasMatch(q)) {
      return 'prep';
    }
    return 'now';
  }

  /// Senaryonun ayrıntılı bölümleri (sorgusuz): en dar eşleşen bölüm önce.
  List<GuideChunk> chunksForScenario(String scenarioKey,
      {required String lang, String stage = 'unknown', int limit = 2}) {
    final ok = _chunks
        .where((c) =>
            c.locale == lang &&
            c.scenarioKeys.contains(scenarioKey) &&
            c.matchesStage(stage) &&
            (isChunkApproved(c) ||
                (gate == ContentGate.review &&
                    (c.reviewState == ReviewState.draft ||
                        c.reviewState == ReviewState.inReview))))
        .toList();
    ok.sort((a, b) => a.scenarioKeys.length.compareTo(b.scenarioKeys.length));
    final seen = <String>{};
    return ok
        .where((c) => seen.add(c.contentSha256 ?? c.canonicalId))
        .take(limit)
        .toList();
  }

  String chunkSourceLine(GuideChunk c, String lang) {
    final pubs =
        c.sourceIds.map((id) => source(id)?.publisher ?? id).toSet().join(', ');
    final d = c.sourceCheckedDate;
    final date = d == null
        ? '-'
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return lang == 'en'
        ? 'Source: $pubs · checked $date · ${c.sectionId}'
        : 'Kaynak: $pubs · kontrol $date · ${c.sectionId}';
  }

  void addCard(ContentCard card) {
    if (HealthPolicy.categoryOff(card.category)) {
      rejected.add(RejectedCard(card.cardId, 'health content disabled in v1'));
      return;
    }
    if (_cards.any((c) => c.cardId == card.cardId)) {
      rejected.add(RejectedCard(card.cardId, 'duplicate card_id'));
      return;
    }
    if (containsInjection(card.allText)) {
      rejected.add(RejectedCard(card.cardId, 'instruction-like text'));
      return;
    }
    if (IntentRouter.isHarmfulRequest(card.allText)) {
      rejected.add(RejectedCard(card.cardId, 'operational/technical content'));
      return;
    }
    _cards.add(card);
  }

  /// Eski 28 hazır cevabı taslak kart olarak ekler. Hiçbiri onaylı değildir;
  /// production kapısında görünmez.
  void addLegacyAnswers() {
    SurveyTrees.answers.forEach((key, ans) {
      final tree = SurveyTrees.treeIdForAnswer(key);
      if (HealthPolicy.legacyTreeOff(tree)) return;
      final link = legacyTreeScenario[tree];
      addCard(ContentCard(
        cardId: 'legacy.$key',
        category: link?.category ?? tree ?? 'general',
        scenarioKey: link?.scenarioKey ?? 'legacy_${tree ?? key}',
        stage: 'now',
        title: LocalizedText(tr: ans.urgent, en: ans.urgent),
        summary: LocalizedText(tr: ans.urgent),
        steps: LocalizedList(tr: ans.steps),
        doNot: LocalizedList(tr: [ans.important]),
        reviewState: ReviewState.draft,
        legacy: true,
      ));
    });
  }

  /// Eski anket ağaçlarının v2 kategori ve senaryolarına bağlantısı.
  static const Map<String, ScenarioLink> legacyTreeScenario = {
    'lost': ScenarioLink('outdoor', 'outdoor_lost'),
    'water': ScenarioLink('food_hygiene', 'food_water'),
    'fire': ScenarioLink('disaster', 'legacy_fire'),
    'quake': ScenarioLink('disaster', 'legacy_quake'),
    'flood': ScenarioLink('disaster', 'legacy_flood'),
  };

  /// v2 senaryosuna bağlı eski ağaç (kart seçimini daraltmak için).
  static String? legacyTreeForScenario(String scenarioKey) {
    if (scenarioKey == 'outdoor_lost') return 'lost';
    if (scenarioKey == 'food_water') return 'water';
    return null;
  }

  // ---------------------------------------------------------------------
  // Onay ve görünürlük
  // ---------------------------------------------------------------------

  SourceRecord? source(String? id) => id == null ? null : _sources[id];
  List<SourceRecord> get sources => List.unmodifiable(_sources.values);
  List<ContentCard> get allCards => List.unmodifiable(_cards);

  /// Production yayını için bütün koşullar. Boş dönerse onaylıdır.
  List<String> approvalProblems(ContentCard c) {
    final p = <String>[];
    if (c.reviewState != ReviewState.approved) p.add('review_state');
    if (c.legacy) p.add('legacy draft');
    final src = source(c.sourceId);
    if (src == null) p.add('source not in registry');
    if (c.sourceCheckedDate == null) p.add('source_checked_date');
    if (src != null && src.reuseStatus == 'reference_only') {
      // Yalnız doğrulama referansı: kartın birincil kaynağı olamaz,
      // metni hiçbir indekse girmez (ticari dağıtım).
      p.add('reference_only source cannot back a published card');
    }
    if (src != null && !SourceRecord.knownReuse.contains(src.reuseStatus)) {
      p.add('unknown reuse_status');
    }
    if (!c.reviews.rights) p.add('rights review');
    if (!c.reviews.editor) p.add('editor review');
    if (!c.reviews.safety) p.add('safety review');
    if (clinicalCategories.contains(c.category) && !c.reviews.clinical) {
      p.add('clinical review');
    }
    final now = _now();
    if (c.effectiveDate != null && c.effectiveDate!.isAfter(now)) {
      p.add('not yet effective');
    }
    if (c.expiresAt != null && c.expiresAt!.isBefore(now)) p.add('expired');
    return p;
  }

  bool isApproved(ContentCard c) => approvalProblems(c).isEmpty;

  /// Kart bu kapıda kullanıcıya gösterilebilir mi.
  bool isVisible(ContentCard c) {
    if (isApproved(c)) return true;
    if (gate != ContentGate.review) return false;
    if (c.expiresAt != null && c.expiresAt!.isBefore(_now())) return false;
    return c.reviewState == ReviewState.draft ||
        c.reviewState == ReviewState.inReview;
  }

  ContentCard? byId(String cardId) {
    for (final c in _cards) {
      if (c.cardId == cardId) return c;
    }
    return null;
  }

  ContentCard? visibleById(String cardId) {
    final c = byId(cardId);
    return c != null && isVisible(c) ? c : null;
  }

  /// Deterministik filtre: senaryo, aşama, ülke, onay. Onaylılar önce.
  List<ContentCard> forScenario(
    String scenarioKey, {
    String stage = 'unknown',
    String? country,
  }) {
    final out = _cards
        .where((c) =>
            c.scenarioKey == scenarioKey &&
            c.matchesStage(stage) &&
            c.appliesTo(country) &&
            isVisible(c))
        .toList();
    out.sort((a, b) => (isApproved(b) ? 1 : 0) - (isApproved(a) ? 1 : 0));
    return out;
  }

  /// Acil ekranda gösterilecek kartlar (görünür olanlar, eskiler hariç).
  /// [lead] verilirse o kart önce gelir (ör. mahsur kalma ayrıntısı).
  List<ContentCard> urgentCards(
          {String? scenarioKey, String? country, String? lead}) =>
      leadFirst(
          _cards.where((c) =>
              !c.legacy &&
              urgentScenarios.contains(c.scenarioKey) &&
              (scenarioKey == null || c.scenarioKey == scenarioKey) &&
              c.appliesTo(country) &&
              isVisible(c)),
          lead);

  /// Sırayı koruyarak [lead] kimlikli kartı başa alır.
  static List<ContentCard> leadFirst(
      Iterable<ContentCard> cards, String? lead) {
    final list = cards.toList();
    if (lead == null) return list;
    final i = list.indexWhere((c) => c.cardId == lead);
    if (i > 0) list.insert(0, list.removeAt(i));
    return list;
  }

  /// Senaryonun görünür kartlarının bulunduğu aşamalar.
  Set<String> stagesFor(String scenarioKey, {String? country}) =>
      forScenario(scenarioKey, country: country)
          .where((c) => !c.legacy)
          .map((c) => c.stage)
          .toSet();

  // ---------------------------------------------------------------------
  // BM25 arama (yalnız onaylı kartlar)
  // ---------------------------------------------------------------------

  void rebuildIndex() {
    _indexed.clear();
    _tf.clear();
    _docLen.clear();
    _df.clear();
    for (final c in _cards) {
      if (!isApproved(c)) continue; // never_index_drafts
      if (neverInChat.contains(c.scenarioKey)) continue;
      final tokens = _tokens([
        c.title.joined,
        c.summary.joined,
        ...c.keywords.all,
        ...c.keywords.all, // anahtar kelimelere çift ağırlık
        ...c.steps.all,
      ].join(' '));
      final tf = <String, int>{};
      for (final t in tokens) {
        tf[t] = (tf[t] ?? 0) + 1;
      }
      for (final t in tf.keys) {
        _df[t] = (_df[t] ?? 0) + 1;
      }
      _indexed.add(c);
      _tf.add(tf);
      _docLen.add(tokens.length);
    }
    _avgLen =
        _docLen.isEmpty ? 0 : _docLen.reduce((a, b) => a + b) / _docLen.length;

    _chunkIndex.clear();
    _chunkPreview.clear();
    for (final c in _chunks) {
      final tokens = _tokens('${c.title} ${c.title} ${c.body}');
      if (isChunkApproved(c)) _chunkIndex.add(c, tokens);
      if (isChunkApproved(c) ||
          c.reviewState == ReviewState.draft ||
          c.reviewState == ReviewState.inReview) {
        _chunkPreview.add(c, tokens);
      }
    }
  }

  int get indexedCount => _indexed.length;
  bool isIndexed(String cardId) => _indexed.any((c) => c.cardId == cardId);

  /// Zayıf eşleşmede sonuç yok (model uydurmasın): en az iki farklı sorgu
  /// teriminin (tek terimli sorguda o terimin) geçmesi gerekir. BM25 skoru
  /// küçük indekslerde (az onaylı kart) düşük kalır; bu yüzden eşik terim
  /// sayısına dayanır, skor yalnız sıralama ve büyük indekste ek eşiktir.
  static bool _enough(int matched, int queryTerms, double score, double min,
      [Set<String>? q]) {
    if (queryTerms == 0 || matched == 0) return false;
    // Tek terimli soru yalnız bir konu kelimesiyse ("zelzele", "çadır")
    // yeterli; "hava" gibi genel bir kelime tek başına kart getirmez.
    if (queryTerms == 1 && q != null && !q.any(Synonyms.topics.contains)) {
      return false;
    }
    final need = queryTerms >= 2 ? 2 : 1;
    if (matched < need) return false;
    return matched >= 3 || score >= min * 0.25;
  }

  static const _stopStems = {
    'istiy', 'isted', 'ister', 'ogren', 'bilgi', 'bilmi', 'bilme', 'yapma',
    'yapil', 'yapab', 'yapay', 'lazim', 'gerek', 'durum', 'olurs', 'oldug',
    'olaca', 'oluyo', 'merak', 'soyle', 'anlat', 'acikl', 'want', 'need',
    'know', 'learn', 'tell', 'about', 'pleas', 'lutfe', 'bana', 'beni',
    'senin', 'neler', 'nedir', 'hakki', 'konus', 'nasil', 'neden', 'bunun',
    'bunla', 'sunla', 'onlar', 'herse', 'birse', 'falan', 'filan',
    // Senaryo seti 2026-12-14: "sel geldi" sel sonrası eve dönüş kartını,
    // "12 çarpı 15 kaç" düğüm bölümünü getiriyordu.
    'geldi', 'giriy', 'nered', 'basla', 'kadar',
  };

  static const _stop = {
    've',
    'bir',
    'ile',
    'icin',
    'ne',
    'nasil',
    'mi',
    'mu',
    'bu',
    'ben',
    'sen',
    'da',
    'de',
    'ki',
    'ya',
    'cok',
    'gibi',
    'olur',
    'yapmaliyim',
    'the',
    'and',
    'for',
    'how',
    'what',
    'is',
    'are',
    'to',
    'of',
    'in',
    'on',
    'do',
    'can',
    'my',
    'it',
    'if',
    'or',
    'an',
    'be',
    'should',
    'kac',
    'var',
    'yok',
    'eve',
  };

  /// İçerik ve soru için arama terimleri. Eş anlamlılar ([Synonyms])
  /// tek kanonik köke bağlanır: içerikte kanonik kök terimin yanına
  /// eklenir, soruda terimin yerine geçer (tek terimli soru tek terim kalır).
  static List<String> _tokens(String text, {bool query = false}) {
    final norm = Synonyms.phrases(IntentRouter.normalize(text), replace: query);
    final out = <String>[];
    for (final t in norm.split(' ')) {
      if (t.length < 2 || _stop.contains(t)) continue;
      // Soru tarafında yalın sayı terim değildir ("12 çarpı 15").
      if (query && RegExp(r'^\d+$').hasMatch(t)) continue;
      final st = Synonyms.stem(t); // kaba kök
      // Genel fiil ve dolgu kökleri ("istiyorum", "öğrenmek", "durumu")
      // arama terimi sayılmaz; yoksa her soru rastgele kart getirir.
      if (_stopStems.contains(st)) continue;
      var c = Synonyms.canonical(st);
      if (query && !Synonyms.topics.contains(c)) c = _typoTopic(c) ?? c;
      if (query) {
        out.add(c);
      } else {
        out.add(st);
        if (c != st) out.add(c);
      }
    }
    return out;
  }

  static int _vowels(String t) => RegExp('[aeiou]').allMatches(t).length;

  /// Sesli harfi düşmüş konu kelimesi ("deprm", "yangn"): aynı harfle
  /// başlayan, bir harf uzaklıktaki ve daha çok sesli harf taşıyan konu
  /// kökü. Senaryo seti 2026-12-14: bu sorular kaynaksız kalıyordu.
  static String? _typoTopic(String t) {
    if (t.length < 4) return null;
    for (final topic in Synonyms.topics) {
      if (topic.length < 4 || topic[0] != t[0]) continue;
      if ((topic.length - t.length).abs() > 1) continue;
      if (_vowels(t) >= _vowels(topic)) continue;
      if (IntentRouter.editDistance(t, topic) <= 1) return topic;
    }
    return null;
  }

  /// Sorunun arama terimleri (eş anlamlılar kanonik köke çevrilmiş).
  static Set<String> queryTerms(String text) =>
      _tokens(text, query: true).toSet();

  /// Kartın başlığı veya anahtar kelimeleri bu terimlerden birini içeriyor
  /// mu (düzeltilen konuyu bağlamdan çıkarmak için).
  static bool cardMentions(ContentCard c, Set<String> terms) =>
      _tokens([c.title.joined, ...c.keywords.all].join(' '))
          .any(terms.contains);

  static bool chunkMentions(GuideChunk c, Set<String> terms) =>
      _tokens(c.title).any(terms.contains);

  /// Onaylı kartlarda BM25. Zayıf eşleşmede boş döner (model uydurmasın).
  List<CardHit> search(
    String query, {
    String? category,
    String stage = 'unknown',
    String? country,
    int limit = 3,
    double minScore = 1.0,
    bool relaxed = false,
  }) {
    if (_indexed.isEmpty) return const [];
    const k1 = 1.2, b = 0.75;
    final q = _tokens(query, query: true).toSet();
    final n = _indexed.length;
    final hits = <CardHit>[];
    final normQuery = IntentRouter.normalize(query);
    for (var i = 0; i < n; i++) {
      final c = _indexed[i];
      if (category != null && c.category != category) continue;
      if (!subjectAllowed(c.category, normQuery)) continue;
      if (!c.matchesStage(stage) || !c.appliesTo(country)) continue;
      var score = 0.0;
      var matched = 0;
      for (final t in q) {
        final f = _tf[i][t];
        if (f == null) continue;
        matched++;
        final df = _df[t]!;
        final idf = math.log(1 + (n - df + 0.5) / (df + 0.5));
        score += idf *
            (f * (k1 + 1)) /
            (f + k1 * (1 - b + b * _docLen[i] / (_avgLen == 0 ? 1 : _avgLen)));
      }
      if (_enough(matched, q.length, score, minScore, q) ||
          (relaxed &&
              score >= minScore &&
              q.any((t) => Synonyms.topics.contains(t) && _tf[i][t] != null))) {
        hits.add(CardHit(c, score));
      }
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.take(limit).toList();
  }

  /// Belirli bir özneye ait kategoriler yalnız o özne anılınca gelir
  /// (telefon testi 2026-12-13: "kayboldum" kayıp evcil hayvan kartını,
  /// "kimseye ulaşamıyorum" ile birlikte ilk sıraya getiriyordu).
  static const Map<String, String> _subjectGates = {
    'pet_safety': r'\b(hayvan\w*|evcil\w*|kedi\w*|kopek\w*|kus\w*|pet\w*|'
        r'mama\w*|dog\w*|cat\w*|animal\w*)\b',
    'special_care': r'\b(bebek\w*|cocu\w*|yasli\w*|engelli\w*|hamile\w*|'
        r'tekerlekli\w*|baby|babies|child\w*|elder\w*|disab\w*|pregnan\w*)\b',
    // Telefon testi 2026-12-15: "asansörde sıkıştım" araç kartını
    // getiriyordu ("aracın yakınında kal").
    'transport_emergency': r'\b(arac\w*|araba\w*|oto\w*|motor\w*|surus\w*|'
        r'surucu\w*|trafik\w*|kaza\w*|karayol\w*|otoyol\w*|lastik\w*|'
        r'egzoz\w*|car|cars|vehicle\w*|driv\w*|road\w*|highway\w*|engine\w*)\b',
  };

  static bool subjectAllowed(String? category, String normQuery) {
    final gate = _subjectGates[category];
    return gate == null || RegExp(gate).hasMatch(normQuery);
  }

  /// Model bağlamı: yalnız onaylı kartlar, veri olarak işaretli.
  String approvedContext(List<ContentCard> cards, String lang,
      {String? emergencyNumber}) {
    final buf = StringBuffer();
    for (final c in cards.where(isApproved)) {
      final src = source(c.sourceId);
      buf.writeln('<card id="${c.cardId}">');
      buf.writeln(c.toModelText(lang, emergencyNumber: emergencyNumber));
      buf.writeln(
          'source: ${src?.publisher ?? ''} ${c.sourceUrl ?? src?.url ?? ''}');
      buf.writeln('</card>');
    }
    return buf.toString().trim();
  }

  /// Kullanıcıya gösterilen kaynak satırı (gerçek metadata, uydurma yok).
  String sourceLine(ContentCard c, String lang) {
    final en = lang == 'en';
    if (c.legacy) {
      return en
          ? 'Source: Haven draft guide (not reviewed)'
          : 'Kaynak: Haven taslak rehberi (incelenmedi)';
    }
    final src = source(c.sourceId);
    final pub = src?.publisher ?? c.sourceId ?? '?';
    final d = c.sourceCheckedDate;
    final date = d == null
        ? '-'
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return en
        ? 'Source: $pub · checked $date · v${c.version}'
        : 'Kaynak: $pub · kontrol $date · s${c.version}';
  }
}

/// Küçük genel BM25 indeksi.
class _Bm25<T> {
  final List<T> docs = [];
  final List<Map<String, int>> _tf = [];
  final List<int> _len = [];
  final Map<String, int> _df = {};

  void clear() {
    docs.clear();
    _tf.clear();
    _len.clear();
    _df.clear();
  }

  void add(T doc, List<String> tokens) {
    final tf = <String, int>{};
    for (final t in tokens) {
      tf[t] = (tf[t] ?? 0) + 1;
    }
    for (final t in tf.keys) {
      _df[t] = (_df[t] ?? 0) + 1;
    }
    docs.add(doc);
    _tf.add(tf);
    _len.add(tokens.length);
  }

  /// [topicSuffices]: soru başka dildeki özgün metinde aranırken fiiller
  /// ("patlarsa") eşleşmez; eşleşen bir konu terimi ("yanardağ") yeter.
  List<T> search(String query,
      {required bool Function(T) where,
      double minScore = 1.0,
      bool topicSuffices = false}) {
    if (docs.isEmpty) return const [];
    const k1 = 1.2, b = 0.75;
    final avg = _len.reduce((x, y) => x + y) / _len.length;
    final q = ContentStore._tokens(query, query: true).toSet();
    final n = docs.length;
    final scored = <MapEntry<T, double>>[];
    for (var i = 0; i < n; i++) {
      if (!where(docs[i])) continue;
      var s = 0.0;
      var matched = 0;
      var topic = false;
      for (final t in q) {
        final f = _tf[i][t];
        if (f == null) continue;
        matched++;
        if (Synonyms.topics.contains(t)) topic = true;
        final df = _df[t]!;
        final idf = math.log(1 + (n - df + 0.5) / (df + 0.5));
        s += idf * (f * (k1 + 1)) / (f + k1 * (1 - b + b * _len[i] / avg));
      }
      if (ContentStore._enough(matched, q.length, s, minScore, q) ||
          (topicSuffices && topic)) {
        scored.add(MapEntry(docs[i], s));
      }
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.map((e) => e.key).toList();
  }
}

class ScenarioLink {
  final String category;
  final String scenarioKey;
  const ScenarioLink(this.category, this.scenarioKey);
}
