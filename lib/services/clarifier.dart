/// Kısa ve belirsiz mesajlar için netleştirme sorusu ("su", "ateş", "nkler").
///
/// Tek kelimelik bir mesajda uzun bir rehber dökmek yerine önce ne lazım
/// olduğunu sorar. Seçenekler tam bir soru olarak yeniden gönderilir
/// (`v2:ask:` anahtarı). Model gerekmez.
library;

import '../models/survey_tree.dart';
import 'intent_router.dart';

class ClarifyTopic {
  final String id;
  final List<String> keys; // normalize edilmiş anahtar kelimeler
  final String labelTr;
  final String labelEn;

  /// (Türkçe etiket, İngilizce etiket, Türkçe soru, İngilizce soru)
  final List<(String, String, String, String)> options;

  const ClarifyTopic(this.id, this.keys, this.labelTr, this.labelEn,
      this.options);
}

class Clarifier {
  Clarifier._();

  static const askPrefix = 'v2:ask:';

  static const List<ClarifyTopic> topics = [
    ClarifyTopic('water', ['su', 'water', 'icme suyu', 'sular'], 'Su', 'Water', [
      ('İçme suyu bulma', 'Finding drinking water',
          'İçme suyu nasıl bulurum?', 'How do I find drinking water?'),
      ('Suyu temizleme', 'Purifying water', 'Suyu nasıl temizlerim?',
          'How do I purify water?'),
      ('Su depolama', 'Storing water', 'Acil durum için su nasıl depolanır?',
          'How do I store water for emergencies?'),
      ('Sel / su baskını', 'Flood', 'Sel geliyor ne yapmalıyım?',
          'A flood is coming, what should I do?'),
    ]),
    ClarifyTopic('fire', ['ates', 'fire', 'alev', 'ates yakmak'], 'Ateş',
        'Fire', [
      ('Ateş yakma', 'Making a fire', 'Kamp ateşi nasıl yakılır?',
          'How do I make a campfire?'),
      ('Yangın çıktı', 'There is a fire', 'Evde yangın çıktı',
          'There is a fire in the house'),
      ('Orman yangını', 'Wildfire', 'Orman yangını yaklaşıyor ne yapmalıyım?',
          'A wildfire is approaching, what should I do?'),
    ]),
    ClarifyTopic('nuclear', ['nukleer', 'nuclear', 'radyasyon', 'radiation'],
        'Nükleer', 'Nuclear', [
      ('Nükleer patlama / saldırı', 'Nuclear blast',
          'Nükleer patlama olursa ne yapmalıyım?',
          'What should I do after a nuclear blast?'),
      ('Santral kazası', 'Power plant accident',
          'Nükleer santral kazasında ne yapmalıyım?',
          'What should I do in a nuclear plant accident?'),
      ('Sığınak ve hazırlık', 'Shelter and preparation',
          'Radyasyona karşı nasıl hazırlanırım?',
          'How do I prepare for radiation?'),
    ]),
    ClarifyTopic('food', ['yemek', 'gida', 'food', 'yiyecek', 'erzak'],
        'Yiyecek', 'Food', [
      ('Erzak hazırlama', 'Stocking food', 'Acil durum için hangi erzakı stoklamalıyım?',
          'What food should I stock for emergencies?'),
      ('Elektrik kesintisinde gıda', 'Food in a power cut',
          'Elektrik kesildi, buzdolabındaki yiyecekler ne olacak?',
          'The power is out, what about the food in the fridge?'),
      ('Doğada yiyecek', 'Food in the wild', 'Doğada güvenli yiyecek nasıl bulunur?',
          'How do I find safe food in the wild?'),
    ]),
    ClarifyTopic('shelter', ['barinak', 'siginak', 'shelter', 'cadir'],
        'Barınak', 'Shelter', [
      ('Doğada barınak', 'Shelter outdoors', 'Doğada barınak nasıl yapılır?',
          'How do I build a shelter outdoors?'),
      ('Evde güvenli oda', 'Safe room at home', 'Evde güvenli oda nasıl hazırlanır?',
          'How do I prepare a safe room at home?'),
      ('Soğukta ısınma', 'Staying warm', 'Soğukta barınakta nasıl ısınırım?',
          'How do I stay warm in a shelter?'),
    ]),
    ClarifyTopic('power', ['elektrik', 'power', 'kesinti', 'blackout'],
        'Elektrik', 'Power', [
      ('Elektrik kesildi', 'Power is out', 'Elektrik kesildi ne yapmalıyım?',
          'The power is out, what should I do?'),
      ('Telefonu şarjda tutma', 'Keeping the phone charged',
          'Elektrik yokken telefonumu nasıl şarjda tutarım?',
          'How do I keep my phone charged without power?'),
      ('Hazırlık', 'Preparation', 'Uzun elektrik kesintisine nasıl hazırlanırım?',
          'How do I prepare for a long power outage?'),
    ]),
    ClarifyTopic('quake', ['deprem', 'earthquake', 'sarsinti'], 'Deprem',
        'Earthquake', [
      ('Şu an deprem oluyor', 'Shaking now', 'Şu an deprem oluyor',
          'An earthquake is happening now'),
      ('Deprem sonrası', 'After the quake', 'Deprem sonrası ne yapmalıyım?',
          'What should I do after an earthquake?'),
      ('Deprem çantası', 'Go bag', 'Deprem çantasına ne koymalıyım?',
          'What goes in an earthquake go bag?'),
    ]),
  ];

