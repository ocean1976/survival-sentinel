/// Cevap dili: soru hangi dildeyse cevap o dilde (telefon testi
/// 2026-12-15: "earthquake what should i do" Türkçe cevaplanıyordu).
/// Uygulama dili Türkçe olsa da açıkça İngilizce yazılmış mesaj
/// İngilizce cevaplanır; karışık mesaj ("flood geldi help") uygulama
/// dilinde kalır.
library;

import 'intent_router.dart';

class ReplyLanguage {
  ReplyLanguage._();

  static const Set<String> _en = {
    'the', 'what', 'how', 'should', 'do', 'does', 'is', 'are', 'you', 'my',
    'to', 'can', 'without', 'have', 'has', 'please', 'help', 'i', 'im',
    'me', 'we', 'our', 'in', 'on', 'at', 'of', 'and', 'or', 'if', 'when',
    'where', 'why', 'who', 'it', 'this', 'that', 'there', 'water', 'fire',
    'earthquake', 'flood', 'hi', 'hello', 'thanks', 'thank', 'need', 'want',
    'get', 'make', 'find', 'stuck', 'lost', 'safe', 'pain', 'with', 'for',
    'a', 'an', 'be', 'was', 'will', 'would', 'could', 'up', 'out', 'now',
  };

  static const Set<String> _tr = {
    've', 'bir', 'ne', 'nasil', 'mi', 'mu', 'icin', 'ben', 'sen', 'bu',
    'su', 'cok', 'var', 'yok', 'oldu', 'geldi', 'evet', 'hayir', 'ama',
    'gibi', 'olursa', 'yapmaliyim', 'nerede', 'neden', 'kim', 'deprem',
    'yangin', 'sel', 'merhaba', 'tamam', 'lazim', 'abi', 'kanka',
  };

  /// [appLang] 'tr' iken mesaj açıkça İngilizce ise 'en' döner.
  static String of(String text, String appLang) {
    if (appLang == 'en') return 'en';
    if (RegExp('[çğıöşüÇĞİÖŞÜ]').hasMatch(text)) return appLang;
    final tokens = IntentRouter.normalize(text)
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.length < 2) return appLang;
    final en = tokens.where(_en.contains).length;
    final tr = tokens.where(_tr.contains).length;
    if (tr == 0 && en * 2 >= tokens.length) return 'en';
    return appLang;
  }
}
