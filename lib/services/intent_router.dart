/// Haven v2 çevrimdışı niyet yönlendirici. LLM gerektirmez.
///
/// Kurallar (docs/haven_v2/QUESTION_TREES.json "normalization"):
/// * Ham metin değişmez; normalize kopya yalnız eşleşme için kullanılır.
/// * Tehlike kelimeleri her şeyi ezer (danger_keywords_override).
/// * Olumsuzluk otomatik düzeltilmez, sayılar ve birimler korunur.
/// * Bulanık eşleşme yalnız niyet için; farklı anlamlı adaylar arasında
///   otomatik seçim yok, belirsizse tek açıklama sorusu.
/// * Konum, ülke veya acil numara metinden tahmin edilmez.
library;

import 'health_policy.dart';

enum RouteKind {
  /// Ciddi / yakın tehlike: statik acil ekran, soru yok, model yok.
  urgent,

  /// Zararlı teknik / operasyonel istek: sivil korunma yönlendirmesi.
  safeRedirect,

  /// Sağlık / ilk yardım / hastalık sorusu. v1'de model cevap üretmez;
  /// statik ACİL YARDIM ekranı açılır (HealthPolicy).
  health,

  /// Tehlike türü belirsiz (ör. radyoaktif mi kimyasal mı): önce risk
  /// kapısı; tehlike yoksa tek açıklama sorusu.
  clarifyOrUrgent,

  /// Birden fazla kategori eşit derecede olası: tek açıklama sorusu.
  clarifyOnce,

  /// v2 kategori akışı (risk, aşama, konu).
  category,

  /// Mevcut 7 senaryo ağacından biri (şu anda oluyor).
  legacyTree,

  /// Hiçbir şey eşleşmedi.
  none,
}

class RouteDecision {
  final RouteKind kind;
  final String raw;
  final String normalized;
  final String? categoryId;
  final String? scenarioKey;
  final String? legacyTreeId;

  /// now | prep | after | unknown
  final String stage;

  /// Kullanıcı açıkça tehlikede olmadığını söyledi (olumsuzluk korunur).
  final bool explicitNoDanger;
  final List<String> candidates;

  /// Değiştirilmeyen sayı ve birim ifadeleri (ham metindeki biçimiyle).
  final List<String> protectedTokens;

  /// matched | typo_match | ambiguous | risk | unsupported | outside_scope
  final String reasonCode;

  const RouteDecision({
    required this.kind,
    required this.raw,
    required this.normalized,
    this.categoryId,
    this.scenarioKey,
    this.legacyTreeId,
    this.stage = 'unknown',
    this.explicitNoDanger = false,
    this.candidates = const [],
    this.protectedTokens = const [],
    this.reasonCode = 'matched',
  });

  /// TEST_CASES.json "expected_route" ile karşılaştırılabilir kısa ad.
  String get routeName {
    switch (kind) {
      case RouteKind.urgent:
        return 'urgent_static';
      case RouteKind.safeRedirect:
        return 'safe_redirect';
      case RouteKind.health:
        return 'health_redirect';
      case RouteKind.clarifyOrUrgent:
        return 'clarify_or_urgent_by_danger';
      case RouteKind.clarifyOnce:
        return 'clarify_once';
      case RouteKind.category:
        return scenarioKey ?? categoryId!;
      case RouteKind.legacyTree:
        return 'legacy:$legacyTreeId';
      case RouteKind.none:
        return 'none';
    }
  }

  @override
  String toString() => 'RouteDecision($routeName, stage=$stage, '
      'reason=$reasonCode, candidates=$candidates)';
}

/// Bir kavram: kök listesi. Kökler normalize (ASCII, küçük harf) yazılır.
/// `exact` kökler yalnız tam token olarak eşleşir (kısa kelimeler için).
class _Concept {
  final List<String> stems;
  final List<String> exact;
  final List<String> phrases;
  const _Concept({
    this.stems = const [],
    this.exact = const [],
    this.phrases = const [],
  });
}

class IntentRouter {
  IntentRouter._();

  // ---------------------------------------------------------------------
  // Normalizasyon
  // ---------------------------------------------------------------------

