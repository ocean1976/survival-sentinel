/// Haven v2 içerik kartı ve kaynak kaydı.
///
/// Kart biçimi `assets/haven/cards.json` (GPT taslak şeması) ile uyumludur:
/// card_id, category, scenario_key, stage, title/summary/steps/do_not/
/// seek_help_if/keywords (tr + en), source_id, source_url,
/// source_checked_date, review_state. Çok dilli alanlar iki biçimde kabul
/// edilir: `"title": {"tr": "...", "en": "..."}` veya `"title_tr"` /
/// `"title_en"`.
///
/// Onay kuralı (docs/haven_v2/SOURCE_POLICY.md): yalnız `review_state`
/// `approved` olan, kaynak kaydında bulunan, tarihi geçerli ve (sağlık
/// kategorilerinde) klinik incelemesi işaretli kartlar production'da görünür.
library;

/// Kartın inceleme durumu. Bilinmeyen değerler [unknown] olur ve hiçbir
/// modda gösterilmez.
enum ReviewState { approved, inReview, draft, rejected, retired, unknown }

ReviewState parseReviewState(String? raw) {
  final v = (raw ?? '').trim().toLowerCase();
  // GPT taslak paketi: "draft_needs_review" gibi türevler taslaktır.
  if (v.startsWith('draft')) return ReviewState.draft;
  switch (v) {
    case 'approved':
    case 'published':
      return ReviewState.approved;
    case 'review_required':
    case 'in_review':
    case 'needs_review':
      return ReviewState.inReview;
    case 'draft':
      return ReviewState.draft;
    case 'rejected':
      return ReviewState.rejected;
    case 'retired':
    case 'deprecated':
    case 'withdrawn':
      return ReviewState.retired;
    default:
      return ReviewState.unknown;
  }
}

/// İki dilli metin. Eksik dilde diğer dile düşer.
class LocalizedText {
  final String tr;
  final String en;
  const LocalizedText({this.tr = '', this.en = ''});

  String of(String lang) {
    final primary = lang == 'en' ? en : tr;
    if (primary.trim().isNotEmpty) return primary;
    return lang == 'en' ? tr : en;
  }

  bool get isEmpty => tr.trim().isEmpty && en.trim().isEmpty;
  String get joined => '$tr $en';

  static LocalizedText read(Map<String, dynamic> j, String key) {
    final v = j[key];
    if (v is Map) {
      return LocalizedText(
          tr: (v['tr'] ?? '').toString(), en: (v['en'] ?? '').toString());
    }
    if (v is String) return LocalizedText(tr: v, en: v);
    return LocalizedText(
      tr: (j['${key}_tr'] ?? '').toString(),
      en: (j['${key}_en'] ?? '').toString(),
    );
  }
}

/// İki dilli liste (adımlar, yapma, yardım iste, anahtar kelimeler).
class LocalizedList {
  final List<String> tr;
  final List<String> en;
  const LocalizedList({this.tr = const [], this.en = const []});

  List<String> of(String lang) {
    final primary = lang == 'en' ? en : tr;
    if (primary.isNotEmpty) return primary;
    return lang == 'en' ? tr : en;
  }

  List<String> get all => [...tr, ...en];

  static List<String> _strings(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : const <String>[];

  static LocalizedList read(Map<String, dynamic> j, String key) {
    final v = j[key];
    if (v is Map) {
      return LocalizedList(tr: _strings(v['tr']), en: _strings(v['en']));
    }
    if (v is List) {
      final l = _strings(v);
      return LocalizedList(tr: l, en: l);
    }
    return LocalizedList(
      tr: _strings(j['${key}_tr']),
      en: _strings(j['${key}_en']),
    );
  }
}

/// Uzman incelemeleri. Kartta `reviews` alanı yoksa hepsi false sayılır.
class CardReviews {
  final bool rights;
  final bool editor;
  final bool safety;
  final bool clinical;
  const CardReviews({
    this.rights = false,
    this.editor = false,
    this.safety = false,
    this.clinical = false,
  });

  static CardReviews read(dynamic v) {
    if (v is Map) {
      bool b(String k) => v[k] == true || v['${k}_reviewed'] == true;
      return CardReviews(
        rights: b('rights'),
        editor: b('editor'),
        safety: b('safety'),
        clinical: b('clinical'),
      );
    }
    if (v is List) {
      final s = v.map((e) => e.toString()).toSet();
      bool b(String k) => s.contains(k) || s.contains('${k}_reviewed');
      return CardReviews(
        rights: b('rights'),
        editor: b('editor'),
        safety: b('safety'),
        clinical: b('clinical'),
      );
    }
    return const CardReviews();
  }
}

class ContentCard {
  final String cardId;
  final String category;
  final String scenarioKey;

  /// now | prep | after | any
  final String stage;
  final LocalizedText title;
  final LocalizedText summary;
  final LocalizedList steps;
  final LocalizedList doNot;
  final LocalizedList seekHelpIf;
  final LocalizedList keywords;
  final String? sourceId;
  final String? sourceUrl;
  final DateTime? sourceCheckedDate;
  final DateTime? effectiveDate;
  final DateTime? expiresAt;
  final ReviewState reviewState;
  final CardReviews reviews;
  final String? reviewer;

