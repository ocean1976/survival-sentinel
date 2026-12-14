/// Selamlaşma ve günlük sohbet tespiti (model gerektirmez).
///
/// Bu mesajlar acil durum değildir: model kısa ve doğal bir sohbet yanıtı
/// verir, ACİL / PROTOKOL kartı çıkmaz. Tehlike, sağlık ve konu
/// yönlendirmesi her zaman önce çalışır; buraya yalnız onlardan geçen
/// mesajlar gelir.
library;

import 'intent_router.dart';

class SmallTalk {
  SmallTalk._();

  /// Normalize edilmiş (aksansız, küçük harf) sohbet kelimeleri.
  static const Set<String> _words = {
    // selam
    'merhaba', 'merhabalar', 'selam', 'selamlar', 'slm', 'mrb', 'meraba',
    'sa', 'selamunaleykum', 'selamun', 'aleykum', 'aleykumselam',
    'gunaydin', 'iyiaksamlar', 'iyigeceler', 'tunaydin', 'hey', 'alo',
    'hello', 'hi', 'yo', 'morning', 'evening',
    // hal hatır
    'nasilsin', 'nasilsiniz', 'naber', 'nbr', 'napiyorsun', 'naptin',
    'iyiyim', 'iyimisin', 'how', 'are', 'you', 'whats', 'up', 'sup',
    // teşekkür / veda
    'tesekkur', 'tesekkurler', 'tesekkurederim', 'sagol', 'sagolun',
    'eyvallah', 'tsk', 'tskler', 'thanks', 'thank', 'thx', 'ty',
    'gorusuruz', 'hosca', 'kal', 'bye', 'goodbye', 'bb', 'iyi', 'geceler',
    'aksamlar', 'gunler', 'bay',
    // onay / tepki
    'tamam', 'tmm', 'ok', 'okey', 'peki', 'anladim', 'evet', 'hayir',
    'super', 'harika', 'guzel', 'cool', 'nice', 'great', 'haha', 'hehe',
    // kimlik
    'kimsin', 'sen', 'nesin', 'adin', 'ne', 'who', 'what', 'name', 'your',
    'yapabilirsin', 'neler', 'can', 'do',
    'bir', 'de', 'da', 'mi', 'misin', 'abi', 'kanka', 'dostum', 'hocam',
  };

  /// Yazım hatası toleransı için asıl selam kelimeleri (en az 4 harf).
  static const List<String> _anchors = [
    'merhaba', 'selam', 'gunaydin', 'nasilsin', 'tesekkur', 'tesekkurler',
    'sagol', 'gorusuruz', 'hello', 'thanks', 'kimsin', 'naber',
  ];

  /// Hayatta kalma dışı gündelik sohbet ya da konuşmanın kendisine dair
  /// soru: "çok sıkıcı", "futbol sever misin", "bugün günlerde ne",
  /// "hava nasıl olacak", "ilk ne konuşmuştuk". Kaynak aranmaz; model
  /// sohbet geçmişiyle konuşur (telefon testi 2026-12-13: bu mesajlar önceki
  /// konunun sel / nükleer kartlarıyla cevaplanıyordu).
  static bool isCasual(String text) {
    final q = IntentRouter.normalize(text);
    return _casual.hasMatch(q);
  }

  static final RegExp _casual = RegExp(
      r'\b(sikici\w*|sikil\w*|canim sikil\w*|futbol|mac\w*|film\w*|dizi\w*|'
      r'muzik\w*|sarki\w*|oyun oyna\w*|okul\w*|ders\w*|sever mi\w*|'
      r'ne dusunuyorsun|ne var ne yok|nasil gidiyor|'
      r'bugun\w* ne|gunlerde ne|haber\w*|gundem\w*|'
      r'hava (durumu|nasil)\w*|yarin hava\w*|'
      r'konustu\w*|konusmustu\w*|ne dedi\w*|demisti\w*|soylemisti\w*|'
      r'ne sor\w*|sormustu\w*|ilk sordu\w*|what did i ask|'
      r'boring|bored|football|soccer|movie\w*|music|what.?s new|weather|'
      r'what did (i|we) (say|talk))\b');

  /// Mesaj yalnız selam / hal hatır / teşekkür / kimlik sorusu mu?
  /// En fazla 6 kelime; her kelime sohbet kelimesi ya da birine bir harf
  /// uzaklıkta olmalı ("mdrhaba", "slam", "tşkler").
  static bool isSmallTalk(String text) {
    final norm = IntentRouter.normalize(text);
    if (norm.isEmpty) return false;
    if (isTalkRequest(text)) return true;
    if (_phrases.contains(norm)) return true;
    final tokens = norm.split(' ');
    if (tokens.length > 6) return false;
    var anchored = false;
    for (final t in tokens) {
      if (_words.contains(t)) {
        anchored = anchored || _isAnchorish(t);
        continue;
      }
      if (t.length >= 4 && _nearAnchor(t)) {
        anchored = true;
        continue;
      }
      return false;
    }
    return anchored;
  }

  static const Set<String> _anchorish = {
    'merhaba', 'merhabalar', 'selam', 'selamlar', 'slm', 'mrb', 'meraba',
    'sa', 'selamunaleykum', 'aleykumselam', 'gunaydin', 'tunaydin', 'hey',
    'alo', 'hello', 'hi', 'yo', 'nasilsin', 'nasilsiniz', 'naber', 'nbr',
    'napiyorsun', 'naptin', 'iyimisin', 'tesekkur', 'tesekkurler',
    'tesekkurederim', 'sagol', 'sagolun', 'eyvallah', 'tsk', 'tskler',
    'thanks', 'thank', 'thx', 'ty', 'gorusuruz', 'bye', 'goodbye', 'bay',
    'kimsin', 'nesin', 'yapabilirsin', 'tamam', 'tmm', 'ok', 'okey',
    'peki', 'anladim', 'super', 'harika', 'haha', 'hehe', 'morning',
    'evening', 'sup', 'geceler', 'aksamlar',
  };

  /// "LLM ile görüşmek istiyorum", "yapay zekayla konuşayım", "seninle
  /// sohbet etmek istiyorum": kullanıcı zaten bizimle konuşuyor.
  static final RegExp _talk = RegExp(
      r'\b(llm|yapay zeka\w*|ai|model\w*|seninle|sana|biriyle|bir insanla|asistan\w*)\b.{0,25}\b(konus|gorus|sohbet|yazis)\w*');
  static final RegExp _talkEn = RegExp(
      r'\b(talk|chat|speak)\b.{0,12}\b(llm|ai|model|you|assistant|someone)\b');

  static bool isTalkRequest(String text) {
    final norm = IntentRouter.normalize(text);
    if (norm.split(' ').length > 8) return false;
    return _talk.hasMatch(norm) || _talkEn.hasMatch(norm);
  }

  /// Kimlik / hal hatır kalıpları (normalize edilmiş, tam metin).
  static const Set<String> _phrases = {
    'how are you', 'how r u', 'how are u', 'what can you do',
    'who are you', 'who made you', 'what are you',
    'ne ise yararsin', 'ne ise yarar', 'seni kim yapti', 'seni kim yapmis',
    'kim yapti seni', 'neler yapabilirsin', 'ne yapabilirsin',
  };

  static bool _isAnchorish(String t) => _anchorish.contains(t);

  static bool _nearAnchor(String t) {
    for (final a in _anchors) {
      if ((a.length - t.length).abs() <= 1 &&
          IntentRouter.editDistance(t, a) <= 1) {
        return true;
      }
    }
    return false;
  }
}