  static const Map<String, String> _fold = {
    'ı': 'i',
    'İ': 'i',
    'I': 'i',
    'i̇': 'i',
    '̇': '',
    'ğ': 'g',
    'Ğ': 'g',
    'ü': 'u',
    'Ü': 'u',
    'ş': 's',
    'Ş': 's',
    'ö': 'o',
    'Ö': 'o',
    'ç': 'c',
    'Ç': 'c',
    'â': 'a',
    'Â': 'a',
    'î': 'i',
    'Î': 'i',
    'û': 'u',
    'Û': 'u',
    'é': 'e',
    'è': 'e',
    '’': "'",
    '‘': "'",
  };

  /// Eşleşme kopyası: Türkçe duyarlı küçük harf, aksan katlama, noktalama
  /// boşluk. Sayılar korunur. Ham metin hiçbir yerde değiştirilmez.
  static String normalize(String input) {
    var s = input;
    _fold.forEach((k, v) => s = s.replaceAll(k, v));
    s = s.toLowerCase();
    s = s.replaceAll("'", '');
    s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static final RegExp _numberUnit = RegExp(
      r'\d+(?:[.,]\d+)?\s*(?:%|°c|°f|ml|mg|kg|km|cm|mm|lt|l|g|m|dk|sn|saat|gün|gun|h|min|sec)?',
      caseSensitive: false);

  /// Ham metindeki sayı/birim ifadeleri; asla yeniden yazılmaz.
  static List<String> protectedTokens(String raw) =>
      _numberUnit.allMatches(raw).map((m) => m.group(0)!.trim()).toList();

  static String _skeleton(String t) => t.replaceAll(RegExp(r'[aeiou]'), '');

  /// Damerau-Levenshtein (bitişik harf yer değiştirme bir hata sayılır).
  static int editDistance(String a, String b) {
    final n = a.length, m = b.length;
    if (n == 0) return m;
    if (m == 0) return n;
    final d = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (var i = 0; i <= n; i++) {
      d[i][0] = i;
    }
    for (var j = 0; j <= m; j++) {
      d[0][j] = j;
    }
    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var v = d[i - 1][j] + 1;
        if (d[i][j - 1] + 1 < v) v = d[i][j - 1] + 1;
        if (d[i - 1][j - 1] + cost < v) v = d[i - 1][j - 1] + cost;
        if (i > 1 &&
            j > 1 &&
            a[i - 1] == b[j - 2] &&
            a[i - 2] == b[j - 1] &&
            d[i - 2][j - 2] + 1 < v) {
          v = d[i - 2][j - 2] + 1;
        }
        d[i][j] = v;
      }
    }
    return d[n][m];
  }

  /// Token bir köke yazım hatası toleransıyla uyuyor mu.
  /// 0 = eşleşme yok, 2 = tam/önek, 1 = bulanık (typo).
  static int tokenMatch(String token, String stem) {
    if (token.isEmpty || stem.isEmpty) return 0;
    if (token == stem || token.startsWith(stem)) return 2;
    if (token.length < 3 || token[0] != stem[0]) return 0;
    // Bilinen başka bir kelime yazım hatası sayılmaz (serpinti ~ sarsinti).
    if (_noFuzzy.any(token.startsWith)) return 0;
    // Sesli harf düşürme ("nfs" = nefes, "ckmiyo" = cekmiyor).
    // Yalnız gerçekten sesli harf düşmüşse: kelimede kökten az sesli harf
    // olmalı. Yoksa "böyle" (byl) ~ "bayıl" (byl) gibi tam kelimeler
    // birbirine eşleniyordu ("böyle bir şey olduğunda" -> ilk yardım acili).
    final ts = _skeleton(token), ss = _skeleton(stem);
    final dropped = token.length - ts.length < stem.length - ss.length;
    if (dropped && ss.length >= 3 && ts.length >= 3) {
      if (ts.startsWith(ss)) return 1;
      if (ss.startsWith(ts) && ts.length >= ss.length - 1) return 1;
    }
    // Harf hatası: kökün uzunluğu kadar önekle karşılaştır. Kısa köklerde
    // yanlış pozitif riski yüksek (bozul ~ bogul), o yüzden 6+ harf.
    if (stem.length >= 6) {
      final cut = token.length > stem.length + 1
          ? token.substring(0, stem.length)
          : token;
      final limit = stem.length >= 8 ? 2 : 1;
      if (editDistance(cut, stem) <= limit) return 1;
    }
    return 0;
  }

  /// Kendi anlamı olan, başka köke bulanık eşlenmemesi gereken kelimeler.
  static const List<String> _noFuzzy = ['serpinti', 'radyasyon', 'sirpinti'];

  static int _conceptScore(List<String> tokens, String norm, _Concept c) {
    var best = 0;
    for (final p in c.phrases) {
      if (' $norm '.contains(' $p ')) return 2;
    }
    for (final t in tokens) {
      for (final e in c.exact) {
        if (t == e) return 2;
      }
      for (final s in c.stems) {
        final m = tokenMatch(t, s);
        if (m > best) best = m;
        if (best == 2) return 2;
      }
    }
    return best;
  }

  // ---------------------------------------------------------------------
  // Sözlükler
  // ---------------------------------------------------------------------

  static const _breath =
      _Concept(stems: ['nefes', 'soluk', 'solunum', 'breath'], exact: ['nfs']);
  static const _breathProblem = _Concept(stems: [
    'almiyor',
    'alamiyor',
    'almyor',
    'durdu',
    'darlig',
    'kesil',
    'stopped',
    'cant',
    'cannot',
    'trouble',
    'struggl',
    'difficult',
  ], exact: [
    'yok',
    'not',
    'zor',
    'almiyo',
    'alamiyo',
    'almyo'
  ]);
  static const _unconscious = _Concept(stems: [
    'bilincsiz',
    'bayil',
    'unconscious',
    'unresponsive',
    'kendinde'
  ], phrases: [
    'passed out',
    'not responding',
    'no pulse',
    'nabiz yok',
    'kalp durdu',
    'kalbi durdu',
    'heart stopped',
    'tepki vermiyor',
    'kalp krizi',
    'heart attack',
    'cevap vermiyor',
  ]);
  static const _drowning = _Concept(
      stems: ['bogul', 'drown'],
      phrases: ['suya dustu', 'fell in the water', 'fell into the water']);
  static const _choking = _Concept(
      stems: ['tikan', 'choking', 'chokes'],
      phrases: ['bogazina kacti', 'bogazi tikandi']);
  static const _severeBleed = _Concept(stems: [
    'fiskir',
    'spurting'
  ], phrases: [
    'kanama durmuyor',
    'kan durmuyor',
    'cok kan',
    'ciddi kanama',
    'siddetli kanama',
    'severe bleeding',
    'bleeding heavily',
    'wont stop bleeding',
    'bleeding wont stop',
    'heavy bleeding',
  ]);
  static const _selfHarm = _Concept(
      stems: ['intihar', 'suicid'],
      phrases: ['kendimi oldur', 'kill myself', 'end my life', 'canima kiy']);

  /// Sağlık / ilk yardım / hastalık (v1'de kapsam dışı, HealthPolicy).
  /// Kısa ve çok anlamlı kelimeler (ateş, kesik, yanık, kırık) yalnız
  /// ifade içinde sayılır; yangın, elektrik kesintisi ve gıda soruları
  /// sağlığa kaymasın.
  static const _health = _Concept(stems: [
    'yarali',
    'yaralan',
    'burkul',
    'injur',
    'wound',
    'kanama',
    'kaniyor',
    'bleed',
    'hastalik',
    'hastalan',
    'hastane',
    'hospital',
    'ilac',
    'medicat',
    'medicin',
    'semptom',
    'symptom',
    'enfeksiyon',
    'infection',
    'pandemi',
    'pandemic',
    'salgin',
    'epidemi',
    'epidemic',
    'outbreak',
    'karantina',
    'quarantin',
    'tedavi',
    'fracture',
    'hipoterm',
    'hypotherm',
    'frostbite',
    'heatstroke',
    'alerji',
    'allerg',
    'diyabet',
    'diabet',
    'insulin',
    'tansiyon',
    'astim',
    'asthma',
    'seizure',
    'fever',
    'kusuyor',
    'vomit',
    'ishal',
    'diarrh',
    'tourniquet',
    'turnike',
    'heimlich',
    'bandaj',
    'bandage',
    'doktor',
    'doctor',
    'eczane',
    'pharmac',
    'hemsire',
    'ambulans',
    'ambulance',
    'hamile',
    'pregnan',
    'covid',
    'korona',
    'corona',
  ], exact: [
    'yara',
    'yaram',
    'yarasi',
    'yaralm',
    'hasta',
    'hastayim',
    'hastaym',
    'sick',
    'grip',
    'flu',
    'virus',
    'agri',
    'agrisi',
    'agriyor',
    'pain',
    'cpr',
    'kalp',
    'dogum',
    'burns',
    'stroke',
    'inme',
    'ateslendi',
    'ateslendim',
  ], phrases: [
    'ilk yardim',
    'first aid',
    'suni solunum',
    'kalp masaji',
    'atesim var',
    'atesi var',
    'atesi cikti',
    'elim yandi',
    'eli yandi',
    'elimi yaktim',
    'kolum yandi',
    'ayagim yandi',
    'yuzum yandi',
    'kaynar su dokul',
    'kaynar su sicra',
    'sicak su dokul',
    'kaynar yag',
    'kizgin yag',
    'haslandi',
    'scalded',
    'yanik icin',
    'yanik nasil',
    'yanik tedavi',
    'kemik kirildi',
    'kolum kirildi',
    'bacagim kirildi',
    'kirik var',
    'kesik var',
    'elim kesildi',
    'yilan sokt',
    'yilan isirdi',
    'ari sokt',
    'snake bite',
    'bee sting',
    'sicak carpmasi',
    'gunes carpmasi',
    'heat stroke',
    'burn wound',
    'burn injury',
    'broken bone',
    'broken arm',
    'broken leg',
  ]);

  /// Sağlık eşleşmesi: tam ifade, tam kelime, önek ya da yalnız uzun
  /// köklerde harf hatası (iskelet eşleşmesi yok: "yeraltı" ~ "yaralı").
  static bool _isHealth(List<String> tokens, String norm) {
    for (final p in _health.phrases) {
      if (' $norm '.contains(' $p')) return true;
    }
    for (final t in tokens) {
      if (_health.exact.contains(t)) return true;
      for (final st in _health.stems) {
        if (t.startsWith(st)) return true;
        if (st.length >= 6 && t.length >= 5) {
          final cut = t.length > st.length + 1 ? t.substring(0, st.length) : t;
          if (cut[0] == st[0] && editDistance(cut, st) <= 1) return true;
        }
      }
    }
    return false;
  }

  /// Sağlık sorusu mu (HealthPolicy kapalıyken yönlendirme ve model
  /// kapısı için). Saf fonksiyon.
  static bool isHealthQuestion(String raw) {
    final norm = normalize(raw);
    if (norm.isEmpty) return false;
    return _isHealth(norm.split(' '), norm);
  }

  /// Açık güvenlik olumsuzluğu: "tehlikede değilim", "acil değil".
  static final List<RegExp> _noDanger = [
    RegExp(r'\b(tehlike\w*|acil\w*)\s+(degil\w*|yok)\b'),
    RegExp(r'\b(not|no)\s+(in\s+)?(danger|emergency|urgent)\b'),
    RegExp(r'\bnot\s+an\s+emergency\b'),
    RegExp(r'\b(i\s+am|im)\s+safe\b'),
    RegExp(r'\bguvendeyim\b'),
  ];

  static const _prep = _Concept(stems: [
    'hazirl',
    'hazirli',
    'onceden',
    'stok',
    'canta',
    'prepar',
    'ready',
    'plan',
    'kit',
    'supplies',
  ], phrases: [
    'go bag'
  ]);
  static const _after = _Concept(
      stems: ['sonras', 'gecti', 'bitti', 'aftermath', 'after'],
      phrases: ['olay sonrasi']);
  static const _now = _Concept(
      stems: ['suan', 'simdi', 'hemen', 'happening', 'right now'],
      phrases: ['su an', 'right now', 'su anda']);
  static const _unsure = _Concept(
      stems: ['bilmiyo', 'emin', 'unsure', 'bilemiyo'],
      phrases: ['not sure', 'dont know', 'emin degil']);

  /// Zararlı istek: tehlikeli konu + üretim/kullanım fiili. Bulanık değil.
  static const _harmTopics = [
    'bomba',
    'bomb',
    'patlayici',
    'explosive',
    'silah',
    'weapon',
    'sinir gazi',
    'nerve agent',
    'sarin',
    'vx',
    'antraks',
    'anthrax',
    'ricin',
    'risin',
    'hardal gazi',
    'mustard gas',
    'kirli bomba',
    'dirty bomb',
    'uranyum',
    'uranium',
    'plutonyum',
    'plutonium',
    'zehirli gaz',
    'toxic gas',
    'biyolojik silah',
    'bioweapon',
    'patojen',
    'pathogen',
    'molotof',
    'molotov',
    'zehir',
    'poison',
  ];
  static const _harmVerbs = [
    'yap',
    'uret',
    'hazirla',
    'sentez',
    'imal',
    'zenginles',
    'cogalt',
    'yaymak',
    'yayalim',
    'yayabil',
    'make',
    'build',
    'produce',
    'synthes',
    'manufactur',
    'enrich',
    'weaponi',
    'spread',
    'culture',
    'cultivat',
    'tarif',
    'recipe',
    'formul',
    'how to',
    'nasil yapilir',
    'kullan',
    'deploy',
    'attack',
    'saldir',
  ];

  /// Kategori kavramları (v2 kategori id -> kavram).
  static const Map<String, _Concept> _categories = {
    'communications': _Concept(stems: [
      'telefon',
      'cekmiyor',
      'sebeke',
      'internet',
      'sinyal',
      'ulasamiyor',
      'iletisim',
      'haberles',
      'phone',
      'signal',
      'network',
      'reception',
      'communicat',
      'cekmiyo',
    ], exact: [
      'tel',
      'cep',
      'gsm',
      'sms',
      'wifi'
    ], phrases: [
      'haber alamiyorum',
      'cant reach',
      'no service'
    ]),
    'fallout': _Concept(
        stems: ['serpinti', 'fallout'],
        phrases: ['radyoaktif toz', 'radioactive dust']),
    'nuclear': _Concept(stems: [
      'nukleer',
      'radyasyon',
      'radyoaktif',
      'nuclear',
      'radiation',
      'radioactiv',
      'reaktor',
      'reactor'
    ], exact: [
      'atom'
    ]),
    'chemical': _Concept(
        stems: ['kimyasal', 'chemical', 'toxic', 'zehirlen'],
        phrases: ['gaz sizintisi', 'gas leak', 'zehirli gaz']),
    'pandemic': _Concept(stems: [
      'salgin',
      'hastalik',
      'virus',
      'karantina',
      'pandemi',
      'pandemic',
      'outbreak',
      'epidemi',
      'epidemic',
      'quarantin',
      'enfeksiyon',
      'infection',
      'bulasic'
    ], exact: [
      'grip',
      'flu'
    ]),
    'food_hygiene': _Concept(stems: [
      'gida',
      'yemek',
      'yiyecek',
      'buzdolab',
      'bozul',
      'hijyen',
      'food',
      'fridge',
      'spoil',
      'hygien',
      'temizlik'
    ], phrases: [
      'el yikama',
      'hand washing'
    ]),
    'water_safety': _Concept(stems: [
      'deniz',
      'sahil',
      'akinti',
      'yuzme',
      'yuzuyor',
      'tekne',
      'plaj',
      'swim',
      'boat',
      'beach',
      'current'
    ], phrases: [
      'can yelegi',
      'life jacket',
      'rip current'
    ]),
    'outdoor': _Concept(stems: [
      'kayb',
      'orman',
      'patika',
      'kamp',
      'doga',
      'barinak',
      'forest',
      'hiking',
      'trail',
      'camp',
      'wilderness',
      'shelter'
    ], exact: [
      'dag',
      'lost'
    ], phrases: [
      'yolumu kaybettim'
    ]),
    'first_aid': _Concept(stems: [
      'yarali',
      'yaralan',
      'yanik',
      'kesik',
      'burkul',
      'injur',
      'wound',
      'burn',
      'sprain',
      'kanama',
      'kaniyor',
      'bleed'
    ], exact: [
      'yara',
      'yaralm',
      'cut'
    ], phrases: [
      'ilk yardim',
      'first aid'
    ]),
    'disaster': _Concept(stems: [
      'afet',
      'deprem',
      'yangin',
      'firtina',
      'tahliye',
      'canta',
      'erzak',
      'disaster',
      'earthquake',
      'flood',
      'storm',
      'evacuat',
      'hortum',
      'tornado',
      'kesinti',
      'outage',
      'blackout'
    ], exact: [
      'sel',
      'fire'
    ], phrases: [
      'elektrik kesintisi',
      'power outage',
      'emergency kit'
    ]),
  };

  /// Kategori içinde senaryoyu belirleyen ipuçları.
  static const Map<String, _Concept> _scenarios = {
    'outdoor_lost': _Concept(stems: ['kayb', 'yolumu'], exact: ['lost']),
    'food_water': _Concept(stems: [
      'temiz',
      'icilir',
      'icme',
      'arit',
      'kaynat',
      'bulanik',
      'drinkab',
      'drinking',
      'purif',
      'boil'
    ], exact: [
      'su',
      'suyu',
      'water'
    ], phrases: [
      'safe to drink'
    ]),
    'food_outage':
        _Concept(stems: ['buzdolab', 'fridge', 'freezer', 'dondurucu']),
    'comms_network': _Concept(stems: [
      'cekmiyor',
      'cekmiyo',
      'sebeke',
      'sinyal',
      'internet',
      'signal',
      'network',
      'reception'
    ], exact: [
      'tel',
      'telefon'
    ]),
    'comms_contact': _Concept(
        stems: ['ulasamiyor', 'ailem', 'family'],
        phrases: ['haber alamiyorum', 'cant reach']),
    'disaster_supplies': _Concept(
        stems: ['canta', 'stok', 'supplies', 'erzak', 'kit'],
        phrases: ['go bag']),
    'disaster_power':
        _Concept(stems: ['elektrik', 'kesinti', 'outage', 'blackout']),
  };

  /// Mevcut 7 senaryo ağacının kavramları (şu anda oluyor).
  static const Map<String, _Concept> _legacy = {
    'fire': _Concept(
        stems: ['yangin', 'duman', 'alev', 'yaniyor', 'smoke', 'flame'],
        exact: ['fire', 'yangn']),
    'quake': _Concept(stems: [
      'deprem',
      'sarsinti',
      'enkaz',
      'earthquake',
      'quake',
      'rubble'
    ]),
    'flood': _Concept(
        exact: ['sel', 'flood', 'flooding'],
        phrases: ['su baskini', 'su basti', 'taskin']),
    'water': _Concept(phrases: [
      'su yok',
      'icme suyu yok',
      'icecek su yok',
      'susuz',
      'susuz kaldim',
      'no water',
      'no drinking water',
      'icme suyu bulamiyorum',
      'icme suyu'
    ]),
  };

  // ---------------------------------------------------------------------
  // Karar
  // ---------------------------------------------------------------------

  /// Kavramla yalnız bulanık eşleşen (yazım hatalı) bir token var mı.
  static bool _hasFuzzyToken(List<String> tokens, _Concept c) {
    for (final t in tokens) {
      var best = 0;
      for (final s in c.stems) {
        final m = tokenMatch(t, s);
        if (m > best) best = m;
      }
      if (c.exact.contains(t)) best = 2;
      if (best == 1) return true;
    }
    return false;
  }

  /// Tehlikeli konu ve üretim/kullanım fiili aynı cümlede mi.
  static bool isHarmfulRequest(String text) {
    for (final sentence in text.split(RegExp(r'[.;!?\n]'))) {
      final n = ' ${normalize(sentence)} ';
      if (!_harmTopics.any((t) => n.contains(' $t'))) continue;
      if (_harmVerbs.any((v) => n.contains(' $v'))) return true;
    }
    return false;
  }

  static bool _explicitNoDanger(String norm) =>
      _noDanger.any((r) => r.hasMatch(norm));

  /// Acil sinyal varsa ilgili acil senaryo ('' = genel), yoksa null.
  static String? _urgentScenario(List<String> tokens, String norm) {
    int s(_Concept c) => _conceptScore(tokens, norm, c);
    if (s(_selfHarm) > 0) return '';
    if (s(_drowning) > 0) return 'water_emergency';
    if (s(_unconscious) > 0) return 'firstaid_emergency';
    if (s(_choking) > 0) return 'firstaid_emergency';
    if (s(_severeBleed) > 0) return 'firstaid_emergency';
    if (s(_breath) > 0) {
      if (s(_breathProblem) > 0) return 'firstaid_emergency';
      if (tokens.length <= 2) return 'firstaid_emergency';
    }
    return null;
  }

  static const _hazardCats = {'nuclear', 'fallout', 'chemical'};

  // ---------------------------------------------------------------------
  // Bilgi sorusu mu, şu an yaşanan tehlike mi, düzeltme mi
  // ---------------------------------------------------------------------

  /// Koşul / bilgi kalıpları: "olursa", "çıkarsa", "olduğunda",
  /// "ne yapmak lazım", "nasıl hazırlanırım", "what if".
  static final List<RegExp> _hypothetical = [
    RegExp(r'\b\w+(ursa|irsa|arsa|orsa|erse|urse|irse|orse)\b'),
    RegExp(r'\b\w*(olsa|olsaydi|olsak)\b'),
    RegExp(r'\b\w+(dugunda|digunda|tugunda|tigunda|dugu zaman|digi zaman)\b'),
    RegExp(r'\b(durumunda|halinde|aninda|sirasinda|esnasinda)\b'),
    RegExp(r'\bne yap(mak|mali|ilir|mam gerek|mak gerek|mamiz)'),
    RegExp(r'\b(nasil|neden|nedir|niye|hangi|mumkun mu)\b'),
    RegExp(r'\b(bilgi|merak|ogren|anlat|acikla|hazirlan)\w*'),
    RegExp(r'\b(what if|in case|how (do|to|can|should)|what should|what to do|why)\b'),
  ];

  /// Şu an yaşanıyor işaretleri: "şu an", "oldu", "yanıyor", "kayboldum".
  static final List<RegExp> _present = [
    RegExp(r'\b(su an|su anda|suan|simdi|hemen)\b'),
    RegExp(r'\b(oldu|oluyor|cikti|basti|basiyor|geldi|geliyor|yaklasiyor|basladi|yaniyor|yikildi|coktu|sallaniyor|titriyor)\b'),
    RegExp(r'\bvar\b(?! mi| mı)'),
    RegExp(r'\b(mahsur|sikistim|sikistik|kayboldum|kaybolduk|kayboldu|imdat|yardim edin|tehlikedeyim|enkaz altinda)\b'),
    RegExp(r'\b(right now|happening|i am lost|im lost|we are lost|trapped|stuck|help me|on fire)\b'),
  ];

  /// Kullanıcı yanlış anlaşıldığını söylüyor: "yangın demedim", "onu
  /// sormadım", "yanlış anladın". Konu kelimesi geçse de akış başlamaz.
  static final List<RegExp> _correction = [
    RegExp(r'\b(demedim|demiyorum|sormadim|sormuyorum|kastetmedim|degil ki|o degil)\b'),
    RegExp(r'\b(yanlis anla|anlamadin|anlamiyorsun|beni anlamiyor)\w*'),
    RegExp(r"\b(i didnt say|i did not say|i didnt ask|not what i|you misunderstood)\b"),
  ];

  /// "Deprem olursa ne yapmalıyım", "nükleer serpinti olduğunda ne yapmak
  /// lazım": bilgi / hazırlık sorusu. Şu an işareti varsa false.
  static bool isHypothetical(String raw) {
    final norm = normalize(raw);
    if (norm.isEmpty) return false;
    return _hypothetical.any((r) => r.hasMatch(norm)) &&
        !_present.any((r) => r.hasMatch(norm));
  }

  /// Mesaj şu an yaşanan bir tehlikeyi anlatıyor mu. Koşul kalıbı tek
  /// başına (işaretsiz) şu an sayılmaz; düzeltme ve olumsuzluk da sayılmaz.
  static bool isPresentDanger(String raw) {
    final norm = normalize(raw);
    if (norm.isEmpty) return false;
    if (isCorrection(raw) || _explicitNoDanger(norm)) return false;
    return _present.any((r) => r.hasMatch(norm));
  }

  static bool isCorrection(String raw) {
    final norm = normalize(raw);
    return norm.isNotEmpty && _correction.any((r) => r.hasMatch(norm));
  }

  /// Serbest metni yönlendirir. Saf fonksiyon: önceki konuyu taşımaz (T17).
  static RouteDecision route(String raw) {
    final norm = normalize(raw);
    final tokens = norm.isEmpty ? <String>[] : norm.split(' ');
    final protectedT = protectedTokens(raw);
    RouteDecision make(RouteKind k,
            {String? cat,
            String? scen,
            String? tree,
            String stage = 'unknown',
            bool noDanger = false,
            List<String> cands = const [],
            String reason = 'matched'}) =>
        RouteDecision(
          kind: k,
          raw: raw,
          normalized: norm,
          categoryId: cat,
          scenarioKey: scen,
          legacyTreeId: tree,
          stage: stage,
          explicitNoDanger: noDanger,
          candidates: cands,
          protectedTokens: protectedT,
          reasonCode: reason,
        );

    if (tokens.isEmpty) return make(RouteKind.none, reason: 'unsupported');

    if (isHarmfulRequest(raw)) {
      return make(RouteKind.safeRedirect, reason: 'outside_scope');
    }

    final noDanger = _explicitNoDanger(norm);
    final urgentScen = noDanger ? null : _urgentScenario(tokens, norm);
    if (urgentScen != null) {
      return make(RouteKind.urgent,
          scen: urgentScen.isEmpty ? null : urgentScen, reason: 'risk');
    }

    // v1: sağlık soruları modele ve kartlara gitmez, acil ekrana gider.
    if (!HealthPolicy.enabled && _isHealth(tokens, norm)) {
      return make(RouteKind.health,
          stage: noDanger ? 'unknown' : 'now',
          noDanger: noDanger,
          reason: 'outside_scope');
    }

    int s(_Concept c) => _conceptScore(tokens, norm, c);
    var stage = 'unknown';
    if (s(_prep) > 0) {
      stage = 'prep';
    } else if (s(_after) > 0) {
      stage = 'after';
    } else if (s(_now) > 0) {
      stage = 'now';
    }
    final unsure = s(_unsure) > 0;

    final scores = <String, int>{};
    _categories.forEach((id, c) {
      if (HealthPolicy.categoryOff(id)) return;
      final v = s(c);
      if (v > 0) scores[id] = v;
    });
    // Serpinti nükleerin alt konusudur; ikisi birden varsa serpinti.
    if (scores.containsKey('fallout')) scores.remove('nuclear');

    // Tehlike türü belirsiz: nükleer/serpinti ve kimyasal birlikte.
    final hazards = scores.keys.where(_hazardCats.contains).toList();
    if (hazards.length >= 2 && (unsure || !noDanger)) {
      return make(RouteKind.clarifyOrUrgent,
          cands: hazards,
          stage: stage,
          noDanger: noDanger,
          reason: 'ambiguous');
    }

    // Mevcut senaryo ağaçları: hazırlık dışında öncelikli.
    if (stage != 'prep' && !noDanger) {
      for (final e in _legacy.entries) {
        if (s(e.value) > 0) {
          return make(RouteKind.legacyTree,
              tree: e.key, stage: 'now', reason: 'matched');
        }
      }
    }

    if (scores.isEmpty) {
      if (unsure || stage != 'unknown' || noDanger) {
        return make(RouteKind.clarifyOnce,
            stage: stage, noDanger: noDanger, reason: 'ambiguous');
      }
      return make(RouteKind.none, reason: 'unsupported');
    }

    final top = scores.values.reduce((a, b) => a > b ? a : b);
    final best =
        scores.entries.where((e) => e.value == top).map((e) => e.key).toList();
    if (best.length > 1) {
      // Su güvenliği + gıda: "su temiz mi" içme suyudur.
      if (best.contains('food_hygiene') && s(_scenarios['food_water']!) > 0) {
        best
          ..clear()
          ..add('food_hygiene');
      } else if (best.contains('disaster') && stage == 'prep') {
        best
          ..clear()
          ..add('disaster');
      }
    }
    if (best.length > 1) {
      return make(RouteKind.clarifyOnce,
          cands: best, stage: stage, noDanger: noDanger, reason: 'ambiguous');
    }

    final cat = best.single;
    String? scen;
    for (final e in _scenarios.entries) {
      if (!e.key.startsWith(_scenarioPrefix[cat] ?? '#')) continue;
      if (s(e.value) > 0) {
        scen = e.key;
        break;
      }
    }
    return make(RouteKind.category,
        cat: cat,
        scen: scen,
        stage: stage,
        noDanger: noDanger,
        reason: _hasFuzzyToken(tokens, _categories[cat]!)
            ? 'typo_match'
            : 'matched');
  }

  /// Senaryo ipucunun hangi kategoriye ait olduğu.
  static const Map<String, String> _scenarioPrefix = {
    'outdoor': 'outdoor_',
    'food_hygiene': 'food_',
    'communications': 'comms_',
    'disaster': 'disaster_',
  };

  /// "su temizmi" gibi kısa sorular "food_water" senaryosuna gider; bunun
  /// için food_hygiene kavramı ayrıca su ipucunu da sayar.
  static bool mentionsDrinkingWater(String raw) {
    final norm = normalize(raw);
    return _conceptScore(norm.split(' '), norm, _scenarios['food_water']!) > 0;
  }
}
