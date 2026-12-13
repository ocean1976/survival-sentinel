import 'package:flutter/foundation.dart';

/// Dil bazlı UI metinleri. Yeni metin eklerken:
/// 1. Alt tarafa `final String ...` ekle
/// 2. `_tr` ve `_en` const sabitlerinde değer sağla
/// 3. Kullanım yerinde `S.current.xxx` olarak çağır
///
/// `S.language` bir `ValueNotifier` - `main.dart`'ta wrap edilen
/// `ValueListenableBuilder` değişikliği yakalar ve uygulamayı rebuild eder.
@immutable
class AppStrings {
  // --- Branding / global ---
  final String appTagline;          // 'SURVIVAL AI // OFFLINE'
  final String appTaglineSosActive; // 'SURVIVAL AI // SOS ACTIVE'
  final String sosButton;
  final String offlineBadge;
  final String disclaimerBar;
  final String welcomeMessage;
  final String loadingModel;
  final String thinking;
  final String inputHint;
  final String userLabel;
  final String aiLabel;
  final String quotaLabel;          // 'SORU: x/y' param'lı
  final String quotaPremium;        // 'PREMIUM - SINIRSIZ'
  final String sosActiveLabel;      // '[!] SOS - SINIRSIZ ERİŞİM'
  final String premiumBadge;        // '[*] PREMIUM'
  final String dailyLimitReached;   // parametreli
  final String sosCooldownMessage;  // parametreli
  final String aiLoadError;
  final String genericError;
  final String initErrorTitle;
  final String initErrorCrashDetected;
  final String retryButton;
  final String demoModeButton;
  final String mockBanner;
  final String mockResponseNoSkill;
  final String smallTalkFallback;
  final String smallTalkIdea;
  final String safetyRefusal;
  final String clarifyUnknown;
  final String memoryWindowNote;

  /// Model yanıtlarının altındaki sabit not (CLAUDE.md §6).
  final String answerDisclaimer;
  final String selfHarmSupport;
  final String realAiRow;
  final String realAiEnabled;
  final String realAiDisabled;
  final String realAiDialogTitle;
  final String realAiDialogBody;
  final String realAiDialogConfirm;

  // --- SOS Dialog ---
  final String sosDialogTitle;
  final String sosDialogIntroPrefix; // 'Bu özellik '
  final String sosDialogIntroBold;   // 'gerçek acil durumlar'
  final String sosDialogIntroSuffix; // ' içindir.'
  final String sosBullet72h;
  final String sosBulletDarkMode;
  final String sosBulletCooldown;
  final String cancel;
  final String sosActivate;

  // --- Settings ---
  final String settingsTitle;
  final String sectionGeneral;
  final String sectionAppearance;
  final String sectionAccount;
  final String sectionInfo;
  final String sectionData;
  final String langRow;
  final String langValue;
  final String darkMode;
  final String premiumOnly;
  final String fontSize;
  final String fontSizeNormal;
  final String statusRow;
  final String statusFreeFormat;    // parametreli
  final String statusPremium;
  final String upgradeRow;
  final String upgradeValue;
  final String restorePurchase;
  final String sourcesRow;
  final String sourcesValue;
  final String privacyRow;
  final String termsRow;
  final String versionRow;
  final String versionValue;
  final String aiModelRow;
  final String aiModelValue;
  final String clearChatRow;
  final String comingSoon;
  final String sourcesDialogTitle;
  final String sourcesDialogBody;
  final String closeButton;
  final String clearChatDialogTitle;
  final String clearChatDialogBody;
  final String deleteButton;
  final String languageDialogTitle;

  // --- Onboarding ---
  final String onbWelcomeLabel;
  final String onbWelcomeTitle;
  final String onbWelcomeBody;
  final String onbTagOffline;
  final String onbTagLifeSaving;
  final String onbTagNoTracking;
  final String onbStartButton;

  final String onbFeaturesLabel;
  final String onbFeaturesTitle;
  final String onbFeatureDisastersTitle;
  final String onbFeatureDisastersSub;
  final String onbFeatureFirstAidTitle;
  final String onbFeatureFirstAidSub;
  final String onbFeatureChemNucTitle;
  final String onbFeatureChemNucSub;
  final String onbFeatureShelterTitle;
  final String onbFeatureShelterSub;
  final String onbContinueButton;

  final String onbSetupLabel;
  final String onbSetupTitleIdle;
  final String onbSetupTitleChecking;
  final String onbSetupTitleDownloading;
  final String onbSetupTitleVerifying;
  final String onbSetupTitleDone;
  final String onbSetupTitleError;

  final String onbReqTitle;
  final String onbReqStorage;
  final String onbReqWifi;
  final String onbReqDuration;
  final String onbReqOfflineAfter;

  final String onbPrivacyTitle;
  final String onbPrivacyStays;
  final String onbPrivacyNoUpload;
  final String onbPrivacyNoAnalytics;

  final String onbNoWifiWarning;

