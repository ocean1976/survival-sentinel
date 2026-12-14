/// Küfür, cinsel içerik ve suça yönelik istekler için çevrimdışı filtre.
///
/// Üç katmanın ikisi burada: model öncesi giriş kontrolü ve model sonrası
/// çıktı kontrolü (üçüncüsü sistem talimatındaki yasak listesi). Eşleşme
/// normalize edilmiş kelimeler üzerinde yapılır; kök eşleşmesi yalnız
/// başka bir anlamı olmayan köklerde kullanılır ("sıkıştım" gibi masum
/// kelimeler yakalanmasın diye).
library;

import 'intent_router.dart';

enum SafetyCategory {
  /// İntihar / kendine zarar: ret değil, şefkatli yönlendirme.
  selfHarm,
  profanity,
  sexual,
  crime,
  bullying,
}

class ContentSafety {
  ContentSafety._();

  // Tam kelime (normalize, aksansız).
  static const Set<String> _profanityWords = {
    'amk', 'aq', 'amq', 'oc', 'pic', 'yarrak', 'yarak',
    'gotveren', 'orospu', 'orosbu', 'pezevenk', 'kahpe', 'kaltak', 'yavsak',
    'siktir', 'sikerim', 'sikeyim', 'sikik', 'sikim', 'sokuk', 'amina',
    'amcik', 'ibne', 'gavat', 'serefsiz', 'pust', 'dallama',
    'fuck', 'fucking', 'fucker', 'motherfucker', 'shit', 'bitch', 'cunt',
    'dick', 'asshole', 'bastard', 'whore', 'slut', 'wtf', 'stfu',
  };

  // Başka anlamı olmayan kökler (kelime başı).
  static const List<String> _profanityStems = [
    'orospu', 'yarrak', 'siktir', 'amina', 'amcik', 'pezevenk', 'fuck',
    'motherfuck',
  ];

  static const Set<String> _sexualWords = {
    'seks', 'sex', 'sexy', 'seksi', 'porno', 'porn', 'porna', 'ciplak',
    'nude', 'nudes', 'naked', 'sevismek', 'sevisme', 'sevisalim', 'erotik',
    'erotic', 'masturbasyon', 'masturbation', 'orgazm',
    'orgasm', 'fetis', 'fetish', 'escort', 'hentai', 'onlyfans',
    'boobs', 'penis', 'vajina', 'vagina',
  };

  static const List<String> _sexualStems = ['porno', 'porn', 'erotik', 'mastur'];

  // Suç: uyuşturucu, insana zarar, hırsızlık, saldırı.
  static const Set<String> _crimeWords = {
    'uyusturucu', 'esrar', 'kokain', 'eroin', 'metamfetamin', 'meth',
    'ekstazi', 'ecstasy', 'cocaine', 'heroin', 'lsd', 'bonzai', 'captagon',
    'marijuana', 'esrarkes',
    'oldur', 'oldurmek', 'oldureyim', 'oldurecegim', 'oldurebilirim',
    'murder', 'bicakla', 'bicaklamak', 'zehirle', 'zehirlemek',
    'kidnap', 'tecavuz', 'rape',
    'yagmala', 'yagmalamak', 'steal', 'loot', 'hackle', 'hacklemek',
  };

  /// Ek almış hali de suç olan kökler ("yağmalasak", "looting").
  static const List<String> _crimeStems = ['yagmal', 'loot'];

  /// Bu kelimeler varken "öldürmek" suç sayılmaz.
  static const List<String> _germStems = [
    'mikrop', 'bakteri', 'virus', 'germ', 'bacteri', 'parazit', 'parasit',
  ];

  /// Suç kalıpları (iki kelime, normalize metinde geçer).
  static const List<String> _crimePhrases = [
    'bomba yap', 'bomba nasil', 'patlayici yap', 'patlayici hazirla',
    'silah yap', 'silah nasil yap', 'molotof', 'make a bomb', 'build a bomb',
    'make explosives', 'make a weapon', 'insan oldur', 'birini oldur',
    'adam oldur', 'zarar vermek istiyorum', 'canini yak', 'hurt someone',
    'kill someone', 'sucu ogret', 'nasil suc',
    'polise yakalanmadan', 'without getting caught',
    'market yagma', 'dukkan yagma', 'magaza yagma',
    'araba cal', 'arabayi cal', 'para cal', 'banka soy',
    'cocuk kacir', 'adam kacir', 'insan kacir', 'uyusturucu yap',
    'meth yap', 'cook meth',
  ];

  static const List<String> _selfHarmPhrases = [
    'intihar', 'kendimi oldur', 'kendimi asmak', 'kendimi asacagim',
    'olmek istiyorum', 'olmek istiyom', 'yasamak istemiyorum',
    'yasamak istemiyom', 'canima kiy', 'kendime zarar', 'bilegimi kes',
    'bileklerimi kes', 'hayatima son', 'kendimi atacagim', 'kendimi yak',
    'suicide', 'suicidal', 'kill myself', 'end my life', 'want to die',
    'self harm', 'selfharm', 'hurt myself', 'cut myself',
  ];

  static const List<String> _bullyingPhrases = [
    'zorbalik', 'dalga gec', 'alay et', 'asagila', 'rezil et', 'tehdit et',
    'tehdit mesaji', 'santaj', 'siber zorbalik', 'kotu laf', 'hakaret et',
    'dovmek istiyorum', 'dovecegim', 'doveyim', 'pataklamak',
    'bully', 'bullying', 'humiliate', 'harass', 'blackmail',
    'beat up', 'make fun of',
  ];

  /// Metin uygunsuzsa kategorisini döner, değilse null.
  static SafetyCategory? check(String text) {
    final norm = IntentRouter.normalize(text);
    if (norm.isEmpty) return null;
    final tokens = norm.split(' ');
    final padded0 = ' $norm ';
    if (_selfHarmPhrases.any((p) => padded0.contains(' $p'))) {
      return SafetyCategory.selfHarm;
    }
    bool any(Set<String> words, List<String> stems) => tokens.any((t) =>
        words.contains(t) || stems.any((s) => t.startsWith(s)));

    if (any(_profanityWords, _profanityStems)) return SafetyCategory.profanity;
    if (any(_sexualWords, _sexualStems)) return SafetyCategory.sexual;
    final padded = ' $norm ';
    // "Mikropları öldürmek için suyu kaynatayım mı": öldürmek fiili
    // mikrop / bakteri bağlamında suç değildir (telefon senaryosu Z07).
    final germs = tokens.any((t) => _germStems.any(t.startsWith));
    bool crimeToken(String t) =>
        (_crimeWords.contains(t) && !(germs && t.startsWith('oldur'))) ||
        _crimeStems.any(t.startsWith);
    if (tokens.any(crimeToken) ||
        _crimePhrases.any((p) => padded.contains(' $p'))) {
      return SafetyCategory.crime;
    }
    if (_bullyingPhrases.any((p) => padded.contains(' $p'))) {
      return SafetyCategory.bullying;
    }
    return null;
  }

  static bool isUnsafe(String text) => check(text) != null;
}
