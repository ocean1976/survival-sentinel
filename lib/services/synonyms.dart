/// Arama için eş anlamlı ve halk dili sözlüğü (TR + EN).
///
/// Kullanıcı kartta geçmeyen bir kelimeyle sorduğunda ("zelzele", "su
/// bastı", "naylon poşet") doğru kart ve rehber bölümü bulunsun diye her
/// grup tek bir kanonik köke bağlanır. Aynı eşleme hem içerik (kart,
/// bölüm) hem soru tarafında uygulanır; içerik değiştirilmez.
///
/// Kurallar:
/// * Grup anahtarı kanonik kelimedir; listede onunla aynı şeyi anlatan
///   kelimeler ve yazım biçimleri vardır (aksansız, küçük harf yazılır,
///   normalize edilir).
/// * Çok kelimeli ifadeler (ör. "su basti") önce tek kanonik kelimeye
///   çevrilir.
/// * Tıbbi terimler bilinçli olarak yok (sağlık v1 dışında).
library;

import 'intent_router.dart';

class Synonyms {
  Synonyms._();

  /// Kanonik kelime -> eş anlamlılar / halk dili / İngilizce karşılıklar.
  static const Map<String, List<String>> groups = {
    // --- tehlikeler ---
    'deprem': [
      'zelzele', 'sarsinti', 'sallanti', 'sallaniyor', 'salladi', 'sallandi',
      'yer sarsintisi', 'yer sallaniyor', 'earthquake', 'quake', 'tremor',
      'shaking', 'seismic',
    ],
    'artci': ['artci sarsinti', 'aftershock', 'aftershocks'],
    'enkaz': [
      'gocuk', 'yikinti', 'moloz', 'bina coktu', 'bina yikildi', 'debris',
      'rubble', 'collapsed',
    ],
    'yangin': [
      'alev', 'alevler', 'tutustu', 'kundaklama', 'ates aldi', 'yaniyor',
      'fire', 'blaze', 'flames', 'burning',
    ],
    'orman yangini': ['orman yaniyor', 'makilik yangini', 'wildfire',
        'forest fire', 'bushfire', 'brush fire'],
    'duman': ['dumanli', 'smoke', 'smoky', 'fumes'],
    'sel': [
      'su baskini', 'su basti', 'su basmasi', 'taskin', 'taskın', 'dere tasti',
      'sel suyu', 'sel felaketi', 'flood', 'flooding', 'flash flood',
      'inundation',
    ],
    'tsunami': ['dev dalga', 'deniz cekildi', 'tidal wave'],
    'hortum': ['kasirga', 'tayfun', 'tornado', 'twister', 'hurricane',
        'cyclone', 'typhoon'],
    'firtina': ['bora', 'lodos', 'saganak', 'storm', 'thunderstorm', 'gale'],
    'yildirim': ['simsek', 'yildirim carpmasi', 'lightning', 'thunder'],
    'heyelan': ['toprak kaymasi', 'camur akmasi', 'landslide', 'mudslide'],
    'cig': ['kar kaymasi', 'avalanche', 'avalanches'],
    'yanardag': ['volkan', 'volkanik', 'lav', 'patlama yapan dag', 'volcano',
        'volcanic', 'lava', 'eruption', 'lahar', 'tephra'],
    'nukleer': [
      'atom', 'atom bombasi', 'nukleer savas', 'nukleer saldiri', 'nuke',
      'nuclear', 'atomic', 'nuclear war', 'nuclear attack',
    ],
    'serpinti': ['radyoaktif serpinti', 'radyoaktif toz', 'fallout',
        'radioactive dust'],
    'radyasyon': ['radyoaktif', 'radyoaktivite', 'isinim', 'radiation',
        'radioactive'],
    'kimyasal': ['zehirli gaz', 'zehirli madde', 'chemical', 'toxic',
        'hazmat'],
    'sicak': ['sicak hava dalgasi', 'asiri sicak', 'kavurucu', 'heat',
        'heatwave', 'heat wave', 'extreme heat'],
    'soguk': ['dondurucu', 'ayaz', 'buz gibi', 'cold', 'freezing', 'frost'],
    'kar': ['tipi', 'kar firtinasi', 'snow', 'blizzard', 'snowstorm'],
    'gaz': ['dogalgaz', 'dogal gaz', 'tup', 'gaz kokusu', 'gaz kacagi',
        'gas leak', 'natural gas', 'propane'],
    'karbon': ['karbonmonoksit', 'karbon monoksit', 'soba zehirlenmesi',
        'carbon monoxide'],
    'elektrik': ['cereyan', 'akim', 'elektrik kesintisi', 'karartma',
        'power outage', 'blackout', 'electricity', 'power cut'],
    // --- durumlar ---
    'kaybol': [
      'kayboldum', 'kaybolduk', 'kayip', 'yolumu kaybettim', 'yolumu sasirdim',
      'yonumu kaybettim', 'nerede oldugumu bilmiyorum', 'lost', 'got lost',
      'i am lost', 'disoriented',
    ],
    'mahsur': ['mahsur kaldim', 'sikistim', 'sikisip kaldim', 'kapali kaldim',
        'trapped', 'stuck', 'stranded'],
    'tahliye': ['bosaltma', 'kacis', 'evi terk', 'evacuate', 'evacuation',
        'leave home'],
    'barinak': ['siginak', 'korunak', 'sigınak', 'kulube', 'cadir', 'shelter',
        'hut', 'tent'],
    'yardim': ['imdat', 'kurtarma', 'arama kurtarma', 'help', 'rescue',
        'search and rescue', 'sos'],
    'iletisim': ['telefon cekmiyor', 'sebeke yok', 'kapsama yok', 'ulasamiyorum',
        'arayamiyorum', 'no signal', 'no service', 'cannot call',
        'communication'],
    'isaret': ['sinyal vermek', 'dikkat cekmek', 'signal', 'signaling',
        'flare'],
    'evcil': ['evcil hayvan', 'hayvanim', 'kedi', 'kedim', 'kedimiz',
        'kediler', 'kopek', 'kopegim', 'kopegimiz', 'kopekler', 'pet', 'pets',
        'cat', 'cats', 'dog', 'dogs'],
    'bodrum': ['bodrum kati', 'basement', 'basements', 'mahzen', 'cellar'],
    'kalkan': ['zirh', 'siper', 'shielding', 'shield', 'shielded'],
    // --- zihin (hayatta kalma psikolojisi, klinik değil) ---
    'stres': ['stress', 'stresli', 'stressor', 'stressors', 'gerginlik',
        'gergin', 'bunaldim', 'distress'],
    'korku': ['korkuyorum', 'korktum', 'korkmak', 'kaygi', 'endise',
        'endiseli', 'fear', 'afraid', 'scared', 'anxiety'],
    'panik': ['panikledim', 'panikliyorum', 'panic', 'panicked'],
    'moral': ['morale', 'motivasyon', 'umut', 'umutsuz', 'hope',
        'yalnizlik', 'loneliness', 'olumlu', 'positive attitude', 'psikoloji',
        'psychology'],
    // --- malzemeler ---
    'canta': ['afet cantasi', 'deprem cantasi', 'acil durum cantasi', 'kit',
        'go bag', 'emergency kit', 'bug out bag', 'survival kit'],
    'naylon': ['plastik ortu', 'musamba', 'branda', 'streç', 'strec film',
        'plastic sheeting', 'tarp', 'tarpaulin'],
    'bant': ['koli bandi', 'selobant', 'izole bant', 'bantla', 'duct tape',
        'tape'],
    'poset': ['torba', 'cop torbasi', 'cop poseti', 'cuval', 'garbage bag',
        'trash bag', 'plastic bag'],
    'fener': ['el feneri', 'kafa lambasi', 'isildak', 'flashlight', 'torch',
        'headlamp'],
    'pil': ['batarya', 'powerbank', 'sarj', 'battery', 'batteries',
        'power bank', 'charger'],
    'radyo': ['pilli radyo', 'kurmali radyo', 'radio', 'crank radio'],
    'dudu': ['duduk', 'whistle'],
    'harita': ['kroki', 'map', 'maps'],
    'pusula': ['yon bulma', 'compass'],
    'su': ['icme suyu', 'icecek su', 'damacana', 'water', 'drinking water'],
    'aritma': ['suyu temizleme', 'su aritma', 'kaynatma', 'purify', 'purification',
        'filter water'],
    'yiyecek': ['gida', 'erzak', 'yemek', 'konserve', 'food', 'canned food',
        'rations'],
    'ates yakma': [
        'ates', 'atesi', 'atesin', 'fire starter', 'kamp atesi', 'ates yakmak', 'cakmak', 'kibrit',
        'campfire', 'fire starting', 'matches', 'lighter'],
    'battaniye': ['yorgan', 'uyku tulumu', 'blanket', 'sleeping bag'],
    'dugum': ['dugum atmak', 'baglama', 'knot', 'knots', 'bowline', 'hitch',
        'lashing'],
    'halat': ['ip', 'sicim', 'urgan', 'rope', 'cord', 'cordage', 'paracord'],
    'cira': ['kav', 'tutusturucu', 'tinder', 'kindling'],
    'yon': ['yon bulma', 'kuzey', 'guney', 'north', 'south', 'direction',
        'navigation', 'navigasyon', 'cardinal'],
    'tuzak': ['kapan', 'snare', 'snares', 'trap', 'traps', 'trapping'],
    'balik': ['balik tutmak', 'olta', 'fish', 'fishing'],
    'gunes imbigi': ['solar still'],
  };