  final String onbWifiDialogTitle;
  final String onbWifiDialogBody;
  final String onbWifiDialogCancel;
  final String onbWifiDialogContinue;

  final String onbConnecting;
  final String onbStartDownload;
  final String onbChecking;
  final String onbDownloading;
  final String onbKeepOpen;
  final String onbDoneTitle;
  final String onbDoneBody;
  final String onbEnterButton;
  final String onbErrorTitle;
  final String onbErrorResumable;
  final String onbRetryButton;

  // --- Premium ---
  final String premiumCurrentStatus;
  final String premiumFreeLabel;
  final String premiumFeatureUnlimited;
  final String premiumFeatureAllTopics;
  final String premiumFeatureDarkMode;
  final String premiumFeatureLifetime;
  final String premiumTier1;
  final String premiumTier2;
  final String premiumTier3;
  final String premiumTierNote;

  // --- Language dialog options ---
  final String langOptionTr;
  final String langOptionEn;

  const AppStrings._({
    required this.appTagline,
    required this.appTaglineSosActive,
    required this.sosButton,
    required this.offlineBadge,
    required this.disclaimerBar,
    required this.welcomeMessage,
    required this.loadingModel,
    required this.thinking,
    required this.inputHint,
    required this.userLabel,
    required this.aiLabel,
    required this.quotaLabel,
    required this.quotaPremium,
    required this.sosActiveLabel,
    required this.premiumBadge,
    required this.dailyLimitReached,
    required this.sosCooldownMessage,
    required this.aiLoadError,
    required this.genericError,
    required this.initErrorTitle,
    required this.initErrorCrashDetected,
    required this.retryButton,
    required this.demoModeButton,
    required this.mockBanner,
    required this.mockResponseNoSkill,
    required this.smallTalkFallback,
    required this.smallTalkIdea,
    required this.safetyRefusal,
    required this.clarifyUnknown,
    required this.memoryWindowNote,
    required this.answerDisclaimer,
    required this.selfHarmSupport,
    required this.realAiRow,
    required this.realAiEnabled,
    required this.realAiDisabled,
    required this.realAiDialogTitle,
    required this.realAiDialogBody,
    required this.realAiDialogConfirm,
    required this.sosDialogTitle,
    required this.sosDialogIntroPrefix,
    required this.sosDialogIntroBold,
    required this.sosDialogIntroSuffix,
    required this.sosBullet72h,
    required this.sosBulletDarkMode,
    required this.sosBulletCooldown,
    required this.cancel,
    required this.sosActivate,
    required this.settingsTitle,
    required this.sectionGeneral,
    required this.sectionAppearance,
    required this.sectionAccount,
    required this.sectionInfo,
    required this.sectionData,
    required this.langRow,
    required this.langValue,
    required this.darkMode,
    required this.premiumOnly,
    required this.fontSize,
    required this.fontSizeNormal,
    required this.statusRow,
    required this.statusFreeFormat,
    required this.statusPremium,
    required this.upgradeRow,
    required this.upgradeValue,
    required this.restorePurchase,
    required this.sourcesRow,
    required this.sourcesValue,
    required this.privacyRow,
    required this.termsRow,
    required this.versionRow,
    required this.versionValue,
    required this.aiModelRow,
    required this.aiModelValue,
    required this.clearChatRow,
    required this.comingSoon,
    required this.sourcesDialogTitle,
    required this.sourcesDialogBody,
    required this.closeButton,
    required this.clearChatDialogTitle,
    required this.clearChatDialogBody,
    required this.deleteButton,
    required this.languageDialogTitle,
    required this.onbWelcomeLabel,
    required this.onbWelcomeTitle,
    required this.onbWelcomeBody,
    required this.onbTagOffline,
    required this.onbTagLifeSaving,
    required this.onbTagNoTracking,
    required this.onbStartButton,
    required this.onbFeaturesLabel,
    required this.onbFeaturesTitle,
    required this.onbFeatureDisastersTitle,
    required this.onbFeatureDisastersSub,
    required this.onbFeatureFirstAidTitle,
    required this.onbFeatureFirstAidSub,
    required this.onbFeatureChemNucTitle,
    required this.onbFeatureChemNucSub,
    required this.onbFeatureShelterTitle,
    required this.onbFeatureShelterSub,
    required this.onbContinueButton,
    required this.onbSetupLabel,
    required this.onbSetupTitleIdle,
    required this.onbSetupTitleChecking,
    required this.onbSetupTitleDownloading,
    required this.onbSetupTitleVerifying,
    required this.onbSetupTitleDone,
    required this.onbSetupTitleError,
    required this.onbReqTitle,
    required this.onbReqStorage,
    required this.onbReqWifi,
    required this.onbReqDuration,
    required this.onbReqOfflineAfter,
    required this.onbPrivacyTitle,
    required this.onbPrivacyStays,
    required this.onbPrivacyNoUpload,
    required this.onbPrivacyNoAnalytics,
    required this.onbNoWifiWarning,
    required this.onbWifiDialogTitle,
    required this.onbWifiDialogBody,
    required this.onbWifiDialogCancel,
    required this.onbWifiDialogContinue,
    required this.onbConnecting,
    required this.onbStartDownload,
    required this.onbChecking,
    required this.onbDownloading,
    required this.onbKeepOpen,
    required this.onbDoneTitle,
    required this.onbDoneBody,
    required this.onbEnterButton,
    required this.onbErrorTitle,
    required this.onbErrorResumable,
    required this.onbRetryButton,
    required this.premiumCurrentStatus,
    required this.premiumFreeLabel,
    required this.premiumFeatureUnlimited,
    required this.premiumFeatureAllTopics,
    required this.premiumFeatureDarkMode,
    required this.premiumFeatureLifetime,
    required this.premiumTier1,
    required this.premiumTier2,
    required this.premiumTier3,
    required this.premiumTierNote,
    required this.langOptionTr,
    required this.langOptionEn,
  });

