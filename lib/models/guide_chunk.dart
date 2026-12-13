import 'content_card.dart';

/// Uzun rehber bölümü (rag_chunks.json, knowledge v3). Tek dilli,
/// 150-300 kelime. Kısa kartlar hızlı cevap içindir; bölümler yalnız takip
/// soruları ve "ayrıntılı bilgi" için kullanılır.
class ChunkSource {
  final String sourceId;
  final String? url;
  final String? publisher;
  const ChunkSource(this.sourceId, this.url, this.publisher);
}

class GuideChunk {
  final String chunkId;
  final String canonicalId;
  final String sectionId;
  final String category;
  final String locale;
  final String title;
  final String body;
  final List<String> scenarioKeys;
  final List<String> cardIds;
  final List<String> stages;
  final String sourceId;
  final String? sourceUrl;
  final DateTime? sourceCheckedDate;
  final List<ChunkSource> sources;
  final String? contentSha256;
  final ReviewState reviewState;
  final bool publicationAllowed;
  final bool clinicalReviewRequired;
  final CardReviews reviews;
  final String version;

  /// Başka dildeki kullanıcıya da model bağlamı olarak verilebilir (ör.
  /// CERT kitabının İngilizce özgün metni; model kullanıcının diline
  /// çevirir). Kullanıcıya doğrudan yalnız kendi dilinde gösterilir.
  final bool crossLocale;

  /// 'trained': eğitim/ekipman gerektirir; DİKKAT etiketli, yalnız
  /// ayrıntılı rehberde gösterilir, modelin ilk cevabına girmez.
  final String tier;

  bool get trainedOnly => tier == 'trained';

  /// 'verbatim_federal_text': ABD federal kurum metni, aynen alınmış ve
  /// güvenlik incelemesinden geçmiş (ör. FEMA CERT kitabı).
  final String sectionKind;

  const GuideChunk({
    required this.chunkId,
    required this.canonicalId,
    required this.sectionId,
    required this.category,
    required this.locale,
    required this.title,
    required this.body,
    required this.scenarioKeys,
    required this.cardIds,
    required this.stages,
    required this.sourceId,
    this.sourceUrl,
    this.sourceCheckedDate,
    this.sources = const [],
    this.contentSha256,
    required this.reviewState,
    required this.publicationAllowed,
    required this.clinicalReviewRequired,
    this.reviews = const CardReviews(),
    this.version = '1',
    this.crossLocale = false,
    this.tier = 'public',
    this.sectionKind = '',
  });

  static List<String> _list(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : const <String>[];

  factory GuideChunk.fromJson(Map<String, dynamic> j) {
    String req(String k) {
      final v = j[k];
      if (v == null || v.toString().trim().isEmpty) {
        throw FormatException('chunk field "$k" is required');
      }
      return v.toString();
    }

    final id = req('chunk_id');
    final locale = req('locale');
    if (locale != 'tr' && locale != 'en') {
      throw FormatException('chunk $id: locale must be tr or en');
    }
    return GuideChunk(
      chunkId: id,
      canonicalId: (j['canonical_chunk_id'] ?? id).toString(),
      sectionId: (j['section_id'] ?? id).toString(),
      category: req('category'),
      locale: locale,
      title: req('title'),
      body: req('body'),
      scenarioKeys: _list(j['scenario_keys']),
      cardIds: _list(j['card_ids']),
      stages: _list(j['stages']),
      sourceId: req('source_id'),
      sourceUrl: j['source_url']?.toString(),
      sourceCheckedDate: DateTime.tryParse('${j['source_checked_date']}'),
      sources: (j['sources'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => ChunkSource(s['source_id'].toString(),
              s['source_url']?.toString(), s['publisher']?.toString()))
          .toList(),
      contentSha256: j['content_sha256']?.toString(),
      reviewState: parseReviewState(j['review_state']?.toString()),
      publicationAllowed: j['publication_allowed'] == true,
      clinicalReviewRequired: j['clinical_review_required'] == true,
      reviews: CardReviews.read(j['reviews']),
      version: (j['version'] ?? '1').toString(),
      crossLocale: j['cross_locale'] == true,
      tier: (j['tier'] ?? 'public').toString(),
      sectionKind: (j['section_kind'] ?? '').toString(),
    );
  }

  /// Bütün kaynak id'leri (birincil + ek).
  Set<String> get sourceIds => {sourceId, ...sources.map((s) => s.sourceId)};

  bool matchesStage(String wanted) =>
      stages.isEmpty || wanted == 'unknown' || stages.contains(wanted);

  String display(String lang,
      {String? sourceLine, String? stamp, String? emergencyNumber}) {
    final buf = StringBuffer();
    if (stamp != null) buf.writeln('[$stamp]');
    buf.writeln(title.toUpperCase());
    buf.writeln();
    // Kaynak metinde kalan "?." / "!." gibi çift noktalama ekranda düzelir.
    // ABD kaynaklarındaki "9-1-1" kullanıcının ülkesinin numarası olur.
    buf.writeln(body
        .trim()
        .replaceAllMapped(RegExp(r'([?!])\.'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'\b9-1-1\b|\b911\b'), '{EMERGENCY_NUMBER}'));
    if (sourceLine != null) {
      buf.writeln();
      buf.writeln(sourceLine);
    }
    return ContentCard.fill(buf.toString().trim(), lang,
        emergencyNumber: emergencyNumber);
  }
}