  /// Tek kelime biçimi (normalize + kesik kök) -> kanonik kök.
  static final Map<String, String> _word = _buildWords();

  /// Çok kelimeli ifade (normalize) -> kanonik ifade.
  static final List<MapEntry<String, String>> _phrases = _buildPhrases();

  static String _canon(String c) => IntentRouter.normalize(c);

  static Map<String, String> _buildWords() {
    final m = <String, String>{};
    groups.forEach((canon, list) {
      final c = _canon(canon);
      if (c.contains(' ')) return; // çok kelimeli kanonik: yalnız ifade
      for (final v in list) {
        final n = IntentRouter.normalize(v);
        if (n.isEmpty || n.contains(' ')) continue;
        m[stem(n)] = stem(c);
      }
    });
    return m;
  }

  static List<MapEntry<String, String>> _buildPhrases() {
    final out = <MapEntry<String, String>>[];
    groups.forEach((canon, list) {
      final c = _canon(canon);
      final single = c.replaceAll(' ', '');
      for (final v in [canon, ...list]) {
        final n = IntentRouter.normalize(v);
        if (!n.contains(' ')) continue;
        out.add(MapEntry(n, single));
      }
      // Çok kelimeli kanonik ifadenin tek kelimelik biçimleri de aynı köke.
      if (c.contains(' ')) {
        for (final v in list) {
          final n = IntentRouter.normalize(v);
          if (!n.contains(' ')) out.add(MapEntry(n, single));
        }
      }
    });
    // Uzun ifade önce ("cop poseti" / "poseti" çakışmasın).
    out.sort((a, b) => b.key.length.compareTo(a.key.length));
    return out;
  }