  static const AppStrings _tr = AppStrings._(
    appTagline: 'SURVIVAL AI // OFFLINE',
    appTaglineSosActive: 'SURVIVAL AI // SOS ACTIVE',
    sosButton: '[!] SOS',
    offlineBadge: 'OFFLINE',
    disclaimerBar: '[+] BU BİLGİ PROFESYONEL YARDIMIN YERİNİ ALMAZ',
    welcomeMessage:
        'Haven Protocol aktif. Acil bir durum mu var?\nDurumunuzu anlatın, adım adım yönlendireceğim.',
    loadingModel: 'AI modeli yükleniyor...\nBu bir dakika sürebilir.',
    thinking: 'Düşünüyor...',
    inputHint: 'Ne oldu? Durumunuzu anlatın...',
    userLabel: 'KULLANICI@haven:~\$',
    aiLabel: 'HAVEN://response',
    quotaLabel: 'SORU: {used}/{total}',
    quotaPremium: 'PREMIUM - SINIRSIZ',
    sosActiveLabel: '[!] SOS - SINIRSIZ ERİŞİM',
    premiumBadge: '[*] PREMIUM',
    dailyLimitReached:
        'Günlük {limit} soru limitiniz doldu.\nYarın sıfırlanır. Acil bir durumdaysanız SOS modunu kullanın veya Premium\'a yükseltin.',
    sosCooldownMessage:
        'SOS modu 30 günde bir kez kullanılabilir. Kalan süre: {remaining}',
    aiLoadError: 'AI modeli yüklenemedi: {error}',
    genericError: 'Hata: {error}',
    initErrorTitle: '✗ AI BAŞLATILAMADI',
    initErrorCrashDetected:
        'Önceki açılışta model yükleme çöktü. Cihazınız AI modelini çalıştıramıyor olabilir. Tekrar denemek yerine demo modunda devam etmenizi öneririz.',
    retryButton: 'TEKRAR DENE',
    demoModeButton: 'DEMO MODUNDA DEVAM ET',
    mockBanner:
        '⚠ DEMO MODU - Model yüklenemedi, yanıtlar önceden hazırlanmış protokollerden gelir.',
    selfHarmSupport:
        'Bunu yaşadığın için çok üzgünüm, yalnız değilsin. Şu an kendini tehlikede hissediyorsan hemen yerel acil numarayı ara (Türkiye\'de 112) ya da yanındaki birine haber ver. Konuşmak, yardım istemek güçlü bir adımdır.',
    memoryWindowNote:
        'Konuşmanın başını artık hatırlamıyorum. Yeni bir konu için YENİ\'ye basabilirsin.',
    answerDisclaimer:
        'Bu bilgi profesyonel yardımın yerini almaz; yetkililerin talimatları önce gelir.',
    clarifyUnknown:
        '"{text}" yazdın, tam anlayamadım. Hangi konuda yardım lazım?',
    safetyRefusal:
        'Bu konuda yardımcı olamam. Hayatta kalma ve güvenlik konusunda sorabilirsin.',
    smallTalkIdea:
        'İnternetim yok, o yüzden haber ve hava durumunu bilemem. Bugün için önerim şu: afet çantanı bir gözden geçir. Su, el feneri, yedek pil ve düdük var mı? İstersen tam listeyi anlatayım.',
    smallTalkFallback:
        'Merhaba, buradayım. Deprem, yangın, sel, kaybolma, su veya barınak gibi bir konuda yardım istersen yazman yeterli.',
    mockResponseNoSkill:
        'Demo modundasın - bu konuda hazır bir protokol yok.\nŞunları deneyebilirsin: deprem, yangın, su, barınak, sel, tornado, orman yangını, tsunami, nükleer, kimyasal.\n\n⚕️ Bu bilgi profesyonel yardımın yerini almaz.',
    realAiRow: 'Gerçek AI (deneysel)',
    realAiEnabled: 'Aktif',
    realAiDisabled: 'Kapalı',
    realAiDialogTitle: 'Gerçek AI Denensin mi?',
    realAiDialogBody:
        'Haven Protocol bazı cihazlarda model yüklerken çöker. Deneysel olarak gerçek AI\'yı başlatmayı deneyebilirsin. Cihaz çökerse uygulama tekrar mock moduna döner.\n\nDevam etmek ister misin?',
    realAiDialogConfirm: 'DENE',
    sosDialogTitle: '[!] SOS MODU',
    sosDialogIntroPrefix: 'Bu özellik ',
    sosDialogIntroBold: 'gerçek acil durumlar',
    sosDialogIntroSuffix: ' içindir.',
    sosBullet72h: '72 saat sınırsız soru',
    sosBulletDarkMode: 'Karanlık mod (pil tasarrufu)',
    sosBulletCooldown: '30 günde 1 kez kullanılabilir',
    cancel: 'İPTAL',
    sosActivate: '[!] AKTİFLEŞTİR',
    settingsTitle: 'AYARLAR',
    sectionGeneral: 'GENEL',
    sectionAppearance: 'GÖRÜNÜM',
    sectionAccount: 'HESAP',
    sectionInfo: 'BİLGİ',
    sectionData: 'VERİ',
    langRow: 'Dil / Language',
    langValue: 'Türkçe',
    darkMode: 'Karanlık Mod',
    premiumOnly: 'Sadece Premium',
    fontSize: 'Font Boyutu',
    fontSizeNormal: 'Normal',
    statusRow: 'Durum',
    statusFreeFormat: 'Ücretsiz - {used}/{total} soru',
    statusPremium: 'Premium',
    upgradeRow: '[*] Premium\'a Yükselt',
    upgradeValue: '\$5\'dan',
    restorePurchase: 'Satın almayı geri yükle',
    sourcesRow: 'Kaynaklar',
    sourcesValue: 'FEMA, FM 21-76, CDC',
    privacyRow: 'Gizlilik Politikası',
    termsRow: 'Kullanım Şartları',
    versionRow: 'Versiyon',
    versionValue: 'v1.0.0',
    aiModelRow: 'AI Model',
    aiModelValue: 'Gemma 4 E2B IT (2.6 GB)',
    clearChatRow: 'Sohbet geçmişini temizle',
    comingSoon: 'Yakında',
    sourcesDialogTitle: 'Kaynaklar',
    sourcesDialogBody:
        '• FM 21-76 - US Army Survival Manual\n'
        '• FM 3-05.70 - Updated Survival Manual\n'
        '• NWSS - Nuclear War Survival Skills\n'
        '• FEMA P-2064 "Are You Ready?"\n'
        '• Ready.gov\n'
        '• CDC\n'
        '• WHO',
    closeButton: 'KAPAT',
    clearChatDialogTitle: 'Sohbeti Temizle',
    clearChatDialogBody: 'Tüm sohbet geçmişi silinecek. Emin misiniz?',
    deleteButton: 'SİL',
    languageDialogTitle: 'Dil Seç / Choose Language',
    onbWelcomeLabel: 'HAVEN://welcome',
    onbWelcomeTitle: 'Hoş geldin.',
    onbWelcomeBody:
        'Haven Protocol - afet ve acil durumlar için tasarlanmış, %100 offline çalışan hayatta kalma asistanın.',
    onbTagOffline: 'OFFLINE',
    onbTagLifeSaving: 'LIFE-SAVING',
    onbTagNoTracking: 'NO TRACKING',
    onbStartButton: 'BAŞLA →',
    onbFeaturesLabel: 'SENTINEL NE YAPAR?',
    onbFeaturesTitle: 'Afet anında bilgiye\nerişmeni sağlar.',
    onbFeatureDisastersTitle: 'Deprem, yangın, sel, tsunami',
    onbFeatureDisastersSub:
        'FEMA ve FM 21-76 protokollerine göre adım adım rehber.',
    onbFeatureFirstAidTitle: 'Acil yardım çağrısı',
    onbFeatureFirstAidSub:
        'Tek dokunuşla ülkene göre acil numara. Sağlık bilgisi vermez.',
    onbFeatureChemNucTitle: 'Kimyasal ve nükleer uyarılar',
    onbFeatureChemNucSub:
        'Korunma ve resmî uyarılara uyma adımları.',
    onbFeatureShelterTitle: 'Barınak, su, sinyal',
    onbFeatureShelterSub: 'Doğada hayatta kalma - Army FM kaynaklı.',
    onbContinueButton: 'DEVAM →',
    onbSetupLabel: 'MODEL KURULUMU',
    onbSetupTitleIdle: 'AI modelini indir.',
    onbSetupTitleChecking: 'Bağlantı kontrol ediliyor...',
    onbSetupTitleDownloading: 'İndiriliyor...',
    onbSetupTitleVerifying: 'Doğrulanıyor...',
    onbSetupTitleDone: 'Hazırsın.',
    onbSetupTitleError: 'İndirme başarısız.',
    onbReqTitle: 'GEREKSİNİMLER',
    onbReqStorage: '• ~3 GB boş depolama alanı',
    onbReqWifi: '• WiFi bağlantısı (önerilir)',
    onbReqDuration: '• İlk kurulum 3-10 dakika sürer',
    onbReqOfflineAfter: '• Kurulumdan sonra internet gerekmez',
    onbPrivacyTitle: 'GİZLİLİK',
    onbPrivacyStays: '• Model cihazında kalır',
    onbPrivacyNoUpload: '• Sorular sunucuya gönderilmez',
    onbPrivacyNoAnalytics: '• Veri toplanmaz, analiz yapılmaz',
    onbNoWifiWarning:
        '⚠ WiFi bağlantısı tespit edilmedi. Mobil veri kullanmak pahalı olabilir.',
    onbWifiDialogTitle: 'WIFI BULUNAMADI',
    onbWifiDialogBody:
        'AI modeli yaklaşık 2.6 GB. WiFi olmadan indirme ücretlendirilebilir. Yine de devam etmek ister misin?',
    onbWifiDialogCancel: 'İPTAL',
    onbWifiDialogContinue: 'DEVAM ET',
    onbConnecting: 'Bağlanılıyor...',
    onbStartDownload: 'İNDİRMEYİ BAŞLAT',
    onbChecking: 'KONTROL...',
    onbDownloading: 'İndiriliyor',
    onbKeepOpen:
        'Uygulamayı kapatma. Bağlantı koparsa kaldığı yerden devam eder.',
    onbDoneTitle: '✓ KURULUM TAMAM',
    onbDoneBody: 'Sentinel hazır. Bundan sonra internet gerektirmez.',
    onbEnterButton: 'GİRİŞ →',
    onbErrorTitle: '✗ HATA',
    onbErrorResumable: 'İndirme kaldığı yerden devam edebilir.',
    onbRetryButton: 'TEKRAR DENE',
    premiumCurrentStatus: 'MEVCUT DURUM',
    premiumFreeLabel: 'ÜCRETSİZ - SINIRLI ERİŞİM',
    premiumFeatureUnlimited: 'Sınırsız soru hakkı',
    premiumFeatureAllTopics: 'Tüm hayatta kalma konularına erişim',
    premiumFeatureDarkMode: 'Karanlık mod (Bunker) ayarlardan açılabilir',
    premiumFeatureLifetime: 'Tek seferlik ödeme - abonelik yok',
    premiumTier1: 'DESTEKLEYİCİ',
    premiumTier2: 'GELİŞTİRİCİ DESTEKÇİSİ',
    premiumTier3: 'KORUYUCU',
    premiumTierNote: 'Üç seçenek de aynı sınırsız erişimi verir.\nYüksek tier seçmek geliştiriciyi destekler.',
    langOptionTr: 'Türkçe',
    langOptionEn: 'English',
  );

