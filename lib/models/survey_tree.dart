import 'package:material_ui/material_ui.dart';

/// Hızlı seçim butonları ve anket ağacı.
/// Kaynak: docs/design/survey_tree.json. Akış: senaryo -> 1-2 soru -> özel cevap.
/// Cevap metinleri skill dosyası formatındadır (▲ » ◆), StructuredResponse ile çizilir.

class QuickPick {
  final String id; // anket ağacı anahtarı
  final String code; // askeri kod etiketi
  final String labelTr;
  final String labelEn;
  final String questionTr;
  final String questionEn;
  final bool urgent;
  final String skillId; // SkillRouter dosya id'si
  final IconData icon;

  const QuickPick({
    required this.id,
    required this.code,
    required this.labelTr,
    required this.labelEn,
    required this.questionTr,
    required this.questionEn,
    required this.urgent,
    required this.skillId,
    required this.icon,
  });

  String label(String lang) => lang == 'en' ? labelEn : labelTr;
  String question(String lang) => lang == 'en' ? questionEn : questionTr;
}

class SurveyOption {
  final String labelTr;
  final String labelEn;
  final SurveyNode? next;
  final String? answerKey;

  const SurveyOption({
    required this.labelTr,
    required this.labelEn,
    this.next,
    this.answerKey,
  });

  String label(String lang) => lang == 'en' ? labelEn : labelTr;
}

class SurveyNode {
  final String questionTr;
  final String questionEn;
  final List<SurveyOption> options;

  /// "Bilmiyorum" için açık hedef. Verilmezse ilk seçenek kullanılır.
  final String? skipAnswerKey;

  const SurveyNode({
    required this.questionTr,
    required this.questionEn,
    required this.options,
    this.skipAnswerKey,
  });

  String question(String lang) => lang == 'en' ? questionEn : questionTr;

  /// "Bilmiyorum" için en güvenli varsayılan dal: her seviyede ilk seçenek.
  String defaultAnswerKey() {
    if (skipAnswerKey != null) return skipAnswerKey!;
    final first = options.first;
    if (first.answerKey != null) return first.answerKey!;
    return first.next!.defaultAnswerKey();
  }
}

class SurveyAnswer {
  final String urgent;
  final List<String> steps;
  final String important;

  const SurveyAnswer({
    required this.urgent,
    required this.steps,
    required this.important,
  });

  /// Skill dosyası formatı; parsed_response.dart bunu bloklara ayırır.
  String toSkillText() {
    final buf = StringBuffer();
    buf.writeln('▲ ACİL: $urgent');
    buf.writeln();
    buf.writeln('» PROTOKOL:');
    for (var i = 0; i < steps.length; i++) {
      buf.writeln('${(i + 1).toString().padLeft(2, '0')}. ${steps[i]}');
    }
    buf.writeln();
    buf.writeln('◆ KRİTİK:');
    buf.writeln('- $important');
    return buf.toString().trim();
  }
}

class SurveyTrees {
  SurveyTrees._();

  static const List<QuickPick> picks = [
    QuickPick(
        id: 'fire',
        code: 'YNG-01',
        labelTr: 'Yangın',
        labelEn: 'Fire',
        questionTr: 'Yangın çıktı, ne yapmalıyım?',
        questionEn: 'There is a fire, what do I do?',
        urgent: false,
        skillId: 'fire',
        icon: Icons.local_fire_department_outlined),
    QuickPick(
        id: 'quake',
        code: 'DPR-02',
        labelTr: 'Deprem / enkaz',
        labelEn: 'Earthquake / rubble',
        questionTr: 'Deprem oldu, ne yapmalıyım?',
        questionEn: 'Earthquake, what do I do?',
        urgent: false,
        skillId: 'earthquake',
        icon: Icons.vibration),
    QuickPick(
        id: 'flood',
        code: 'SEL-03',
        labelTr: 'Sel / su baskını',
        labelEn: 'Flood',
        questionTr: 'Sel geldi, ne yapmalıyım?',
        questionEn: 'Flooding, what do I do?',
        urgent: false,
        skillId: 'flood',
        icon: Icons.waves),
    QuickPick(
        id: 'lost',
        code: 'KYP-04',
        labelTr: 'Kayboldum',
        labelEn: 'I am lost',
        questionTr: 'Doğada kayboldum, ne yapmalıyım?',
        questionEn: 'I am lost in the wild, what do I do?',
        urgent: false,
        skillId: 'lost_wilderness',
        icon: Icons.explore_outlined),
    QuickPick(
        id: 'water',
        code: 'SU-05',
        labelTr: 'İçme suyu yok',
        labelEn: 'No drinking water',
        questionTr: 'İçme suyu bulamıyorum, ne yapmalıyım?',
        questionEn: 'No drinking water, what do I do?',
        urgent: false,
        skillId: 'water',
        icon: Icons.local_drink_outlined),
  ];