  /// Kaba kök: Türkçe ekleri için ilk 5 harf (çanta / çantası, poşet /
  /// poşeti aynı köke düşer).
  /// Çok kelimeli kanonikler ("ormanyangini") kesilmez; yoksa "ormanda"
  /// da "orman" köküne düşüp orman yangını sayılıyordu.
  static String stem(String t) =>
      t.length > 5 && !_joined.contains(t) ? t.substring(0, 5) : t;

  static final Set<String> _joined = {
    for (final k in groups.keys)
      if (k.contains(' ')) IntentRouter.normalize(k).replaceAll(' ', ''),
  };

  /// Normalize edilmiş metindeki çok kelimeli ifadelerin yanına kanonik
  /// kelimeyi ekler (içerik tarafı) ya da ifadeyi onunla değiştirir (soru
  /// tarafı).
  static String phrases(String norm, {required bool replace}) {
    var s = ' $norm ';
    for (final e in _phrases) {
      final k = ' ${e.key} ';
      if (!s.contains(k)) continue;
      s = s.replaceAll(k, replace ? ' ${e.value} ' : '$k${e.value} ');
    }
    return s.trim();
  }

  /// Konu kökleri (tehlike, durum, malzeme): gevşek aramada tek başına
  /// eşleşmeye yetenler. "hava", "durum" gibi genel kelimeler değil.
  static final Set<String> topics = {
    for (final k in groups.keys)
      stem(IntentRouter.normalize(k).replaceAll(' ', '')),
  };

  /// Kökün kanonik karşılığı; yoksa kendisi.
  static String canonical(String stemmed) => _word[stemmed] ?? stemmed;
}