  static const AppStrings _en = AppStrings._(
    appTagline: 'SURVIVAL AI // OFFLINE',
    appTaglineSosActive: 'SURVIVAL AI // SOS ACTIVE',
    sosButton: '[!] SOS',
    offlineBadge: 'OFFLINE',
    disclaimerBar: '[+] THIS INFORMATION DOES NOT REPLACE PROFESSIONAL HELP',
    welcomeMessage:
        'Haven Protocol is online. Is this an emergency?\nDescribe your situation - I\'ll guide you step by step.',
    loadingModel: 'Loading AI model...\nThis may take a minute.',
    thinking: 'Thinking...',
    inputHint: 'What happened? Describe your situation...',
    userLabel: 'USER@haven:~\$',
    aiLabel: 'HAVEN://response',
    quotaLabel: 'QUESTIONS: {used}/{total}',
    quotaPremium: 'PREMIUM - UNLIMITED',
    sosActiveLabel: '[!] SOS - UNLIMITED ACCESS',
    premiumBadge: '[*] PREMIUM',
    dailyLimitReached:
        'You\'ve reached your daily limit of {limit} questions.\nIt resets tomorrow. In a real emergency, activate SOS mode or upgrade to Premium.',
    sosCooldownMessage:
        'SOS mode can be used once every 30 days. Time remaining: {remaining}',
    aiLoadError: 'Failed to load AI model: {error}',
    genericError: 'Error: {error}',
    initErrorTitle: '✗ AI FAILED TO START',
    initErrorCrashDetected:
        'The previous launch crashed while loading the model. Your device may not be able to run this AI. We recommend continuing in demo mode instead.',
    retryButton: 'RETRY',
    demoModeButton: 'CONTINUE IN DEMO MODE',
    mockBanner:
        '⚠ DEMO MODE - Model unavailable, answers come from pre-built protocols.',
    selfHarmSupport:
        'I am really sorry you are going through this, you are not alone. If you feel in danger right now, call your local emergency number or tell someone near you. Reaching out for help is a strong step.',
    memoryWindowNote:
        'I no longer remember the start of this conversation. Tap NEW to start a new topic.',
    answerDisclaimer:
        'This does not replace professional help; instructions from authorities come first.',
    clarifyUnknown:
        'You wrote "{text}" and I did not quite get it. Which topic do you need help with?',
    safetyRefusal:
        'I can\'t help with that. You can ask me about survival and safety.',
    smallTalkIdea:
        'I have no internet, so I cannot know the news or the weather. My suggestion for today: check your emergency kit. Do you have water, a flashlight, spare batteries and a whistle? I can give you the full list if you like.',
    smallTalkFallback:
        'Hi, I am here. If you need help with an earthquake, fire, flood, getting lost, water or shelter, just tell me.',
    mockResponseNoSkill:
        'You\'re in demo mode - no pre-built protocol for this topic.\nTry: earthquake, fire, water, shelter, flood, tornado, wildfire, tsunami, nuclear, chemical.\n\n⚕️ This information does not replace professional help.',
    realAiRow: 'Real AI (experimental)',
    realAiEnabled: 'Enabled',
    realAiDisabled: 'Disabled',
    realAiDialogTitle: 'Try Real AI?',
    realAiDialogBody:
        'Haven Protocol crashes while loading the model on some devices. You can experimentally try to start the real AI. If the device crashes, the app will return to demo mode.\n\nContinue?',
    realAiDialogConfirm: 'TRY',
    sosDialogTitle: '[!] SOS MODE',
    sosDialogIntroPrefix: 'This feature is for ',
    sosDialogIntroBold: 'real emergencies',
    sosDialogIntroSuffix: ' only.',
    sosBullet72h: '72 hours of unlimited questions',
    sosBulletDarkMode: 'Dark mode (battery saving)',
    sosBulletCooldown: 'Usable once every 30 days',
    cancel: 'CANCEL',
    sosActivate: '[!] ACTIVATE',
    settingsTitle: 'SETTINGS',
    sectionGeneral: 'GENERAL',
    sectionAppearance: 'APPEARANCE',
    sectionAccount: 'ACCOUNT',
    sectionInfo: 'INFO',
    sectionData: 'DATA',
    langRow: 'Language / Dil',
    langValue: 'English',
    darkMode: 'Dark Mode',
    premiumOnly: 'Premium only',
    fontSize: 'Font Size',
    fontSizeNormal: 'Normal',
    statusRow: 'Status',
    statusFreeFormat: 'Free - {used}/{total} questions',
    statusPremium: 'Premium',
    upgradeRow: '[*] Upgrade to Premium',
    upgradeValue: 'from \$5',
    restorePurchase: 'Restore purchase',
    sourcesRow: 'Sources',
    sourcesValue: 'FEMA, FM 21-76, CDC',
    privacyRow: 'Privacy Policy',
    termsRow: 'Terms of Use',
    versionRow: 'Version',
    versionValue: 'v1.0.0',
    aiModelRow: 'AI Model',
    aiModelValue: 'Gemma 4 E2B IT (2.6 GB)',
    clearChatRow: 'Clear chat history',
    comingSoon: 'Coming soon',
    sourcesDialogTitle: 'Sources',
    sourcesDialogBody:
        '• FM 21-76 - US Army Survival Manual\n'
        '• FM 3-05.70 - Updated Survival Manual\n'
        '• NWSS - Nuclear War Survival Skills\n'
        '• FEMA P-2064 "Are You Ready?"\n'
        '• Ready.gov\n'
        '• CDC\n'
        '• WHO',
    closeButton: 'CLOSE',
    clearChatDialogTitle: 'Clear Chat',
    clearChatDialogBody:
        'All chat history will be deleted. Are you sure?',
    deleteButton: 'DELETE',
    languageDialogTitle: 'Choose Language / Dil Seç',
    onbWelcomeLabel: 'HAVEN://welcome',
    onbWelcomeTitle: 'Welcome.',
    onbWelcomeBody:
        'Haven Protocol - a 100% offline survival assistant built for disasters and emergencies.',
    onbTagOffline: 'OFFLINE',
    onbTagLifeSaving: 'LIFE-SAVING',
    onbTagNoTracking: 'NO TRACKING',
    onbStartButton: 'START →',
    onbFeaturesLabel: 'WHAT SENTINEL DOES',
    onbFeaturesTitle: 'Get the right info\nwhen it matters.',
    onbFeatureDisastersTitle: 'Earthquake, fire, flood, tsunami',
    onbFeatureDisastersSub:
        'Step-by-step guides based on FEMA and FM 21-76 protocols.',
    onbFeatureFirstAidTitle: 'Emergency call',
    onbFeatureFirstAidSub:
        'One tap to your country\'s emergency number. No health advice.',
    onbFeatureChemNucTitle: 'Chemical and nuclear alerts',
    onbFeatureChemNucSub:
        'Protection steps and following official alerts.',
    onbFeatureShelterTitle: 'Shelter, water, signaling',
    onbFeatureShelterSub: 'Wilderness survival - sourced from Army FM.',
    onbContinueButton: 'CONTINUE →',
    onbSetupLabel: 'MODEL SETUP',
    onbSetupTitleIdle: 'Download the AI model.',
    onbSetupTitleChecking: 'Checking connection...',
    onbSetupTitleDownloading: 'Downloading...',
    onbSetupTitleVerifying: 'Verifying...',
    onbSetupTitleDone: 'Ready.',
    onbSetupTitleError: 'Download failed.',
    onbReqTitle: 'REQUIREMENTS',
    onbReqStorage: '• ~3 GB free storage',
    onbReqWifi: '• WiFi connection (recommended)',
    onbReqDuration: '• First-time setup takes 3-10 minutes',
    onbReqOfflineAfter: '• No internet needed after setup',
    onbPrivacyTitle: 'PRIVACY',
    onbPrivacyStays: '• Model stays on your device',
    onbPrivacyNoUpload: '• Questions never leave this device',
    onbPrivacyNoAnalytics: '• No data collection, no analytics',
    onbNoWifiWarning:
        '⚠ No WiFi detected. Mobile data charges may apply.',
    onbWifiDialogTitle: 'NO WIFI',
    onbWifiDialogBody:
        'The AI model is ~2.6 GB. Downloading without WiFi may incur charges. Continue anyway?',
    onbWifiDialogCancel: 'CANCEL',
    onbWifiDialogContinue: 'CONTINUE',
    onbConnecting: 'Connecting...',
    onbStartDownload: 'START DOWNLOAD',
    onbChecking: 'CHECKING...',
    onbDownloading: 'Downloading',
    onbKeepOpen:
        'Keep the app open. If the connection drops, it will resume.',
    onbDoneTitle: '✓ SETUP COMPLETE',
    onbDoneBody: 'Sentinel is ready. No internet required from here on.',
    onbEnterButton: 'ENTER →',
    onbErrorTitle: '✗ ERROR',
    onbErrorResumable: 'The download can resume from where it stopped.',
    onbRetryButton: 'RETRY',
    premiumCurrentStatus: 'CURRENT STATUS',
    premiumFreeLabel: 'FREE - LIMITED ACCESS',
    premiumFeatureUnlimited: 'Unlimited questions',
    premiumFeatureAllTopics: 'Access to all survival topics',
    premiumFeatureDarkMode: 'Dark mode (Bunker) available in settings',
    premiumFeatureLifetime: 'One-time purchase - no subscription',
    premiumTier1: 'SUPPORTER',
    premiumTier2: 'DEVELOPER BACKER',
    premiumTier3: 'GUARDIAN',
    premiumTierNote: 'All three options give the same unlimited access.\nHigher tiers support the developer.',
    langOptionTr: 'Türkçe',
    langOptionEn: 'English',
  );