  static int _wordCount(String norm) =>
      norm.isEmpty ? 0 : norm.split(' ').length;

  /// En fazla 2 kelimelik, kendi başına belirsiz mesaj mı?
  static bool isShort(String text) {
    final n = IntentRouter.normalize(text);
    return _wordCount(n) >= 1 && _wordCount(n) <= 2;
  }

  /// Mesajın işaret ettiği konu (tam ya da yazım hatalı eşleşme).
  /// [typo] true ise eşleşme tahmindir ("X mi demek istedin?").
  static (ClarifyTopic, bool)? match(String text) {
    final n = IntentRouter.normalize(text);
    if (_wordCount(n) == 0 || _wordCount(n) > 2) return null;
    for (final t in topics) {
      if (t.keys.contains(n)) return (t, false);
      for (final tok in n.split(' ')) {
        if (t.keys.contains(tok)) return (t, false);
      }
    }
    // Yazım hatası: harf uzaklığı ya da sessiz harf iskeleti.
    String skel(String s) => s.replaceAll(RegExp(r'[aeiou]'), '');
    for (final tok in n.split(' ')) {
      if (tok.length < 3) continue;
      for (final t in topics) {
        for (final k in t.keys) {
          if (k.contains(' ') || k.length < 4) continue;
          final limit = k.length >= 7 ? 2 : 1;
          if (IntentRouter.editDistance(tok, k) <= limit ||
              (skel(tok).length >= 3 &&
                  (skel(k).startsWith(skel(tok)) ||
                      IntentRouter.editDistance(skel(tok), skel(k)) <= 1))) {
            return (t, true);
          }
        }
      }
    }
    return null;
  }

  static SurveyNode nodeFor(ClarifyTopic t, {required bool typo}) {
    final qTr = typo
        ? '"${t.labelTr}" mi demek istedin? Ne lazım?'
        : '${t.labelTr} ile ilgili ne lazım?';
    final qEn = typo
        ? 'Did you mean "${t.labelEn}"? What do you need?'
        : 'What do you need about ${t.labelEn.toLowerCase()}?';
    return SurveyNode(
      questionTr: qTr,
      questionEn: qEn,
      options: [
        for (final o in t.options)
          SurveyOption(labelTr: o.$1, labelEn: o.$2, answerKey: '$askPrefix${o.$3}|${o.$4}'),
      ],
      skipAnswerKey: '$askPrefix${t.options.first.$3}|${t.options.first.$4}',
    );
  }

  /// `v2:ask:tr|en` anahtarından dile göre soru.
  static String? questionFromKey(String key, String lang) {
    if (!key.startsWith(askPrefix)) return null;
    final parts = key.substring(askPrefix.length).split('|');
    return lang == 'en' && parts.length > 1 ? parts[1] : parts[0];
  }
}