  /// Boot terminali satırları (survey_tree.json boot_lines_tr).
  static const List<String> bootLinesTr = [
    '> SENTINEL ÇEKİRDEĞİ YÜKLENDİ ........ OK',
    '> VERİ CİHAZDA · İNTERNET GEREKMEZ ... OK',
    '> OPERATÖR BAĞLANDI',
    '> durum bildir: kılavuzdan işaretle veya yaz_',
  ];

  static const List<String> bootLinesEn = [
    '> SENTINEL CORE LOADED ............. OK',
    '> DATA ON DEVICE · NO INTERNET NEEDED OK',
    '> OPERATOR CONNECTED',
    '> report status: mark the guide or type_',
  ];

  static List<String> bootLines(String lang) =>
      lang == 'en' ? bootLinesEn : bootLinesTr;

  static QuickPick? pickById(String id) {
    for (final p in picks) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Cevap anahtarının ait olduğu ağaç (ör. 'fire_exit' -> 'fire').
  static String? treeIdForAnswer(String answerKey) {
    bool walk(SurveyNode n) => n.options.any(
        (o) => o.answerKey == answerKey || (o.next != null && walk(o.next!)));
    for (final e in trees.entries) {
      if (walk(e.value)) return e.key;
    }
    return null;
  }

  /// Skill id -> anket ağacı. Sağlık ağaçları v1'de yok (HealthPolicy).
  static String? treeIdForSkill(String skillId, String text) {
    switch (skillId) {
      case 'earthquake':
        return 'quake';
      case 'fire':
        return 'fire';
      case 'flood':
        return 'flood';
      case 'lost_wilderness':
        return 'lost';
      case 'water':
        return 'water';
      default:
        return null;
    }
  }

  /// Serbest metni muhafazakâr anahtar kelime kurallarıyla senaryoya bağlar.
  /// Emin olmadığında null döner; o zaman normal akış (router + model) çalışır.
  static String? routeText(String text) {
    final t = ' ${_normalize(text)} ';
    const rules = <String, List<String>>{
      'fire': [
        'yangin',
        'yangn',
        'duman',
        'alev',
        'yaniyor',
        'fire',
        'smoke',
        'flame'
      ],
      'quake': [
        'deprem',
        'deprm',
        'sarsinti',
        'enkaz',
        'earthquake',
        'quake',
        'rubble'
      ],
      'flood': [' sel ', 'su baskini', 'taskin', 'flood'],
      'lost': ['kayb', 'yolumu', ' lost ', 'stranded'],
      'water': [
        'su yok',
        'susuz',
        'icme suyu',
        'icecek su',
        'drinking water',
        'no water'
      ],
    };
    for (final entry in rules.entries) {
      for (final kw in entry.value) {
        if (t.contains(kw)) return entry.key;
      }
    }
    return null;
  }

  static String _normalize(String input) {
    var s = input.toLowerCase();
    const map = {
      'ı': 'i',
      'İ': 'i',
      'ğ': 'g',
      'ü': 'u',
      'ş': 's',
      'ö': 'o',
      'ç': 'c'
    };
    map.forEach((k, v) => s = s.replaceAll(k, v));
    return s
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static const Map<String, SurveyNode> trees = {
    'fire': SurveyNode(
      questionTr: 'Yangın nerede?',
      questionEn: 'Where is the fire?',
      options: [
        SurveyOption(
          labelTr: 'Bina içi',
          labelEn: 'Inside a building',
          next: SurveyNode(
            questionTr: 'Çıkış yolun açık mı?',
            questionEn: 'Is your exit clear?',
            options: [
              SurveyOption(
                labelTr: 'Açık, çıkabilirim',
                labelEn: 'Clear, I can get out',
                answerKey: 'fire_exit',
              ),
              SurveyOption(
                labelTr: 'Mahsur kaldım',
                labelEn: 'I am trapped',
                answerKey: 'fire_trapped',
              ),
              SurveyOption(
                labelTr: 'Emin değilim',
                labelEn: 'Not sure',
                answerKey: 'fire_exit',
              ),
            ],
          ),
        ),
        SurveyOption(
          labelTr: 'Orman / arazi',
          labelEn: 'Forest / wildland',
          answerKey: 'fire_wild',
        ),
        SurveyOption(
          labelTr: 'Araç',
          labelEn: 'Vehicle',
          answerKey: 'fire_car',
        ),
        SurveyOption(
          labelTr: 'Mutfak / küçük',
          labelEn: 'Kitchen / small',
          answerKey: 'fire_kitchen',
        ),
      ],
    ),
    'quake': SurveyNode(
      questionTr: 'Şu an neredesin?',
      questionEn: 'Where are you right now?',
      options: [
        SurveyOption(
          labelTr: 'Bina içinde',
          labelEn: 'Inside a building',
          next: SurveyNode(
            questionTr: 'Sarsıntı devam ediyor mu?',
            questionEn: 'Is it still shaking?',
            options: [
              SurveyOption(
                labelTr: 'Evet, sallanıyor',
                labelEn: 'Yes, still shaking',
                answerKey: 'quake_shaking',
              ),
              SurveyOption(
                labelTr: 'Bitti',
                labelEn: 'It stopped',
                answerKey: 'quake_after',
              ),
            ],
          ),
        ),
        SurveyOption(
          labelTr: 'Dışarıda',
          labelEn: 'Outside',
          answerKey: 'quake_outside',
        ),
        SurveyOption(
          labelTr: 'Enkaz altındayım',
          labelEn: 'Under rubble',
          answerKey: 'quake_trapped',
        ),
        SurveyOption(
          labelTr: 'Araçtayım',
          labelEn: 'In a car',
          answerKey: 'quake_car',
        ),
      ],
    ),
    'flood': SurveyNode(
      questionTr: 'Neredesin?',
      questionEn: 'Where are you?',
      options: [
        SurveyOption(
          labelTr: 'Evde',
          labelEn: 'At home',
          answerKey: 'flood_home',
        ),
        SurveyOption(
          labelTr: 'Araçta',
          labelEn: 'In a car',
          answerKey: 'flood_car',
        ),
        SurveyOption(
          labelTr: 'Yürüyerek dışarıda',
          labelEn: 'On foot outside',
          answerKey: 'flood_foot',
        ),
      ],
    ),
    'lost': SurveyNode(
      questionTr: 'Ne kadar süredir kayıpsın?',
      questionEn: 'How long have you been lost?',
      options: [
        SurveyOption(
          labelTr: 'Az önce fark ettim',
          labelEn: 'Just realized',
          answerKey: 'lost_fresh',
        ),
        SurveyOption(
          labelTr: 'Saatlerdir',
          labelEn: 'For hours',
          next: SurveyNode(
            questionTr: 'Telefon şarjı?',
            questionEn: 'Phone battery?',
            options: [
              SurveyOption(
                labelTr: 'Var',
                labelEn: 'Charged',
                answerKey: 'lost_long_phone',
              ),
              SurveyOption(
                labelTr: 'Az ya da yok',
                labelEn: 'Low or dead',
                answerKey: 'lost_long_nophone',
              ),
            ],
          ),
        ),
        SurveyOption(
          labelTr: 'Gece oluyor',
          labelEn: 'Night is coming',
          answerKey: 'lost_night',
        ),
      ],
    ),
    'water': SurveyNode(
      questionTr: 'Elinde ne var?',
      questionEn: 'What do you have?',
      options: [
        SurveyOption(
          labelTr: 'Ateş veya ocak',
          labelEn: 'Fire or stove',
          answerKey: 'water_boil',
        ),
        SurveyOption(
          labelTr: 'Çamaşır suyu',
          labelEn: 'Household bleach',
          answerKey: 'water_bleach',
        ),
        SurveyOption(
          labelTr: 'Hiçbiri',
          labelEn: 'None',
          answerKey: 'water_none',
        ),
      ],
    ),
  };

  // TODO(en): 28 cevap şimdilik yalnızca TR; EN dilde de TR metin gösterilir.
  static const Map<String, SurveyAnswer> answers = {
    'fire_exit': SurveyAnswer(
      urgent: 'Eşya toplama. Eğilerek hemen çık, acil numarayı dışarıdan ara.',
      steps: [
        'Yere yakın kal; duman yukarıdadır.',
        'Kapıyı açmadan elinin tersiyle yokla; sıcaksa açma, başka çıkış bul.',
        'Asansör yok, merdiven.',
        'Dışarı çıkınca toplanma noktasına git, geri girme.'
      ],
      important: 'Yangın ölümlerinin çoğu alevden değil dumandan.',
    ),
    'fire_trapped': SurveyAnswer(
      urgent:
          'Acil numarayı ara, kat ve oda numaranı söyle. Kapıyı kapat, altını ıslak bezle tıka.',
      steps: [
        'Pencereye git, açık renk bir bez salla.',
        'Yere yakın dur, ağzını ıslak bezle kapat.',
        'Pencereyi sadece dışarıdan duman gelmiyorsa aç.',
        'Bağırmak yerine ritmik vur; sesi daha iyi duyarlar.'
      ],
      important: 'Sıcak kapıyı açma; arkasında alev var.',
    ),
    'fire_wild': SurveyAnswer(
      urgent:
          'Rüzgâra karşı, yangından uzağa; yokuş aşağı ve açık alana hareket et.',
      steps: [
        'Yanmış, kül olmuş alan daha güvenlidir.',
        'Ağzını bezle kapat, yere yakın hava daha temiz.',
        'Dere, göl, kaya gibi yanmayan bir yere ulaş.',
        'Acil numarayı ara, konumunu bildir.'
      ],
      important: 'Yokuş yukarı kaçma; ateş yukarı doğru hızlanır.',
    ),
    'fire_car': SurveyAnswer(
      urgent:
          'Aracı kenara çek, kontağı kapat, hemen çık ve en az 30 metre uzaklaş.',
      steps: [
        'Kaputu açma; oksijen alevi büyütür.',
        'Yolcuları çıkar, trafiğe karşı güvende kal.',
        'Acil numarayı ara.',
        'Patlama riski var, geri dönme.'
      ],
      important: 'Söndürücün varsa sadece küçük alevde ve mesafeden kullan.',
    ),
    'fire_kitchen': SurveyAnswer(
      urgent:
          'Yağ yangınına su dökme. Kapak veya tepsiyle alevi kapat, ocağı kapat.',
      steps: [
        'Alev kapaktan sonra sönmezse mutfağı terk et.',
        'Söndürücü varsa alevin dibine sık.',
        'Pencere açma; oksijen alevi besler.',
        'Kontrol edemiyorsan çık ve acil numarayı ara.'
      ],
      important: 'Yanan tavayı taşıma; dökülür ve yayılır.',
    ),
    'quake_shaking': SurveyAnswer(
      urgent:
          'ÇÖK, KAPAN, TUTUN. Sağlam masanın altına gir, başını iki elinle koru.',
      steps: [
        'Masa yoksa iç duvar köşesine çömel.',
        'Cam, pencere ve ağır dolaptan uzak dur.',
        'Sarsıntı bitene kadar yerinden çıkma.',
        'Kapı eşiği güvenli değildir.'
      ],
      important:
          'Sarsıntı sırasında dışarı koşma; en çok yaralanma bu anda olur.',
    ),
    'quake_after': SurveyAnswer(
      urgent:
          'Ayakkabı giy, gaz kokusu varsa vanayı kapat, binayı merdivenle terk et.',
      steps: [
        'Asansör kullanma.',
        'Dışarıda bina, direk ve cam cephelerden uzak dur.',
        'Artçılar ilk 72 saat sürer; hasarlı binaya girme.',
        'Telefonu sadece acil için kullan, SMS tercih et.'
      ],
      important: 'Kıyıdaysan yüksek yere çık; tsunami riski.',
    ),
    'quake_outside': SurveyAnswer(
      urgent:
          'Binalardan, direklerden ve cam cephelerden uzaklaş, açık alanda çömel.',
      steps: [
        'Düşen parçalara karşı başını koru.',
        'Köprü ve üst geçit altında durma.',
        'Sarsıntı bitince toplanma alanına git.',
        'Hasarlı binalara yaklaşma.'
      ],
      important: 'Araç yolundan uzak dur; sürücüler panikle hareket eder.',
    ),
    'quake_trapped': SurveyAnswer(
      urgent:
          'Bağırma, enerjini koru. Boruya veya duvara düzenli aralıklarla vur.',
      steps: [
        'Ağzını bezle kapat, toz solumayı azalt.',
        'Kibrit ve çakmak kullanma; gaz olabilir.',
        'Telefonun varsa ekranı kapat, pili koru; SMS dene.',
        'Hareket edebiliyorsan yavaşça, yapıyı sarsmadan.'
      ],
      important: 'Düdük varsa 3 kısa ses, bekle, tekrar.',
    ),
    'quake_car': SurveyAnswer(
      urgent:
          'Aracı kenara çek; bina, köprü ve direklerden uzak dur, içinde kal.',
      steps: [
        'Sarsıntı bitene kadar çıkma.',
        'Kopmuş elektrik hattı varsa araçta kal ve yardım bekle.',
        'Devam ederken köprü ve viyadükten kaçın.',
        'Radyodan resmi anonsları dinle.'
      ],
      important: 'Üst geçit altında durma.',
    ),
    'flood_home': SurveyAnswer(
      urgent:
          'En üst kata çık; çatıya çıkmadan tüm seçenekleri dene. Kuru zemindeysen elektriği ana şalterden kes.',
      steps: [
        'Musluk suyu kesilmeden temiz su depola.',
        'Kurtarıcı için pencereden açık renk bez salla.',
        'Bodrum ve alt kata inme.',
        'Radyodan tahliye anonslarını dinle.'
      ],
      important:
          'Sel suyu kanalizasyon taşır; suyla temastan kaçın, sonra elini yıka.',
    ),
    'flood_car': SurveyAnswer(
      urgent: 'Suya giren araçta ilk saniyelerde kemeri çöz, camı aç ve çık.',
      steps: [
        'Cam açılmıyorsa köşesinden sert cisimle kır.',
        'Önce çocuklar, sonra sen.',
        'Araç yüzerken çıkmak, battıktan sonra çıkmaktan kolaydır.',
        'Yüksek zemine yüz veya yürü.'
      ],
      important: '60 cm su arabayı sürükler; su altındaki yola girme.',
    ),
    'flood_foot': SurveyAnswer(
      urgent:
          'Akıntıya girme. 15 cm akan su seni devirebilir. Yüksek zemine çık.',
      steps: [
        'Zorundaysan sağlam sopayla derinliği yokla.',
        'Düşmüş elektrik hattından uzak dur.',
        'Kanalizasyon kapakları açılmış olabilir, dikkatli bas.',
        'Bilmediğin derinlikte geri dön.'
      ],
      important: 'Dön, boğulma: su seviyesi bilinmiyorsa geçme.',
    ),
    'lost_fresh': SurveyAnswer(
      urgent: 'DUR. Olduğun yerde kal, panikle yürüme.',
      steps: [
        'Son emin olduğun noktayı hatırla; görüyorsan ona dön.',
        'Telefonda konum paylaş, acil numarayı ara.',
        'Üçlü işaret: 3 düdük, 3 bağırış.',
        'Patikadan ayrılma.'
      ],
      important: 'Kısa yol arama; kayıpların çoğu kestirmede büyür.',
    ),
    'lost_long_phone': SurveyAnswer(
      urgent:
          'Acil numarayı ara, konumunu paylaş; sonra telefonu uçak moduna al, pili koru.',
      steps: [
        'Açık ve görünür bir alana geç.',
        'Yerinde kal; hareketli hedef zor bulunur.',
        'Su kaynağı ara; aşağı eğime akar.',
        'Parlak renkli eşyayı görünür yere ser.'
      ],
      important: 'Pil %20 altındaysa sadece saatte bir aç ve mesaj at.',
    ),
    'lost_long_nophone': SurveyAnswer(
      urgent: 'Yerinde kal, görünür ol, barınak hazırla.',
      steps: [
        'Açık alanda 3 ateş veya 3 büyük taş işareti yap.',
        'Rüzgâr almayan kuru zemine barınak kur.',
        'Yerden yalıt: dal, yaprak.',
        'Enerjini koru; kısa mesafe dışında dolaşma.'
      ],
      important:
          'Bilmediğin bitki ve mantarı yeme; 3 hafta yemeksiz yaşarsın, zehirle değil.',
    ),
    'lost_night': SurveyAnswer(
      urgent:
          'Karanlıkta ilerleme. Hemen barınak ve ısı: kat kat giyin, yerden yalıt.',
      steps: [
        'Rüzgâra kapalı kuru yer bul.',
        'Ateş yakabiliyorsan küçük ve kontrollü.',
        'Düdük veya ışıkla 3\'lü sinyal ver.',
        'Sabah ışığıyla açık alana geç.'
      ],
      important: 'Gece düşme ve hipotermi en büyük risk.',
    ),
    'water_boil': SurveyAnswer(
      urgent:
          'Suyu süz, tam kaynama noktasında 1 dakika kaynat (2000 m üzeri 3 dakika).',
      steps: [
        'Bez veya filtreyle görünür kiri uzaklaştır.',
        'Soğumasını bekle; iki kap arasında aktararak havalandır.',
        'Kapalı temiz kapta sakla.',
        'Günde en az 2 litre iç.'
      ],
      important: 'Radyatör suyu ve deniz suyu içme.',
    ),
    'water_bleach': SurveyAnswer(
      urgent:
          '1 litreye 2 damla kokusuz çamaşır suyu (bulanıksa 4), karıştır, 30 dakika bekle.',
      steps: [
        'Parfümlü veya katkılı çamaşır suyu kullanma.',
        'Önce bezle süz.',
        'Hafif klor kokusu olmalı; yoksa dozu tekrarla, 15 dakika bekle.',
        'Kapalı kapta sakla.'
      ],
      important:
          'Çamaşır suyu virüs ve bakteriyi öldürür, parazitlerin hepsini değil; mümkünse kaynat.',
    ),
    'water_none': SurveyAnswer(
      urgent:
          'Önce bilinen temiz kaynaklara bak: şofben tankı, buz, sebil, tuvalet rezervuar tankı (kimyasal yoksa).',
      steps: [
        'Yağmur suyu topla, temiz kapta.',
        'Güneşte şeffaf pet şişede 6 saat beklet (kısmi arıtma).',
        'Şüpheli suyu bez katlarından süz.',
        'Koyu idrar görürsen hemen daha fazla iç.'
      ],
      important: 'Süzülmüş su hiç sudan iyidir; kaynatılmış daha iyi.',
    ),
  };
}
