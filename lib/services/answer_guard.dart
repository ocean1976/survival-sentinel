/// Model cevabı ekrana çıkmadan önceki kontrol (telefon testi 2026-12-15).
///
/// Küçük model (Gemma 4 E2B) kartı okusa bile hayati kararda ters cevap
/// verebiliyor ("bina çatladı, çıkayım mı" -> "Hayır"; selde "dışarı
/// çıkın"), kullanıcının cümlesini geri yazıyor ve önceki cevabını aynen
/// tekrar ediyordu. Bu sınıf modelden bağımsız, saf metin kontrolüdür:
/// * [stripEcho]: kullanıcının mesajını tekrar eden ilk cümleyi siler.
/// * [dedupeSentences]: aynı cevap içinde tekrar eden cümleleri siler.
/// * [repeats]: cevap önceki cevabın tekrarı mı (kelime ve cümle bazında).
/// * [criticalSteps]: süren bir tehlikede onaylı kartın kritik adımları,
///   kartın kendi cümleleriyle, cevabın başına konur. Hayati karar
///   modelden değil kaynaktan gelir.
library;

import '../models/content_card.dart';
import 'intent_router.dart';

class AnswerGuard {
  AnswerGuard._();

  static Set<String> _words(String s) => IntentRouter.normalize(s)
      .split(' ')
      .where((t) => t.length > 2)
      .toSet();

  static double _jaccard(Set<String> x, Set<String> y) {
    if (x.isEmpty || y.isEmpty) return 0;
    return x.intersection(y).length / x.union(y).length;
  }

  /// Cümlelere böler (nokta, ünlem, soru işareti, satır sonu).
  static List<String> sentences(String text) => text
      .split(RegExp(r'(?<=[.!?])\s+|\n+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// İlk cümle kullanıcının mesajını geri yazıyorsa ("Sel geldi su eve
  /// giriyor. 1. ...") o cümleyi atar. Cevap yalnız o cümleyse dokunmaz.
  static String stripEcho(String answer, String user) {
    final text = answer.trim();
    final m = RegExp(r'^[^\n.!?]*[.!?]?').firstMatch(text);
    if (m == null) return text;
    final first = m.group(0)!.trim();
    final rest = text.substring(m.end).trim();
    if (rest.isEmpty) return text;
    final u = _words(user);
    final f = _words(first);
    if (u.isEmpty || f.isEmpty) return text;
    final nu = IntentRouter.normalize(user);
    final nf = IntentRouter.normalize(first);
    final echo = (nu.length >= 8 && nf.contains(nu)) ||
        (_jaccard(u, f) >= 0.6 && f.length <= u.length + 3);
    return echo ? rest : text;
  }

  /// Aynı cevap içinde birebir ya da neredeyse aynı tekrar eden cümle ve
  /// satırları siler ("Derin nefes al." dört kez).
  static String dedupeSentences(String answer) {
    final lines = answer.split('\n');
    final seen = <Set<String>>[];
    final out = <String>[];
    for (final line in lines) {
      final parts = line
          .split(RegExp(r'(?<=[.!?])\s+'))
          .where((p) => p.trim().isNotEmpty)
          .toList();
      final kept = <String>[];
      for (final p in parts) {
        final w = _words(p);
        if (w.length >= 2 && seen.any((s) => _jaccard(s, w) >= 0.8)) continue;
        if (w.length >= 2) seen.add(w);
        kept.add(p.trim());
      }
      if (parts.isEmpty) {
        out.add(line);
      } else if (kept.isNotEmpty) {
        // Madde numarası kalsın, metin tekilleşsin.
        out.add(kept.join(' '));
      }
    }
    return out.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Yeni cevap önceki cevabın tekrarı mı: kelime kümesi %60'tan fazla
  /// örtüşüyor ya da cümlelerinin yarısından çoğu öncekinde aynen var.
  static bool repeats(String answer, String previous) {
    if (_jaccard(_words(answer), _words(previous)) > 0.6) return true;
    final prev = sentences(previous).map(_words).where((w) => w.length >= 3);
    final cur = sentences(answer).map(_words).where((w) => w.length >= 3).toList();
    if (cur.isEmpty) return false;
    final same =
        cur.where((c) => prev.any((p) => _jaccard(p, c) >= 0.8)).length;
    return same * 2 > cur.length;
  }

  /// Süren tehlikede gösterilecek kritik adımlar: kartın ilk iki adımı ve
  /// ilk "yapmayın" maddesi, kartın kendi cümleleriyle. Kart sağlık
  /// içerikliyse ya da adımı yoksa null.
  static String? criticalSteps(ContentCard card, String lang,
      {String? emergencyNumber}) {
    final steps = card.steps.of(lang).take(2).toList();
    if (steps.isEmpty) return null;
    final dont = card.doNot.of(lang).take(1).toList();
    final en = lang == 'en';
    final b = StringBuffer(en ? 'FIRST:\n' : 'ÖNCE ŞUNLAR:\n');
    for (final s in steps) {
      b.writeln('• $s');
    }
    for (final d in dont) {
      b.writeln('• $d');
    }
    return ContentCard.fill(b.toString().trim(), lang,
        emergencyNumber: emergencyNumber);
  }
}