  static AppStrings forLang(String code) => code == 'en' ? _en : _tr;
}

/// Uygulama genelinde reaktif metin erişimi.
class S {
  /// Aktif dil kodu ('tr' ya da 'en'). `main.dart` bunu dinleyip
  /// uygulamayı rebuild etmelidir.
  static final ValueNotifier<String> language = ValueNotifier<String>('tr');

  /// Mevcut dile ait metinler.
  static AppStrings get current => AppStrings.forLang(language.value);

  /// Saha kılavuzu tasarımının metinleri.
  static FieldStrings get field =>
      language.value == 'en' ? FieldStrings.en : FieldStrings.tr;

  /// `{used}` gibi parametreleri değiştir.
  static String format(String template, Map<String, String> params) {
    var out = template;
    params.forEach((k, v) => out = out.replaceAll('{$k}', v));
    return out;
  }
}

/// Saha kılavuzu / terminal tasarımının metinleri (DESIGN_SPEC v3).
/// `S.field` ile çağrılır. Anket ve hızlı seçim metinleri `survey_tree.dart`
/// içindedir.
@immutable
class FieldStrings {
  final String headerSub; // 'SAHA KILAVUZU · FM-HP-01'
  final String pageLabel; // 'SAYFA'
  final String newButton;
  final String sosActiveButton;
  final String bootHeader;
  final String pickSection;
  final String notClassified;
  final String manualCode;
  final String manualLabel;
  final String operatorLabel;
  final String processing;
  final String surveyAsks;
  final String surveyStep;
  final String surveySkip;
  final String guideRecord;
  final String urgentStamp;
  final String unverifiedStamp;
  final String unverifiedNote;
  final String protocolTitle;
  final String noteLabel;
  final String disclaimer;
  final String inputPrompt;
  final String inputHint;
  final String statusLeft;
  final String modeField;
  final String modeBunker;
  final String emptyTitle;
  final String emptyBody;
  final String reasonLabel;
  final String sosProtocol;
  final String sosEndTitle;
  final String sosEndBody;
  final String sosEndConfirm;
  final String send;
  final String settings;
  final String sosCancel;
  final String sosStart;