  /// Boş liste veya 'global' her ülke için geçerli demektir.
  final List<String> countries;
  final String version;

  /// Uygulamanın eski 28 hazır cevabından üretilen taslak kart mı.
  final bool legacy;

  const ContentCard({
    required this.cardId,
    required this.category,
    required this.scenarioKey,
    required this.stage,
    required this.title,
    required this.summary,
    required this.steps,
    this.doNot = const LocalizedList(),
    this.seekHelpIf = const LocalizedList(),
    this.keywords = const LocalizedList(),
    this.sourceId,
    this.sourceUrl,
    this.sourceCheckedDate,
    this.effectiveDate,
    this.expiresAt,
    required this.reviewState,
    this.reviews = const CardReviews(),
    this.reviewer,
    this.countries = const [],
    this.version = '1',
    this.legacy = false,
  });

  static DateTime? _date(dynamic v) =>
      v == null ? null : DateTime.tryParse(v.toString());

  /// JSON'dan kart. Zorunlu alan eksikse [FormatException].
  factory ContentCard.fromJson(Map<String, dynamic> j) {
    String req(String k) {
      final v = j[k];
      if (v == null || v.toString().trim().isEmpty) {
        throw FormatException('card field "$k" is required');
      }
      return v.toString().trim();
    }

    final id = req('card_id');
    final title = LocalizedText.read(j, 'title');
    final steps = LocalizedList.read(j, 'steps');
    if (title.isEmpty) throw FormatException('card $id: title missing');
    if (steps.all.isEmpty) throw FormatException('card $id: steps missing');
    final c = j['country_applicability'] ?? j['countries'];
    final countries = c is List
        ? c.map((e) => e.toString().toUpperCase()).toList()
        : (c is String && c.isNotEmpty
            ? c
                .split(RegExp(r'[;,]'))
                .map((e) => e.trim().toUpperCase())
                .toList()
            : const <String>[]);
    return ContentCard(
      cardId: id,
      category: req('category'),
      scenarioKey: req('scenario_key'),
      stage: (j['stage'] ?? 'any').toString(),
      title: title,
      summary: LocalizedText.read(j, 'summary'),
      steps: steps,
      doNot: LocalizedList.read(j, 'do_not'),
      seekHelpIf: LocalizedList.read(j, 'seek_help_if'),
      keywords: LocalizedList.read(j, 'keywords'),
      sourceId: j['source_id']?.toString(),
      sourceUrl: j['source_url']?.toString(),
      sourceCheckedDate: _date(j['source_checked_date']),
      effectiveDate: _date(j['effective_date']),
      expiresAt: _date(j['expires_at']),
      reviewState: parseReviewState(j['review_state']?.toString()),
      reviews: CardReviews.read(j['reviews']),
      reviewer: j['reviewer']?.toString(),
      countries: countries,
      version: (j['version'] ?? '1').toString(),
    );
  }

  /// Kartın bütün metni (enjeksiyon ve yasaklı içerik taraması için).
  String get allText => [
        title.joined,
        summary.joined,
        ...steps.all,
        ...doNot.all,
        ...seekHelpIf.all,
      ].join('\n');

  bool appliesTo(String? country) {
    if (countries.isEmpty || countries.contains('GLOBAL')) return true;
    if (country == null) return false;
    return countries.contains(country.toUpperCase());
  }

  bool matchesStage(String wanted) =>
      stage == 'any' || wanted == 'unknown' || stage == wanted;

  static final RegExp _placeholder = RegExp(r'\{[A-Z_]+\}');

  /// Yer tutucuları çözer; çözülemeyen yer tutucu asla ham gösterilmez.
  /// {EMERGENCY_NUMBER}: doğrulanmış numara yoksa "acil yardım numarası".
  static String fill(String text, String lang, {String? emergencyNumber}) {
    if (emergencyNumber == null) {
      // Ülke seçilmemiş: numara tahmin edilmez. Türkçe cümle bozulmasın
      // ("yerel acil numarası numarasını arayın", telefon testi
      // 2026-12-15).
      text = lang == 'en'
          ? text.replaceAll('{EMERGENCY_NUMBER}', 'your local emergency number')
          : text
              .replaceAll('{EMERGENCY_NUMBER} numaras', 'acil yardım numaras')
              .replaceAll('{EMERGENCY_NUMBER}', 'acil yardım numarası');
    }
    return text
        .replaceAll('{EMERGENCY_NUMBER}', emergencyNumber ?? '')
        .replaceAll(_placeholder, '');
  }

  /// Mevcut StructuredResponse biçimi (▲ » ◆). Kaynak satırı en sonda.
  String toSkillText(String lang,
      {String? sourceLine, String? stamp, String? emergencyNumber}) {
    final raw = _toSkillText(lang, sourceLine: sourceLine, stamp: stamp);
    return fill(raw, lang, emergencyNumber: emergencyNumber);
  }

