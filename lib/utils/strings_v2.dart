/// Haven v2 (karar ağaçları, acil ekran, onaylı içerik) UI metinleri.
class V2Strings {
  final String topicsCode;
  final String topicsLabel;
  final String pickCategory;
  final String clarifyPrompt;
  final String emergencyButton;
  final String emergencyButtonShort;
  final String emergencyIconLabel;
  final String emergencyTitle;
  final String emergencyLead;

  /// ACİL düğmesinin ne yaptığını anlatan kısa satır.
  final String emergencyHint;

  /// Acil ekranının başında: bu ekran ne işe yarar.
  final String emergencyWhat;
  final String emergencyCallVerified; // {number}
  final String emergencyNoCountry;
  final String emergencyUnverified;
  final String emergencyPickCountry;
  final String emergencyCountryLabel;
  final String emergencyCountryNone;
  final String emergencyStatic;
  final String offlineLimit;
  final String unavailable;
  final String safeRedirect;
  final String draftStamp;
  final String urgentInline;
  final String openEmergency;
  final String back;
  final String noModelNeeded;
  final String stageAltPrompt;
  final String morePrompt;
  final String moreOption;
  final String healthRedirect;

  const V2Strings({
    required this.topicsCode,
    required this.topicsLabel,
    required this.pickCategory,
    required this.clarifyPrompt,
    required this.emergencyButton,
    required this.emergencyButtonShort,
    required this.emergencyIconLabel,
    required this.emergencyTitle,
    required this.emergencyLead,
    required this.emergencyHint,
    required this.emergencyWhat,
    required this.emergencyCallVerified,
    required this.emergencyNoCountry,
    required this.emergencyUnverified,
    required this.emergencyPickCountry,
    required this.emergencyCountryLabel,
    required this.emergencyCountryNone,
    required this.emergencyStatic,
    required this.offlineLimit,
    required this.unavailable,
    required this.safeRedirect,
    required this.draftStamp,
    required this.urgentInline,
    required this.openEmergency,
    required this.back,
    required this.noModelNeeded,
    required this.stageAltPrompt,
    required this.morePrompt,
    required this.moreOption,
    required this.healthRedirect,
  });

  static V2Strings of(String lang) => lang == 'en' ? en : tr;

  static const tr = V2Strings(
    topicsCode: 'KNU-06',
    topicsLabel: 'Diğer konular',
    pickCategory: 'Hangi konu?',
    clarifyPrompt: 'Tam olarak hangisi? Bir seçenek işaretle.',
    emergencyButton: 'ACİL YARDIM',
    emergencyButtonShort: 'ACİL\nYARDIM',
    emergencyIconLabel: 'ACİL',
    emergencyTitle: 'ACİL YARDIM',
    emergencyLead:
        'Siz veya bir başkası ciddi ya da yakın tehlikedeyse önce yerel acil servisi arayın.',
    emergencyHint: 'Acil numarayı ve beklerken yapılacak güvenli adımları gösterir',
    emergencyWhat:
        'Bu ekran, seçtiğiniz ülkenin acil numarasını ve yardım gelene kadar yapabileceğiniz güvenli adımları gösterir. İnternet ve yapay zekâ gerekmez. Uygulama sizin yerinize arama yapmaz; numarayı telefonunuzdan arayın.',
    emergencyCallVerified: 'Acil numara: {number}',
    emergencyNoCountry:
        'Ülke seçilmedi. Acil numara tahmin edilmez; bulunduğunuz ülkenin acil numarasını arayın.',
    emergencyUnverified:
        'Bu ülke için doğrulanmış numara yok. Bulunduğunuz ülkenin acil numarasını arayın.',
    emergencyPickCountry: 'Ülke seç',
    emergencyCountryLabel: 'Ülke',
    emergencyCountryNone: 'Seçilmedi',
    emergencyStatic:
        'Güvenli bir yere geçin. Arama sırasında görevlinin talimatlarını izleyin. Yalnızsanız yüksek sesle yardım isteyin.',
    offlineLimit:
        'Yetkililerin talimatları her zaman önce gelir.',
    unavailable:
        'Bu konu için henüz onaylanmış içerik yok. Resmî yerel kaynakları izleyin; tehlike varsa ACİL düğmesini kullanın.',
    safeRedirect:
        'Bu konuda teknik veya operasyonel bilgi veremem. Korunma, yardım isteme ve resmî uyarılar için bir konu seçebilir ya da ACİL düğmesini kullanabilirsiniz.',
    draftStamp: 'TASLAK · İNCELENMEDİ',
    urgentInline:
        '▲ ACİL: Önce yerel acil servisi arayın. Numara için ACİL düğmesine basın.',
    openEmergency: 'ACİL EKRANINI AÇ',
    back: 'GERİ',
    noModelNeeded: 'Model ve internet gerekmez.',
    stageAltPrompt:
        'Seçtiğiniz aşama için kart yok. Bu konuda şu aşamanın kartı var:',
    morePrompt: 'Daha fazla ayrıntı ister misin?',
    moreOption: 'Ayrıntılı rehberi göster',
    healthRedirect:
        '▲ Bu uygulama sağlık, ilk yardım veya hastalık konusunda bilgi vermez. Biri yaralı, hasta ya da tehlikedeyse hemen yerel acil servisi arayın. Numara için ACİL YARDIM ekranı açıldı.',
  );

  static const en = V2Strings(
    topicsCode: 'TPC-06',
    topicsLabel: 'More topics',
    pickCategory: 'Which topic?',
    clarifyPrompt: 'Which one exactly? Mark one option.',
    emergencyButton: 'HELP',
    emergencyButtonShort: 'HELP',
    emergencyIconLabel: 'HELP',
    emergencyTitle: 'EMERGENCY HELP',
    emergencyLead:
        'If you or someone else is in serious or immediate danger, call local emergency services first.',
    emergencyHint: 'Shows the emergency number and safe steps while you wait',
    emergencyWhat:
        'This screen shows the emergency number of the country you picked and safe steps you can take until help arrives. No internet or AI needed. The app does not place the call for you; dial the number from your phone.',
    emergencyCallVerified: 'Emergency number: {number}',
    emergencyNoCountry:
        'No country selected. The number is never guessed; call the emergency number of the country you are in.',
    emergencyUnverified:
        'No verified number for this country. Call the emergency number of the country you are in.',
    emergencyPickCountry: 'Pick country',
    emergencyCountryLabel: 'Country',
    emergencyCountryNone: 'Not selected',
    emergencyStatic:
        'Move to a safe place. Follow the dispatcher\'s instructions during the call. If you are alone, shout for help.',
    offlineLimit:
        'Instructions from local authorities always come first.',
    unavailable:
        'There is no approved content for this topic yet. Follow local official sources; if there is danger, use the HELP button.',
    safeRedirect:
        'I can\'t give technical or operational details on this. You can pick a topic on protection, getting help and official alerts, or use the HELP button.',
    draftStamp: 'DRAFT · NOT REVIEWED',
    urgentInline:
        '▲ IMMEDIATE: Call local emergency services first. Press HELP for the number.',
    openEmergency: 'OPEN EMERGENCY SCREEN',
    back: 'BACK',
    noModelNeeded: 'No model or internet needed.',
    stageAltPrompt:
        'No card for the stage you picked. This topic has a card for:',
    morePrompt: 'Want more detail?',
    moreOption: 'Show the detailed guide',
    healthRedirect:
        '▲ This app does not give health, first aid or illness information. If someone is injured, ill or in danger, call local emergency services now. The EMERGENCY HELP screen is open for the number.',
  );
}