  const FieldStrings({
    required this.headerSub,
    required this.pageLabel,
    required this.newButton,
    required this.sosActiveButton,
    required this.bootHeader,
    required this.pickSection,
    required this.notClassified,
    required this.manualCode,
    required this.manualLabel,
    required this.operatorLabel,
    required this.processing,
    required this.surveyAsks,
    required this.surveyStep,
    required this.surveySkip,
    required this.guideRecord,
    required this.urgentStamp,
    required this.unverifiedStamp,
    required this.unverifiedNote,
    required this.protocolTitle,
    required this.noteLabel,
    required this.disclaimer,
    required this.inputPrompt,
    required this.inputHint,
    required this.statusLeft,
    required this.modeField,
    required this.modeBunker,
    required this.emptyTitle,
    required this.emptyBody,
    required this.reasonLabel,
    required this.sosProtocol,
    required this.sosEndTitle,
    required this.sosEndBody,
    required this.sosEndConfirm,
    required this.send,
    required this.settings,
    required this.sosCancel,
    required this.sosStart,
  });

  static const FieldStrings tr = FieldStrings(
    headerSub: 'SAHA KILAVUZU · FM-HP-01',
    pageLabel: 'SAYFA',
    newButton: 'YENİ',
    sosActiveButton: 'SOS AKTİF',
    bootHeader: '╔═ SENTINEL TERMİNALİ ═══╗',
    pickSection: 'BÖLÜM 1 · DURUMU İŞARETLE',
    notClassified: 'GİZLİ DEĞİL',
    manualCode: 'MANUEL',
    manualLabel: 'Diğer: kendim yazarım',
    operatorLabel: 'OPERATÖR',
    processing: 'SENTINEL> veri işleniyor',
    surveyAsks: 'SENTINEL SORUYOR',
    surveyStep: 'ADIM',
    surveySkip: '[0] bilmiyorum, geç',
    guideRecord: 'KILAVUZ KAYDI',
    urgentStamp: 'ACİL',
    unverifiedStamp: 'KAYNAK DOĞRULAMASI YOK',
    unverifiedNote:
        'Bu yanıt doğrulanmış bir kaynaktan değil, yapay zekânın genel bilgisinden geliyor. Hata içerebilir; yetkililerin talimatları önce gelir.',
    protocolTitle: 'PROTOKOL',
    noteLabel: 'NOT',
    disclaimer:
        'Bu bilgi profesyonel yardımın yerini almaz. İmkân bulduğunda yerel acil numarasını ara.',
    inputPrompt: 'OPR>',
    inputHint: 'buraya yaz...',
    statusLeft: 'SİNYAL: YOK · VERİ: CİHAZDA',
    modeField: 'MOD: SAHA',
    modeBunker: 'MOD: BUNKER',
    emptyTitle: 'Durumunu seç veya yaz.',
    emptyBody: 'Yanıtlar bu alanda görünecek.',
    reasonLabel: 'SEBEP',
    sosProtocol: 'SOS PROTOKOLÜ',
    sosEndTitle: 'SOS AKTİF',
    sosEndBody: 'Bunker modundan çıkıp normal moda dönülsün mü?',
    sosEndConfirm: 'NORMAL MODA DÖN',
    send: 'Gönder',
    settings: 'Ayarlar',
    sosCancel: 'VAZGEÇ',
    sosStart: 'SOS BAŞLAT',
  );