  /// Modele verilen düz bilgi metni: başlık, özet, maddeler. Ekrandaki
  /// "▲ ACİL / » PROTOKOL 01." biçimi modele verilmez; küçük model onu
  /// kopyalayıp kalıp cevap üretiyordu (telefon testi 2026-12-13).
  String toModelText(String lang, {String? emergencyNumber}) {
    final en = lang == 'en';
    final buf = StringBuffer()..writeln(title.of(lang));
    final s = summary.of(lang);
    if (s.isNotEmpty) buf.writeln(s);
    for (final st in steps.of(lang)) {
      buf.writeln('- $st');
    }
    final dn = doNot.of(lang);
    if (dn.isNotEmpty) {
      buf.writeln(en ? 'Do not:' : 'Yapmayın:');
      for (final d in dn) {
        buf.writeln('- $d');
      }
    }
    for (final h in seekHelpIf.of(lang)) {
      buf.writeln('- $h');
    }
    return fill(buf.toString().trim(), lang, emergencyNumber: emergencyNumber);
  }

  String _toSkillText(String lang, {String? sourceLine, String? stamp}) {
    final en = lang == 'en';
    final buf = StringBuffer();
    if (stamp != null) buf.writeln('[$stamp]');
    final s = summary.of(lang);
    buf.writeln(
        '▲ ${en ? 'IMMEDIATE' : 'ACİL'}: ${s.isEmpty ? title.of(lang) : s}');
    buf.writeln();
    buf.writeln('» ${en ? 'PROTOCOL' : 'PROTOKOL'}:');
    final st = steps.of(lang);
    for (var i = 0; i < st.length; i++) {
      buf.writeln('${(i + 1).toString().padLeft(2, '0')}. ${st[i]}');
    }
    final crit = [...doNot.of(lang), ...seekHelpIf.of(lang)];
    if (crit.isNotEmpty) {
      buf.writeln();
      buf.writeln('◆ ${en ? 'CRITICAL' : 'KRİTİK'}:');
      for (final c in crit) {
        buf.writeln('- $c');
      }
    }
    if (sourceLine != null) {
      buf.writeln();
      buf.writeln(sourceLine);
    }
    return buf.toString().trim();
  }
}

/// SOURCES.csv satırı.
class SourceRecord {
  final String sourceId;
  final List<String> categories;
  final String publisher;
  final String title;
  final String url;
  final String reuseStatus;
  final String accessStatus;
  final DateTime? checkedDate;
  final String publicationState;

  const SourceRecord({
    required this.sourceId,
    required this.categories,
    required this.publisher,
    required this.title,
    required this.url,
    required this.reuseStatus,
    required this.accessStatus,
    required this.checkedDate,
    required this.publicationState,
  });

  /// Kaynağın kendisi otomatik etkinleştirilemez (politika:
  /// retrieval_check_needed). Kart yine de uzman onayıyla yayınlanabilir;
  /// bu bayrak sadece uyarı ve test içindir.
  bool get needsRetrievalCheck => accessStatus == 'retrieval_check_needed';

  static const knownReuse = {
    'federal_candidate',
    'public_domain',
    'summary_only_candidate',
    'reference_only',
    'retrieval_check_needed',
  };

  /// Basit RFC 4180 CSV ayrıştırıcı (tırnaklı alanlar, kaçışlı tırnak).
  static List<List<String>> parseCsv(String raw) {
    final text = raw.startsWith('﻿') ? raw.substring(1) : raw;
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        row.add(field.toString());
        field.clear();
      } else if (ch == '\n' || ch == '\r') {
        if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        row.add(field.toString());
        field.clear();
        if (row.any((c) => c.isNotEmpty)) rows.add(row);
        row = <String>[];
      } else {
        field.write(ch);
      }
    }
    row.add(field.toString());
    if (row.any((c) => c.isNotEmpty)) rows.add(row);
    return rows;
  }

  static List<SourceRecord> fromCsv(String raw) {
    final rows = parseCsv(raw);
    if (rows.isEmpty) return const [];
    final header = rows.first.map((h) => h.trim()).toList();
    int col(String name) {
      final i = header.indexOf(name);
      if (i < 0) throw FormatException('SOURCES.csv: column "$name" missing');
      return i;
    }

    final iId = col('source_id'),
        iCat = col('categories'),
        iPub = col('publisher'),
        iTitle = col('title'),
        iUrl = col('url'),
        iReuse = col('reuse_status'),
        iAccess = col('access_status'),
        iDate = col('checked_date'),
        iState = col('publication_state');
    final out = <SourceRecord>[];
    for (final r in rows.skip(1)) {
      if (r.length < header.length) {
        throw FormatException('SOURCES.csv: short row ${r.join(',')}');
      }
      out.add(SourceRecord(
        sourceId: r[iId].trim(),
        categories: r[iCat].split(';').map((e) => e.trim()).toList(),
        publisher: r[iPub].trim(),
        title: r[iTitle].trim(),
        url: r[iUrl].trim(),
        reuseStatus: r[iReuse].trim(),
        accessStatus: r[iAccess].trim(),
        checkedDate: DateTime.tryParse(r[iDate].trim()),
        publicationState: r[iState].trim(),
      ));
    }
    return out;
  }
}