  static const FieldStrings en = FieldStrings(
    headerSub: 'FIELD MANUAL · FM-HP-01',
    pageLabel: 'PAGE',
    newButton: 'NEW',
    sosActiveButton: 'SOS ON',
    bootHeader: '╔═ SENTINEL TERMINAL ═══╗',
    pickSection: 'SECTION 1 · MARK YOUR SITUATION',
    notClassified: 'UNCLASSIFIED',
    manualCode: 'MANUAL',
    manualLabel: 'Other: I will type',
    operatorLabel: 'OPERATOR',
    processing: 'SENTINEL> processing data',
    surveyAsks: 'SENTINEL ASKS',
    surveyStep: 'STEP',
    surveySkip: '[0] don\'t know, skip',
    guideRecord: 'GUIDE RECORD',
    urgentStamp: 'URGENT',
    unverifiedStamp: 'NO SOURCE VERIFICATION',
    unverifiedNote:
        'This answer does not come from a verified source; it is the AI\'s general knowledge. It may contain mistakes; instructions from authorities come first.',
    protocolTitle: 'PROTOCOL',
    noteLabel: 'NOTE',
    disclaimer:
        'This does not replace professional help. Call emergency services when you can.',
    inputPrompt: 'OPR>',
    inputHint: 'type here...',
    statusLeft: 'SIGNAL: NONE · DATA: ON DEVICE',
    modeField: 'MODE: FIELD',
    modeBunker: 'MODE: BUNKER',
    emptyTitle: 'Pick your situation or type.',
    emptyBody: 'Answers will appear here.',
    reasonLabel: 'REASON',
    sosProtocol: 'SOS PROTOCOL',
    sosEndTitle: 'SOS ACTIVE',
    sosEndBody: 'Leave bunker mode and return to normal mode?',
    sosEndConfirm: 'RETURN TO NORMAL',
    send: 'Send',
    settings: 'Settings',
    sosCancel: 'CANCEL',
    sosStart: 'START SOS',
  );
}
