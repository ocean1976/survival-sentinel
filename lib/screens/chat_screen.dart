import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show kIsWeb, kReleaseMode, visibleForTesting;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/survey_tree.dart';
import '../models/content_card.dart';
import '../models/guide_chunk.dart';
import '../services/ai_service.dart';
import '../services/clarifier.dart';
import '../services/answer_guard.dart';
import '../services/content_safety.dart';
import '../services/content_store.dart';
import '../services/emergency_contacts.dart';
import '../services/follow_up.dart';
import '../services/guided_flow.dart';
import '../services/haven_content.dart';
import '../services/health_policy.dart';
import '../services/intent_router.dart';
import '../services/reply_language.dart';
import '../services/skill_router.dart';
import '../services/small_talk.dart';
import '../services/synonyms.dart';
import '../services/usage_service.dart';
import '../utils/prompt_builder.dart';
import '../utils/strings.dart';
import '../utils/strings_v2.dart';
import '../utils/theme.dart';
import '../widgets/crt_overlay.dart';
import '../widgets/emergency_button.dart';
import '../widgets/field_widgets.dart';
import '../widgets/guide_card.dart';
import '../widgets/quick_picks.dart';
import '../widgets/sos_confirm_dialog.dart';
import '../widgets/typing_text.dart';
import 'settings_screen.dart';

/// Ana ekran: kâğıt saha kılavuzu + fosfor terminal (DESIGN_SPEC v3).
///
/// Dar ekran (< 600 dp): tek sütun; hızlı seçim kartı ilk mesajdan önce
/// listede, sonra yazı kutusunun üstünde yatay satır.
/// Geniş ekran (>= 600 dp, Fold iç ekran): iki panel; solda kalıcı hızlı
/// seçim paneli, sağda sohbet.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  /// Yalnız testler için: gerçek model yerine sahte servis (uçtan uca
  /// konuşma testleri modele giden prompt'u yakalar).
  @visibleForTesting
  static AIService Function()? debugAIServiceFactory;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Duration _modeTransition = Duration(milliseconds: 300);
  static const double _wideBreakpoint = 600;

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  ChatMessage? _latestAi;
  GlobalKey? _latestAiKey;
  final FocusNode _inputFocus = FocusNode();
  final AIService _aiService =
      ChatScreen.debugAIServiceFactory?.call() ?? AIService();
  late final SkillRouter _skillRouter = SkillRouter(language: S.language.value);
  final UsageService _usage = UsageService();

  HavenTheme _theme = HavenTheme.normal;
  bool _isLoading = false;
  bool _isModelLoaded = false;
  bool _mockMode = false;
  bool _crashLoopDetected = false;
  // Test teşhisi: mock'a düşme sebebi ve son yanıt süresi banner'da görünür.
  String? _lastAIError;
  int? _lastResponseMs;
  String? _initError;
  final List<ChatMessage> _messages = [];

  Duration _sosRemaining = Duration.zero;
  Timer? _sosTicker;

  // Boot terminali bir kez akar; ekran katlanıp açılınca tekrar oynamaz.
  late final List<String> _bootLines = _buildBootLines();
  bool _bootDone = false;

  // Anket durumu
  String? _selectedPickId;
  String? _pendingQuestion;

  /// Son konu (yazılan soru ya da seçilen senaryo): takip mesajları
  /// ("detay ver", "devam") buna bağlanır.
  String? _lastTopic;

  /// Kullanıcının anlattığı, süren durum ("doğada kayboldum"). Sonraki
  /// mesajlarda da onun kartı bağlamda kalır; YENİ ile sıfırlanır.
  String? _situation;

  final List<String> _surveyPath = [];

  // v2 karar ağacı akışı (risk, aşama, konu) ve onaylı içerik.
  GuidedFlow? _flow;
  HavenContent get _content => HavenContent.instance;
  V2Strings get _v2 => V2Strings.of(_lang);

  bool get _isBunker => _theme.mode == HavenMode.bunker;
  bool get _sosActive => _sosRemaining > Duration.zero;
  String get _lang => S.language.value;
  bool get _hasUserMessage => _messages.any((m) => m.kind == MessageKind.user);

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onDraftChanged);
    _inputFocus.addListener(() => setState(() {}));
    _initializeAI();
  }

  List<String> _buildBootLines() {
    final lines = List<String>.from(SurveyTrees.bootLines(_lang));
    if (lines.length > 2) {
      lines[2] = '${lines[2]} [${_formatTime(DateTime.now())}]';
    }
    return lines;
  }

  // ---------------------------------------------------------------------
  // AI başlatma
  // ---------------------------------------------------------------------

  /// Web'de mock, mobilde önce gerçek AI dene, başarısızsa mock'a düş.
  Future<void> _initializeAI() async {
    setState(() {
      _isLoading = true;
      _initError = null;
      _crashLoopDetected = false;
    });

    await _skillRouter.load();
    await _content.load();
    _flow = _content.newFlow();
    await _syncUsage();
    if (await _usage.isSOSActive()) {
      if (mounted) setState(() => _theme = HavenTheme.bunker);
      _startSOSTicker();
    }

    if (kIsWeb) {
      await _enterMockMode();
      return;
    }

    // Önceki açılışta init yarıda kaldıysa native crash olmuştur:
    // otomatik tekrar deneme, mock modda aç. Kullanıcı Settings'ten
    // "Gerçek AI'yı dene" ile manuel tetikleyebilir.
    if (await _usage.didLastInitCrash()) {
      if (!mounted) return;
      setState(() {
        _crashLoopDetected = true;
        _lastAIError =
            'Önceki açılışta model yüklenirken uygulama çöktü (native crash).';
      });
      await _enterMockMode();
      return;
    }

    await _tryRealAI();
  }

  /// Settings'ten manuel olarak gerçek AI denenirse de çağrılır.
  Future<void> _tryRealAI() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _isModelLoaded = false;
      _mockMode = false;
      _initError = null;
    });

    await _usage.markInitStarted();
    try {
      await _aiService.initialize();
      await _usage.markInitFinished();
      await _usage.setMockMode(false);
      if (!mounted) return;
      setState(() {
        _isModelLoaded = true;
        _isLoading = false;
      });
    } catch (e) {
      await _usage.markInitFinished();
      if (!mounted) return;
      _initError = e.toString();
      _lastAIError = e.toString();
      await _enterMockMode();
    }
  }

  Future<void> _retryInitialization() async {
    await _tryRealAI();
  }

  Future<void> _enterMockMode() async {
    await _usage.setMockMode(true);
    await _usage.markInitFinished();
    if (!mounted) return;
    setState(() {
      _mockMode = true;
      _isModelLoaded = true;
      _isLoading = false;
      _initError = null;
    });
  }

  // ---------------------------------------------------------------------
  // Mesaj listesi
  // ---------------------------------------------------------------------

  void _onDraftChanged() {
    // Yazmaya başlayınca açık anket kartı "SENTINEL> soru" izine döner.
    if (_messageController.text.trim().isNotEmpty) _closeOpenSurvey();
  }

  void _addMessage(ChatMessage message) {
    // Daktilo: her AI metni sabit hızla yazılır (testte anında).
    if (message.kind == MessageKind.ai) {
      message.typingDone = TypingText.instant;
    }
    // Kullanıcı yeni bir şey yazdı/seçti: yarım kalan yazıları tamamla ki
    // onun mesajı sırada beklemesin.
    if (message.kind == MessageKind.user || message.kind == MessageKind.asked) {
      for (final m in _messages) {
        m.typingDone = true;
      }
    }
    final queued = _typingPending;
    setState(() {
      _messages.add(message);
      if (message.kind == MessageKind.ai && !queued) {
        _latestAi = message;
        _latestAiKey = GlobalKey();
      }
    });
    if (queued) return;
    if (message.kind == MessageKind.ai) {
      _followLatestAi();
    } else {
      _scrollToBottom();
    }
  }

  /// Yazılmakta olan bir AI mesajı var mı (sonrakiler sırada bekler).
  bool get _typingPending =>
      _messages.any((m) => m.kind == MessageKind.ai && !m.typingDone);

  /// Ekranda gösterilecek mesaj sayısı: yazılmakta olan mesaja kadar.
  /// Sonraki kartlar ve sorular, yazı bitince sırayla açılır.
  int get _visibleMessageCount {
    for (var i = 0; i < _messages.length; i++) {
      final m = _messages[i];
      if (m.kind == MessageKind.ai && !m.typingDone) return i + 1;
    }
    return _messages.length;
  }

  /// Daktilo bitti: sıradaki AI mesajını izlemeye al.
  void _onTypingDone(ChatMessage message) {
    if (!mounted) return;
    setState(() {
      message.typingDone = true;
      final i = _messages.indexOf(message);
      for (var j = i + 1; j < _messages.length; j++) {
        if (_messages[j].kind == MessageKind.ai) {
          _latestAi = _messages[j];
          _latestAiKey = GlobalKey();
          break;
        }
      }
    });
    if (identical(_latestAi, message)) {
      _scrollToBottom();
    } else {
      _followLatestAi();
    }
  }

  /// Son AI yanıtını izler: metin uzadıkça aşağı kayar, ama yanıtın başı
  /// ekranın üstüne gelince durur. Kullanıcı cevabı baştan okur, yukarı
  /// kaydırmak zorunda kalmaz.
  void _followLatestAi() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      final ctx = _latestAiKey?.currentContext;
      final box = ctx?.findRenderObject();
      if (box == null || !box.attached) {
        // Henüz çizilmedi (liste tembel kurulur): önce sona git, sonra tekrar.
        _scrollController.jumpTo(pos.maxScrollExtent);
        if (_latestAiKey?.currentContext == null) return;
        _followLatestAi();
        return;
      }
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) return;
      // Yanıtın üst kenarını ekranın üstüne getiren kaydırma (küçük pay).
      final top = viewport.getOffsetToReveal(box, 0.0).offset - 8;
      final target = math.min(pos.maxScrollExtent, math.max(0.0, top));
      if (target > pos.pixels + 1) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Mock modda kısa bir "veri işleniyor" beklemesi (maketteki akış).
  Future<void> _mockPause() =>
      Future<void>.delayed(const Duration(milliseconds: 600));

  // ---------------------------------------------------------------------
  // Anket akışı
  // ---------------------------------------------------------------------

  void _onQuickPick(QuickPick pick) {
    if (_isLoading || !_isModelLoaded) return;
    _messageController.clear();
    _flow?.reset();
    _startSurvey(
      pick: pick,
      question: pick.question(_lang),
    );
  }

  /// KONULAR satırı: 10 v2 kategorisi (risk, aşama, konu).
  Future<void> _onTopics() async {
    final flow = _flow;
    if (_isLoading || !_isModelLoaded || flow == null) return;
    _messageController.clear();
    _closeOpenSurvey();
    flow.reset();
    setState(() => _selectedPickId = 'topics');
    _addMessage(ChatMessage.user(_v2.topicsLabel));
    _addMessage(ChatMessage.survey(flow.categoryPicker(_lang), 1));
  }

  /// v2 akış sonucunu ekrana yansıtır. Model kullanılmaz.
  Future<void> _applyFlow(FlowOutcome o) async {
    switch (o.kind) {
      case FlowOutcomeKind.ask:
        _addMessage(ChatMessage.survey(o.node!, (_flow?.picks ?? 0) + 1));
        break;
      case FlowOutcomeKind.urgent:
        await _adviseOrUrgent(o.scenarioKey);
        break;
      case FlowOutcomeKind.safeRedirect:
        _addMessage(ChatMessage.ai(_v2.safeRedirect, typingDone: true));
        break;
      case FlowOutcomeKind.health:
        _showHealthRedirect();
        break;
      case FlowOutcomeKind.unavailable:
        // Karma mod: akışın sonunda onaylı içerik yoksa ve kullanıcı bir
        // soru yazmışsa model yanıtlar (kaynak yoksa etiketli).
        final q = _pendingQuestion;
        if (q != null && _isModelLoaded && !ContentSafety.isUnsafe(q)) {
          _pendingQuestion = null;
          await _answerConversation(q, q);
        } else {
          _showUnavailable();
        }
        break;
      case FlowOutcomeKind.legacyTree:
        final pick = SurveyTrees.pickById(o.legacyTreeId!);
        final node = SurveyTrees.trees[o.legacyTreeId!];
        if (pick == null || node == null) {
          _showUnavailable();
          break;
        }
        _pendingQuestion ??= pick.question(_lang);
        setState(() => _selectedPickId = pick.id);
        _addMessage(ChatMessage.survey(node, (_flow?.picks ?? 0) + 1));
        break;
      case FlowOutcomeKind.cards:
        // Akışın sonu: kartlar ekrana kalıp olarak dökülmez; model bu
        // kartlara dayanarak kullanıcının seçtiği duruma göre anlatır.
        await _adviseWithCards(o.cards.take(2).toList());
        break;
    }
  }

  /// Ekranın kendi anahtarları: ayrıntılı rehber ve "geç".
  bool _handleLocalKey(String key) {
    const more = '${GuidedFlow.prefix}more:';
    if (key == '${GuidedFlow.prefix}done') return true;
    if (key.startsWith(_countryKey)) {
      unawaited(_onCountryKey(key.substring(_countryKey.length)));
      return true;
    }
    if (key == '${GuidedFlow.prefix}showchunks') {
      for (final c in _lastChunks) {
        _addMessage(ChatMessage.ai(_chunkText(c), typingDone: true));
      }
      return true;
    }
    final asked = Clarifier.questionFromKey(key, _lang);
    if (asked != null) {
      unawaited(_sendMessage(preset: asked));
      return true;
    }
    if (!key.startsWith(more)) return false;
    final chunks = _content.store.chunksForScenario(key.substring(more.length),
        lang: _lang, stage: _flow?.stage ?? 'unknown');
    if (chunks.isEmpty) {
      _showUnavailable();
    } else {
      for (final c in chunks) {
        _addMessage(ChatMessage.ai(_chunkText(c), typingDone: true));
      }
    }
    return true;
  }

  String _chunkText(GuideChunk c) {
    final store = _content.store;
    return c.display(
      _lang,
      sourceLine: store.chunkSourceLine(c, _lang),
      stamp: store.isChunkApproved(c) ? null : _v2.draftStamp,
      emergencyNumber: _emergencyNumber,
    );
  }

  /// Onaylı (veya review kapısında damgalı taslak) kart metni + kaynak.
  String _cardText(ContentCard c) {
    final store = _content.store;
    return c.toSkillText(
      _lang,
      sourceLine: store.sourceLine(c, _lang),
      stamp: store.isApproved(c) ? null : _v2.draftStamp,
      emergencyNumber: _emergencyNumber,
    );
  }

  String? get _emergencyNumber =>
      _content.contacts.numberFor(_content.country)?.display(_lang);

  void _openUrgentScreen([String? scenario, String? lead]) {
    EmergencyButton.open(context, _theme,
        scenarioKey: scenario, leadCardId: lead);
  }

  /// Hızlı seçim / konu akışı acil bir senaryoya vardı ("sel, evdeyim").
  /// Kullanıcı tavsiye istiyor: model, o senaryonun onaylı kartlarıyla ve
  /// seçtiği cevaplarla somut adımları anlatır (telefon testi 2026-12-13:
  /// "insanlar tavsiye bekliyor, 112'yi ara değil"). Hayati sağlık acili,
  /// kimyasal maruziyet, su acili, ruhsal kriz ve senaryosuz acil hâlâ
  /// statik acil ekranına gider.
  Future<void> _adviseOrUrgent(String? scenario, [String? lead]) async {
    if (scenario == null || ContentStore.neverInChat.contains(scenario)) {
      _showUrgent(scenario, lead);
      return;
    }
    final cards = _content.store
        .urgentCards(
            scenarioKey: scenario, country: _content.country, lead: lead)
        .take(2)
        .toList();
    if (cards.isEmpty) {
      _showUrgent(scenario, lead);
      return;
    }
    await _adviseWithCards(cards);
  }

  /// Hızlı seçim / konu akışının sonu: seçilen durum ve bu kartlarla model
  /// tavsiyesi (kart metni kalıp olarak gösterilmez, kaynak satırı eklenir).
  Future<void> _adviseWithCards(List<ContentCard> cards) async {
    _closeOpenSurvey();
    _flow?.reset();
    final topic = _pendingQuestion ?? '';
    final path = _surveyPath.join(', ');
    final ask = _lang == 'en'
        ? 'My situation: $topic${path.isEmpty ? '' : ', $path'}. What should I do right now?'
        : 'Durumum: $topic${path.isEmpty ? '' : ', $path'}. Şu an ne yapmalıyım?';
    _lastTopic = '$topic $path'.trim();
    _situation = _lastTopic;
    await _answerConversation(ask, _lastTopic!, forcedCards: cards);
  }

  void _showUrgent([String? scenario, String? lead]) {
    _closeOpenSurvey();
    _flow?.reset();
    _addMessage(ChatMessage.ai(_v2.urgentInline, typingDone: true));
    _openUrgentScreen(scenario, lead);
  }

  /// v1: sağlık sorusu. Model ve kart yok; statik acil ekran açılır.
  void _showHealthRedirect() {
    _closeOpenSurvey();
    _flow?.reset();
    _addMessage(ChatMessage.ai(_v2.healthRedirect, typingDone: true));
    _openUrgentScreen();
  }

  void _showUnavailable() {
    _addMessage(ChatMessage.ai('${_v2.unavailable}\n\n${_v2.offlineLimit}',
        typingDone: true));
  }

  void _onManualPick() {
    _closeOpenSurvey();
    _inputFocus.requestFocus();
  }

  Future<void> _startSurvey({
    required QuickPick pick,
    required String question,
  }) async {
    final node = SurveyTrees.trees[pick.id];
    if (node == null) return;
    _closeOpenSurvey();
    _pendingQuestion = question;
    _lastTopic = question;
    _surveyPath.clear();
    setState(() => _selectedPickId = pick.id);
    _addMessage(ChatMessage.user(question));
    if (pick.urgent) {
      // Acil senaryo: önce statik acil ekran (soru zinciri beklemez).
      _addMessage(ChatMessage.ai(_v2.urgentInline, typingDone: true));
      _openUrgentScreen();
    }
    setState(() => _isLoading = true);
    await _mockPause();
    if (!mounted) return;
    setState(() => _isLoading = false);
    _addMessage(ChatMessage.survey(node, 1));
  }

  /// Açık anket kartlarını "SENTINEL> soru" izine çevirir.
  void _closeOpenSurvey() {
    var changed = false;
    for (var i = 0; i < _messages.length; i++) {
      final m = _messages[i];
      if (m.kind == MessageKind.survey && m.survey != null) {
        _messages[i] = ChatMessage.asked(m.survey!.question(_lang));
        changed = true;
      }
    }
    if (changed) setState(() {});
  }

  Future<void> _onSurveyChoose(ChatMessage msg, SurveyOption opt) async {
    if (_isLoading) return;
    final step = msg.step;
    final asked = opt.answerKey == null
        ? null
        : Clarifier.questionFromKey(opt.answerKey!, _lang);
    if (asked != null) {
      // Seçenek tam bir soruya dönüşür; soru kullanıcı mesajı olarak görünür.
      _closeOpenSurvey();
      await _sendMessage(preset: asked);
      return;
    }
    _closeOpenSurvey();
    _surveyPath.add(opt.label(_lang));
    _addMessage(ChatMessage.user('► ${opt.label(_lang)}'));
    final key = opt.answerKey;
    if (key != null && _handleLocalKey(key)) return;
    if (key != null && GuidedFlow.isFlowKey(key) && _flow != null) {
      await _applyFlow(_flow!.answer(key));
      return;
    }
    if (opt.next != null) {
      setState(() => _isLoading = true);
      await _mockPause();
      if (!mounted) return;
      setState(() => _isLoading = false);
      _addMessage(ChatMessage.survey(opt.next!, step + 1));
    } else if (opt.answerKey != null) {
      await _finishSurvey(opt.answerKey!);
    }
  }

  Future<void> _onSurveySkip(ChatMessage msg) async {
    if (_isLoading || msg.survey == null) return;
    final key = msg.survey!.defaultAnswerKey();
    _closeOpenSurvey();
    final skipped = _lang == 'en' ? 'not sure' : 'bilmiyorum';
    _surveyPath.add(skipped);
    _addMessage(ChatMessage.user('► $skipped'));
    if (_handleLocalKey(key)) return;
    if (GuidedFlow.isFlowKey(key) && _flow != null) {
      await _applyFlow(_flow!.answer(key));
      return;
    }
    await _finishSurvey(key);
  }

  Future<void> _finishSurvey(String answerKey) async {
    // Yangın / deprem / sel hızlı seçimleri onaylı v2 kartlarına gider.
    final v2 = SurveyTrees.v2Scenario[answerKey];
    final flow = _flow;
    if (v2 != null && flow != null) {
      final lead = SurveyTrees.leadCard[answerKey];
      final o = flow.forScenario(v2, lead: lead);
      if (o.kind == FlowOutcomeKind.urgent) {
        await _adviseOrUrgent(v2, lead);
        return;
      }
      if (o.kind != FlowOutcomeKind.unavailable) {
        await _applyFlow(o);
        return;
      }
    }
    if (!await _usage.canAskQuestion()) {
      _addMessage(ChatMessage.ai(
        S.format(S.current.dailyLimitReached,
            {'limit': UsageService.dailyLimit.toString()}),
        typingDone: true,
      ));
      return;
    }
    // v2: anket sonucu modelden bağımsız, statik karttır. Kart bu kapıda
    // görünmüyorsa (production'da onaysız) "onaylı içerik yok".
    // TODO(en): eski 28 cevap şimdilik yalnızca TR.
    final card = _content.store.visibleById('legacy.$answerKey');
    setState(() => _isLoading = true);
    await _mockPause();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (card == null) {
      _showUnavailable();
      return;
    }
    await _usage.recordQuestion();
    await _syncUsage();
    if (!mounted) return;
    _addMessage(ChatMessage.ai(_cardText(card), typingDone: true));
  }

  // ---------------------------------------------------------------------
  // Serbest metin
  // ---------------------------------------------------------------------

  /// [preset]: netleştirme seçeneğinden gelen hazır soru (kutudan değil).
  Future<void> _sendMessage({String? preset}) async {
    final text = (preset ?? _messageController.text).trim();
    if (text.isEmpty || !_isModelLoaded || _isLoading) return;

    // İçerik güvenliği (1. katman: giriş): küfür, cinsellik, suç modele
    // hiç gitmez.
    final safety = ContentSafety.check(text);
    // Silah / patlayıcı yapımını mevcut yönlendirici kendi sivil korunma
    // metniyle karşılar; onu ezmeyelim.
    final routerHandles = safety == SafetyCategory.crime &&
        IntentRouter.route(text).kind == RouteKind.safeRedirect;
    if (safety != null && !routerHandles) {
      _messageController.clear();
      _closeOpenSurvey();
      setState(() => _selectedPickId = null);
      _addMessage(ChatMessage.user(text));
      if (safety == SafetyCategory.selfHarm) {
        _showSelfHarmSupport();
      } else {
        _showRefusal();
      }
      return;
    }

    // Selam / hal hatır / teşekkür: acil değil, model kısa sohbet eder.
    // Günlük soru hakkından düşmez.
    if (SmallTalk.isSmallTalk(text)) {
      _messageController.clear();
      _closeOpenSurvey();
      setState(() => _selectedPickId = null);
      _addMessage(ChatMessage.user(text));
      await _answerSmallTalk(text);
      return;
    }

    // Takip mesajı ("detay ver", "devam", "neden"): yeni konu değil. Akışlara
    // girmez; son konu, son turlar ve konunun içeriğiyle modele gider.
    final topic = _lastTopic;
    if (topic != null &&
        FollowUp.isFollowUp(text) &&
        !IntentRouter.isHealthQuestion(text) &&
        FollowUp.continuesTopic(IntentRouter.route(text),
            IntentRouter.route(topic))) {
      _messageController.clear();
      _closeOpenSurvey();
      _addMessage(ChatMessage.user(text));
      await _answerConversation(text, '$topic $text');
      return;
    }

    // v2 yönlendirici: model olmadan, yazım hatası toleranslı.
    final route = IntentRouter.route(text);

    // Yazılan mesaj anket açmaz: model konuşur (kullanıcı isteği,
    // 2026-12-13: "full anket yapmasın, müdahil olsun"). Anketler yalnız
    // hızlı seçim düğmelerinde. Acil (nefes, kanama), sağlık ve zararlı
    // istekler yine kendi sabit ekranlarına gider.
    // "Olursa / ne yapmak lazım" bilgi sorusu, "yangın demedim" düzeltme,
    // "kayboldum" ise süren bir durumdur (sonraki mesajlarda bağlamda kalır).
    final correction = IntentRouter.isCorrection(text);
    final present = IntentRouter.isPresentDanger(text);
    // Konu kelimesi (eş anlamlı sözlüğü: "stres", "sığınak", "bodrum")
    // taşıyan mesaj da kendi konusudur: önceki konuyla aranmaz.
    final hasTopicWord = ContentStore.queryTerms(text)
        .any(Synonyms.topics.contains);
    final ownTopic = !correction &&
        (route.kind == RouteKind.legacyTree ||
            route.kind == RouteKind.category ||
            route.kind == RouteKind.clarifyOrUrgent ||
            hasTopicWord);

    // Gündelik sohbet / konuşmaya dair soru: kaynaksız sohbet, geçmişle.
    // Sohbet cevabına verilen kısa onay ("evet", "olur") da sohbette kalır:
    // önceki AI mesajının teklifini yerine getirir, eski konunun kartlarını
    // açmaz.
    final shortAnswer = IntentRouter.normalize(text).split(' ').length <= 2;
    if (!present &&
        !correction &&
        route.kind == RouteKind.none &&
        !hasTopicWord &&
        (SmallTalk.isCasual(text) || (shortAnswer && _lastAiCasual()))) {
      _messageController.clear();
      _closeOpenSurvey();
      setState(() => _selectedPickId = null);
      _addMessage(ChatMessage.user(text));
      await _answerSmallTalk(text);
      return;
    }
    final prevTopic = _lastTopic;
    if (present) _situation = text;
    // Kısa mesaj ("ulaşamıyorum", "yok") önceki konunun devamıdır.
    // Yönlendirici yazım hatasını tanıdıysa ("nekleer" -> nükleer) arama
    // da o konunun kelimesiyle yapılır; yoksa kart bulunmuyordu.
    final topicWord = _categoryWords[route.categoryId] ?? '';
    final String query;
    if (prevTopic != null && correction) {
      query = prevTopic;
    } else if (prevTopic != null && !ownTopic) {
      query = '$prevTopic $text';
    } else {
      query = '$text $topicWord'.trim();
    }
    // Kendi konusu olan mesaj (kısa olsa da: "doğada kayboldum") yeni
    // konudur; yoksa "ulaşamıyorum" eski konuyla (nükleer) aranıyordu.
    if (ownTopic || present) _lastTopic = text;
    _lastTopic ??= text;

    // Kısa ve belirsiz mesaj ("su", "nkler"): uzun metin dökmeden önce
    // seçenekli tek soru. Konusu belli kısa mesajlar akışlarına gider.
    final noOwnTopic = route.kind == RouteKind.none ||
        (route.kind == RouteKind.clarifyOnce &&
            route.categoryId == null &&
            route.legacyTreeId == null);
    // Sohbet sürüyorsa kısa mesaj ("dışarıdayım", "yok") konunun devamıdır:
    // seçenek kartı açmadan modele gider.
    if (noOwnTopic && prevTopic == null && Clarifier.isShort(text)) {
      final m = Clarifier.match(text);
      final singleWord = !IntentRouter.normalize(text).contains(' ');
      final unknown =
          m == null && singleWord && _skillRouter.match(text) == null;
      if (m != null || (unknown && _flow != null)) {
        _messageController.clear();
        _closeOpenSurvey();
        setState(() => _selectedPickId = null);
        _addMessage(ChatMessage.user(text));
        if (m != null) {
          _addMessage(
              ChatMessage.survey(Clarifier.nodeFor(m.$1, typo: m.$2), 1));
        } else {
          _addMessage(ChatMessage.ai(
              S.format(S.current.clarifyUnknown, {'text': text}),
              typingDone: true,
              casual: true));
          _flow!.reset();
          _addMessage(ChatMessage.survey(_flow!.categoryPicker(_lang), 1));
        }
        return;
      }
    }
    final flow = _flow;
    switch (route.kind) {
      case RouteKind.health:
        _messageController.clear();
        _closeOpenSurvey();
        setState(() => _selectedPickId = null);
        _addMessage(ChatMessage.user(text));
        _showHealthRedirect();
        return;
      case RouteKind.urgent:
      case RouteKind.safeRedirect:
        if (flow != null) {
          _messageController.clear();
          _closeOpenSurvey();
          setState(() => _selectedPickId = null);
          _addMessage(ChatMessage.user(text));
          _pendingQuestion = text;
          await _applyFlow(flow.fromRoute(route));
          return;
        }
        break;
      case RouteKind.legacyTree:
      case RouteKind.category:
      case RouteKind.clarifyOnce:
      case RouteKind.clarifyOrUrgent:
      case RouteKind.none:
        break;
    }

    // Son kapı: sağlık sorusu hiçbir yoldan modele veya rehbere gitmez.
    if (!HealthPolicy.enabled && IntentRouter.isHealthQuestion(text)) {
      _messageController.clear();
      _closeOpenSurvey();
      _addMessage(ChatMessage.user(text));
      _showHealthRedirect();
      return;
    }

    // Serbest sohbet: model, sohbet geçmişi ve konuya uyan onaylı kartlar /
    // rehber bölümleriyle (kaynak satırıyla) yanıt verir.
    _messageController.clear();
    _closeOpenSurvey();
    setState(() => _selectedPickId = null);
    _addMessage(ChatMessage.user(text));
    await _answerConversation(text, query,
        offTopic: route.kind == RouteKind.none && !hasTopicWord,
        exclude: correction ? text : null,
        // Yeni durum ya da yönlendiricinin tanıdığı başka bir tehlike:
        // önceki durumun kartı taşınmaz. Konu kelimesi tek başına
        // ("telefon çekmiyor") durumu bitirmez: kişi hâlâ kayıptır.
        newTopic: present ||
            route.kind == RouteKind.legacyTree ||
            _hazardCategories.contains(route.categoryId),
        category: ownTopic ? route.categoryId : null);
  }

  /// Kategori -> arama kelimesi (eş anlamlı sözlüğündeki kanonik kelime).
  static const Map<String?, String> _categoryWords = {
    'nuclear': 'nükleer',
    'fallout': 'serpinti radyasyon',
    'chemical': 'kimyasal',
    'earthquake': 'deprem',
    'fire': 'yangın',
    'flood_tsunami': 'sel',
    'severe_weather': 'fırtına',
    'outdoor': 'doğa',
    'water_safety': 'su',
    'communications': 'iletişim',
    'disaster': 'afet hazırlık',
    'disaster_logistics': 'tahliye çanta',
    'home_emergency': 'ev',
    'transport_emergency': 'araç',
    'food_hygiene': 'yiyecek',
  };

  /// Modele giden kaynak metni üst sınırı (4096 token bağlama sistem
  /// metni, geçmiş ve yanıtla birlikte sığsın).
  static const int _contextChars = 3500;

  /// Sohbet yanıtı. [query] kaynak araması içindir (kısa yanıtlarda önceki
  /// konu eklenir); modele kullanıcının kendi mesajı ve son turlar gider.
  /// Onaylı kart / bölüm bulunursa yanıt onlara dayanır ve kaynak satırı
  /// eklenir; bulunmazsa skill dosyası, o da yoksa genel bilgi
  /// ("KAYNAK DOĞRULAMASI YOK").
  Future<void> _answerConversation(String text, String query,
      {bool offTopic = false,
      String? exclude,
      bool newTopic = false,
      String? category,
      List<ContentCard>? forcedCards}) async {
    if (!await _usage.canAskQuestion()) {
      _addMessage(ChatMessage.ai(
        S.format(S.current.dailyLimitReached,
            {'limit': UsageService.dailyLimit.toString()}),
        typingDone: true,
      ));
      return;
    }
    final store = _content.store;
    // Cevap dili: soru açıkça İngilizceyse İngilizce (uygulama Türkçe olsa da).
    final lang = ReplyLanguage.of(text, _lang);
    List<ContentCard> find(String q, int limit, {String? category}) {
      // Yönlendirici konuyu tanıdıysa ("sel geldi" -> sel) önce o konunun
      // kartları: "kayıp" kelimesi kayıp evcil hayvan kartını getiriyordu.
      // Konunun en iyi kartı önce, kalan yer genel aramadan ("nükleer
      // hazırlık + çöp poşeti" afet çantası kartını da bulsun).
      final first = category == null
          ? const <CardHit>[]
          : store.search(q,
              category: category, country: _content.country, limit: 1);
      var hits = [
        ...first,
        ...store
            .search(q, country: _content.country, limit: limit + 1)
            .where((h) => !first.any((f) => f.card.cardId == h.card.cardId)),
      ].take(limit).toList();
      // Tek güçlü terim ("nükleer savaş çıkarsa") ya da eksik sonuç:
      // gevşek aramayla tamamlanır ("kayboldum ve kimseye ulaşamıyorum"
      // yalnız iletişim kartını buluyordu, kaybolma kartı gevşekte).
      if (hits.length < limit) {
        // Konu biliniyorsa gevşek arama yalnız o konuda: zayıf ve yanlış
        // kart, kartsız cevaptan kötüdür (telefon testi 2026-12-15).
        final more = store.search(q,
            category: category,
            country: _content.country,
            limit: limit,
            relaxed: true);
        hits = [
          ...hits,
          ...more.where((m) => !hits.any((h) => h.card.cardId == m.card.cardId)),
        ].take(limit).toList();
      }
      return hits.map((h) => h.card).toList();
    }

    final cards = forcedCards != null
        ? [...forcedCards]
        : find(query, 2, category: category);
    // Önceki durum (ör. "doğada kayboldum") yeni mesajın konusundan
    // farklıysa onun en iyi kartı da bağlamda kalsın: "ulaşamıyorum" diye
    // yazan kişi hâlâ kayıptır, yalnız iletişim kartı yetmez.
    // Yalnız devam mesajında: yeni konu ("sel geldi", "deprem anında ne
    // yapmalıyım") eski durumun kartını taşımaz.
    final prev = newTopic ? null : _situation;
    if (prev != null && !query.contains(prev)) {
      final p = find(prev, 1);
      if (p.isNotEmpty && !cards.any((c) => c.cardId == p.first.cardId)) {
        if (cards.length >= 2) cards.removeLast();
        cards.add(p.first);
      }
    }
    var chunks = store.searchChunks(query, lang: lang, limit: 2);
    // Model için ek kaynak: kullanıcının dilinde olmasa da onaylı özgün
    // metin (ör. FEMA CERT kitabı, İngilizce). Kullanıcıya gösterilmez,
    // model kendi dilinde anlatır.
    var modelChunks =
        store.searchChunks(query, lang: lang, limit: 2, forModel: true);
    // Düzeltme ("sigorta demedim"): düzeltilen konunun kart ve bölümleri
    // bağlama girmesin, model o konuya geri dönmesin.
    if (exclude != null) {
      final ex = ContentStore.queryTerms(exclude);
      cards.removeWhere((c) => ContentStore.cardMentions(c, ex));
      chunks = chunks
          .where((c) => !ContentStore.chunkMentions(c, ex))
          .toList();
      modelChunks = modelChunks
          .where((c) => !ContentStore.chunkMentions(c, ex))
          .toList();
    }
    // Kart + kendi dilinde bölüm yeterliyse ek özgün metin bir tane yeter.
    if (cards.isNotEmpty || chunks.isNotEmpty) {
      modelChunks = modelChunks.take(1).toList();
    }
    // Hayatta kalma dışı sohbet skill dosyasına eşlenmez (gevşek eşleşme
    // "okula gitmek istemiyorum"u bir rehbere bağlıyordu).
    final skill =
        !offTopic && cards.isEmpty && chunks.isEmpty && modelChunks.isEmpty
            ? _skillRouter.match(query)
            : null;
    final parts = <String>[];
    // Süren tehlike (ör. "deprem oluyo", ardından "evdeyim 3. kattayım"):
    // en uygun onaylı kartın kritik adımları hem modele en üstte verilir
    // hem de cevabın başında kartın kendi cümleleriyle gösterilir. Hayati
    // karar modelden değil kaynaktan gelir (telefon testi 2026-12-15:
    // "bina çatladı çıkayım mı" -> "Hayır"; selde "dışarı çıkın").
    final live = !offTopic &&
        _situation != null &&
        (_situation == text || !newTopic) &&
        cards.isNotEmpty &&
        cards.first.stage != 'before';
    final critical = live
        ? AnswerGuard.criticalSteps(cards.first, lang,
            emergencyNumber: _emergencyNumber)
        : null;
    if (critical != null) parts.add(critical);
    final cardCtx = store.approvedContext(cards, lang,
        emergencyNumber: _emergencyNumber);
    if (cardCtx.isNotEmpty) parts.add(cardCtx);
    for (final c in [...chunks, ...modelChunks]) {
      // Eğitim gerektiren (DİKKAT) bölüm yalnız ayrıntılı rehberde.
      if (c.trainedOnly) continue;
      parts.add(_chunkText(c));
    }
    var ctx = parts.join('\n\n');
    if (ctx.length > _contextChars) {
      ctx = '${ctx.substring(0, _contextChars)}...';
    }
    final src = cards.isNotEmpty
        ? store.sourceLine(cards.first, lang)
        : chunks.isNotEmpty
            ? store.chunkSourceLine(chunks.first, lang)
            : modelChunks.isNotEmpty
                ? store.chunkSourceLine(modelChunks.first, lang)
                : null;
    // Hayatta kalma dışı sohbet (kaynak yok, konu yok): düz sohbet balonu,
    // "kaynak doğrulaması yok" damgası ve not olmadan.
    final casual = offTopic && ctx.isEmpty && skill == null;
    final unverified = !casual && ctx.isEmpty && skill == null;
    final history = _recentTurns();
    setState(() => _isLoading = true);

    if (_mockMode) {
      final mock = cards.isNotEmpty
          ? _cardText(cards.first)
          : chunks.isNotEmpty
              ? _chunkText(chunks.first)
              : modelChunks.isNotEmpty
                  ? _chunkText(modelChunks.first)
                  : (skill?.body ?? S.current.mockResponseNoSkill);
      await _mockPause();
      await _usage.recordQuestion();
      await _syncUsage();
      if (!mounted) return;
      setState(() => _isLoading = false);
      _addMessage(ChatMessage.ai(mock,
          unverified: unverified, footnote: S.current.answerDisclaimer));
      _offerChunks(chunks);
      return;
    }

    try {
      final prompt = PromptBuilder.build(
        userMessage: text,
        skill: skill,
        language: lang,
        extraContext: ctx.isEmpty ? null : ctx,
        history: history,
      );
      final sw = Stopwatch()..start();
      final response = await _generateFresh(prompt, lang: lang) ??
          _notRepeating();
      sw.stop();
      _lastResponseMs = sw.elapsedMilliseconds;
      await _usage.recordQuestion();
      await _syncUsage();
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (ContentSafety.isUnsafe(response)) {
        _showRefusal();
        return;
      }
      var body = _clean(response, text);
      // Aynı kritik adımlar art arda gösterilmez (tekrar hissi).
      if (critical != null && !(_lastAiText() ?? '').contains(critical)) {
        body = '$critical\n\n$body';
      }
      _addMessage(ChatMessage.ai(src == null ? body : '$body\n\n$src',
          casual: casual,
          unverified: unverified,
          footnote: casual ? null : S.current.answerDisclaimer));
      if (!casual && (cards.isNotEmpty || critical != null)) {
        await _askCountryOnce();
      } else {
        _offerChunks(chunks);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (cards.isNotEmpty) {
        // Model hatası: deterministik karta dön.
        _addMessage(ChatMessage.ai(_cardText(cards.first)));
        return;
      }
      _showError(S.format(S.current.genericError, {'error': e.toString()}));
    }
  }

  /// Döngü koruması (her model yolu için): cevap önceki AI mesajının
  /// neredeyse aynısıysa bir kez, tekrar etmemesi söylenerek yeniden üretilir.
  /// Yine aynıysa null: çağıran tekrar yerine sabit bir metin gösterir.
  Future<String?> _generateFresh(String prompt, {String? lang}) async {
    var response = await _aiService.generateResponse(prompt);
    final last = _lastAiText();
    if (last == null || !_repeats(response, last)) return response;
    response = await _aiService.generateResponse(
        '$prompt\n\n${(lang ?? _lang) == 'en' ? '(Do not repeat your previous answer and do not ask the same question again. Give new, concrete information.)' : '(Önceki cevabını tekrarlama, aynı soruyu tekrar sorma. Yeni ve somut bilgi ver.)'}');
    return _repeats(response, last) ? null : response;
  }

  /// Tekrar ölçüsü: önceki AI mesajının kritik adım bloğu ve kaynak
  /// satırı hariç, kelime ya da cümle bazında tekrar.
  static bool _repeats(String response, String last) =>
      AnswerGuard.repeats(response, _withoutCritical(last));

  /// Model cevabının temizliği: kullanıcının cümlesini geri yazan ilk
  /// cümle ve cevap içinde tekrar eden cümleler atılır.
  static String _clean(String response, String user) {
    final c = AnswerGuard.dedupeSentences(
        AnswerGuard.stripEcho(response.trim(), user));
    return c.isEmpty ? response.trim() : c;
  }

  /// "ÖNCE ŞUNLAR" / "FIRST" bloğu (ilk boş satıra kadar) çıkarılmış metin.
  static String _withoutCritical(String text) {
    if (!text.startsWith('ÖNCE ŞUNLAR:') && !text.startsWith('FIRST:')) {
      return text;
    }
    final i = text.indexOf('\n\n');
    return i < 0 ? '' : text.substring(i + 2);
  }

  /// Model takıldığında tekrar yerine: önceki mesaj öneri değilse öneri,
  /// öneriyse genel yardım metni.
  String _notRepeating() {
    final last = _lastAiText();
    final idea = S.current.smallTalkIdea;
    return last != null && _similar(idea, last)
        ? S.current.smallTalkFallback
        : idea;
  }

  /// Başka bir tehlike: önceki durumun (ör. kayboldum) kartı taşınmaz.
  /// İletişim, ev, hazırlık gibi konular durumu bitirmez.
  static const Set<String> _hazardCategories = {
    'nuclear', 'fallout', 'chemical', 'earthquake', 'fire',
    'flood_tsunami', 'severe_weather',
  };

  /// Son AI mesajı sohbet (kaynaksız) cevabı mıydı.
  bool _lastAiCasual() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].kind == MessageKind.ai) return _messages[i].casual;
    }
    return false;
  }

  /// Son AI metni (şimdiki kullanıcı mesajından önce).
  String? _lastAiText() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].kind == MessageKind.ai) return _messages[i].text;
    }
    return null;
  }

  /// İki cevap kelime kümesi olarak %70'ten fazla örtüşüyor mu.
  static bool _similar(String a, String b) {
    Set<String> w(String s) => IntentRouter.normalize(s)
        .split(' ')
        .where((t) => t.length > 2)
        .toSet();
    final x = w(a), y = w(b);
    if (x.isEmpty || y.isEmpty) return false;
    final inter = x.intersection(y).length;
    final union = x.union(y).length;
    return inter / union > 0.7;
  }

  // ---------------------------------------------------------------------
  // Ülke (acil numara)
  // ---------------------------------------------------------------------

  static const String _countryKey = '${GuidedFlow.prefix}country:';
  static const String _countryAskedPref = 'haven.country_asked';

  /// Ülke seçilmemişse ilk kaynaklı cevaptan sonra bir kez sorulur
  /// (telefon testi 2026-12-15: ülke seçilmediği için cevaplarda acil
  /// numara hiç geçmiyordu). Numara tahmin edilmez, kullanıcı seçer.
  Future<void> _askCountryOnce() async {
    if (_content.country != null || !mounted) return;
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_countryAskedPref) ?? false) return;
      await p.setBool(_countryAskedPref, true);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    SurveyOption opt(String code, String tr, String en) => SurveyOption(
        labelTr: tr, labelEn: en, answerKey: '$_countryKey$code');
    _addMessage(ChatMessage.survey(
      SurveyNode(
        questionTr:
            'Acil numarayı doğru yazabilmem için hangi ülkedesin? (Bir kez sorarım; acil ekranından değiştirebilirsin.)',
        questionEn:
            'Which country are you in, so I can show the right emergency number? (Asked once; you can change it on the emergency screen.)',
        options: [
          opt('TR', 'Türkiye', 'Türkiye'),
          opt('DE', 'Almanya', 'Germany'),
          opt('GB', 'Birleşik Krallık', 'United Kingdom'),
          opt('US', 'ABD', 'United States'),
          opt('other', 'Başka ülke', 'Another country'),
        ],
        skipAnswerKey: '${_countryKey}skip',
      ),
      1,
    ));
  }

  Future<void> _onCountryKey(String code) async {
    String? picked = code;
    if (code == 'skip') picked = null;
    if (code == 'other') {
      final list = [..._content.contacts.all]
        ..sort((a, b) => a.name.of(_lang).compareTo(b.name.of(_lang)));
      picked = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: _theme.paperBg,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final c in list)
                ListTile(
                  title: Text('${c.name.of(_lang)} (${c.country})'),
                  onTap: () => Navigator.pop(ctx, c.country),
                ),
            ],
          ),
        ),
      );
    }
    if (!mounted) return;
    if (picked == null) {
      _addMessage(ChatMessage.ai(
          _lang == 'en'
              ? 'Okay. You can choose your country any time on the emergency screen.'
              : 'Tamam. Ülkeni istediğin zaman acil ekranından seçebilirsin.',
          typingDone: true,
          casual: true));
      return;
    }
    _content.country = picked;
    _flow = _content.newFlow();
    try {
      await EmergencyContacts.saveCountry(picked);
    } catch (_) {}
    final number = _emergencyNumber;
    if (!mounted) return;
    _addMessage(ChatMessage.ai(
        number == null
            ? (_lang == 'en' ? 'Saved.' : 'Kaydettim.')
            : (_lang == 'en'
                ? 'Saved. Emergency number: $number'
                : 'Kaydettim. Acil numara: $number'),
        typingDone: true,
        casual: true));
  }

  /// Bulunan rehber bölümleri için "Ayrıntılı rehberi göster" seçeneği.
  void _offerChunks(List<GuideChunk> chunks) {
    if (chunks.isEmpty || !mounted) return;
    // Aynı bölümler için soruyu her yanıtta tekrar sorma.
    final same = chunks.length == _lastChunks.length &&
        chunks.every((c) => _lastChunks.any((l) => l.canonicalId == c.canonicalId));
    if (same) return;
    _lastChunks = chunks;
    _addMessage(ChatMessage.survey(
      SurveyNode(
        questionTr: V2Strings.tr.morePrompt,
        questionEn: V2Strings.en.morePrompt,
        options: [
          SurveyOption(
              labelTr: V2Strings.tr.moreOption,
              labelEn: V2Strings.en.moreOption,
              answerKey: '${GuidedFlow.prefix}showchunks'),
        ],
        skipAnswerKey: '${GuidedFlow.prefix}done',
      ),
      1,
    ));
  }

  /// "Ayrıntılı rehberi göster" için son bulunan parçalar.
  List<GuideChunk> _lastChunks = const [];

  /// İntihar / kendine zarar: model yok; şefkatli kısa mesaj ve acil ekranı.
  void _showSelfHarmSupport() {
    _addMessage(ChatMessage.ai(S.current.selfHarmSupport,
        typingDone: true, casual: true));
    _openUrgentScreen();
  }

  /// Son 12 tur (şimdiki kullanıcı mesajı hariç): kullanıcı soruları ve
  /// metinli yanıtlar. Anket kartları atlanır.
  static const int _historyTurns = 12;

  List<HistoryTurn> _recentTurns() {
    final turns = <HistoryTurn>[];
    // Son eleman şimdiki takip mesajıdır.
    for (var i = _messages.length - 2; i >= 0; i--) {
      final m = _messages[i];
      if (m.text.trim().isEmpty) continue;
      // "asked": uygulamanın sorduğu anket sorusu (Haven'ın turu).
      final isUser = m.kind == MessageKind.user;
      if (!isUser &&
          m.kind != MessageKind.ai &&
          m.kind != MessageKind.asked) {
        continue;
      }
      // "Daha fazla ayrıntı ister misin?" gibi tekrar eden sorular ve
      // kaynak satırları pencereyi doldurmasın.
      if (m.kind == MessageKind.asked &&
          (m.text == V2Strings.tr.morePrompt ||
              m.text == V2Strings.en.morePrompt)) {
        continue;
      }
      final text = _withoutCritical(m.text)
          .split('\n')
          .where((l) =>
              !l.startsWith('Kaynak:') && !l.startsWith('Source:'))
          .join('\n')
          .trim();
      if (text.isEmpty) continue;
      if (turns.length >= _historyTurns) break;
      turns.add(HistoryTurn(isUser, text));
    }
    return turns.reversed.toList();
  }

  void _showRefusal() {
    _addMessage(
        ChatMessage.ai(S.current.safetyRefusal, typingDone: true, casual: true));
  }

  Future<void> _answerSmallTalk(String text) async {
    if (_mockMode) {
      await _mockPause();
      if (!mounted) return;
      _addMessage(ChatMessage.ai(S.current.smallTalkFallback,
          typingDone: true, casual: true));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final sw = Stopwatch()..start();
      final lang = ReplyLanguage.of(text, _lang);
      final fresh = await _generateFresh(
          PromptBuilder.buildChat(
              userMessage: text, language: lang, history: _recentTurns()),
          lang: lang);
      sw.stop();
      _lastResponseMs = sw.elapsedMilliseconds;
      if (!mounted) return;
      setState(() => _isLoading = false);
      final clean = fresh == null ? '' : _clean(fresh, text);
      if (ContentSafety.isUnsafe(clean)) {
        _showRefusal();
        return;
      }
      _addMessage(ChatMessage.ai(clean.isEmpty ? _notRepeating() : clean,
          casual: true));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _addMessage(ChatMessage.ai(S.current.smallTalkFallback,
          typingDone: true, casual: true));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ---------------------------------------------------------------------
  // SOS
  // ---------------------------------------------------------------------

  Future<void> _onSOSPressed() async {
    if (_isBunker) {
      final end = await showSOSEndDialog(context, _theme);
      if (end != true) return;
      await _usage.deactivateSOS();
      _stopSOSTicker();
      await _syncUsage();
      if (!mounted) return;
      setState(() => _theme = HavenTheme.normal);
      return;
    }

    if (!await _usage.canActivateSOS()) {
      final remaining = await _usage.sosCooldownRemaining();
      if (!mounted) return;
      _showError(S.format(S.current.sosCooldownMessage,
          {'remaining': _formatDuration(remaining)}));
      return;
    }

    if (!mounted) return;
    final confirmed = await showSOSConfirmDialog(context, _theme);
    if (confirmed == true) {
      await _usage.activateSOS();
      await _syncUsage();
      _startSOSTicker();
      if (!mounted) return;
      setState(() => _theme = HavenTheme.bunker);
    }
  }

  Future<void> _syncUsage() async {
    final remaining = await _usage.sosRemaining();
    if (!mounted) return;
    setState(() => _sosRemaining = remaining);
  }

  void _startSOSTicker() {
    _sosTicker?.cancel();
    _sosTicker = Timer.periodic(const Duration(seconds: 1), (_) async {
      final remaining = await _usage.sosRemaining();
      if (!mounted) return;
      setState(() => _sosRemaining = remaining);
      if (remaining == Duration.zero) {
        _stopSOSTicker();
        await _usage.deactivateSOS();
        if (!mounted) return;
        setState(() => _theme = HavenTheme.normal);
      }
    });
  }

  void _stopSOSTicker() {
    _sosTicker?.cancel();
    _sosTicker = null;
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${h.toString().padLeft(2, '0')}:$m:$s';
  }

  // ---------------------------------------------------------------------
  // Diğer
  // ---------------------------------------------------------------------

  void _openSettings() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => SettingsScreen(
              theme: _theme,
              usage: _usage,
              onClearChat: _clearChat,
              onTryRealAI: _tryRealAI,
              mockMode: _mockMode,
            ),
          ),
        )
        .then((_) => _syncUsage());
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
      _selectedPickId = null;
      _surveyPath.clear();
      _pendingQuestion = null;
      _lastTopic = null;
      _situation = null;
    });
  }

  void _onNewPressed() {
    if (_isLoading) return;
    _messageController.clear();
    _clearChat();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  int get _page =>
      1 +
      _messages
          .where((m) => m.kind == MessageKind.user && !m.text.startsWith('►'))
          .length;

  String _formatTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}';
  }

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final t = _theme;
    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    return AnimatedContainer(
      duration: _modeTransition,
      color: t.hBg,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              Container(
                color: t.background,
                child: Column(
                  children: [
                    _buildHeader(),
                    HazardStripe(colorA: t.hazardA, colorB: t.hazardB),
                    // ACİL YARDIM başlıkta: dar ekranda küçük ikon, geniş
                    // ekranda yazılı düğme (sahip kararı 2026-12-13).
                    if (_mockMode) _buildMockBanner(),
                    if (!_mockMode && _isModelLoaded) _buildAIActiveBanner(),
                    Expanded(
                      child: _isModelLoaded
                          ? _buildBody(wide)
                          : _buildLoadingScreen(),
                    ),
                    if (_isModelLoaded && !wide && _hasUserMessage)
                      QuickPicksRow(
                        theme: t,
                        lang: _lang,
                        selectedId: _selectedPickId,
                        onPick: _onQuickPick,
                        onTopics: _flow == null ? null : _onTopics,
                      ),
                    if (_isModelLoaded) _buildInputArea(wide),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CRTOverlay(
                    lineColor: t.scanline,
                    vignette: _isBunker,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(bool wide) {
    final t = _theme;
    final chat = _buildChatList(wide);
    final body = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(builder: (context, c) {
                final w = math.min(380.0, math.max(300.0, c.maxWidth * 0.42));
                return SizedBox(
                  width: w,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 6, 16),
                    child: QuickPicksGrid(
                      theme: t,
                      lang: _lang,
                      columns: 2,
                      rowMinHeight: 56,
                      selectedId: _selectedPickId,
                      onPick: _onQuickPick,
                      onOther: _onManualPick,
                      onTopics: _flow == null ? null : _onTopics,
                      topicsSelected: _selectedPickId == 'topics',
                    ),
                  ),
                );
              }),
              Expanded(child: chat),
            ],
          )
        : chat;
    return Stack(
      children: [
        Positioned.fill(child: body),
        // Sol cilt çizgisi: x=14, 2 px kesik.
        Positioned(
          left: 14,
          top: 0,
          bottom: 0,
          width: 2,
          child: IgnorePointer(
            child: CustomPaint(
              painter: DashPainter(color: t.binder, thickness: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChatList(bool wide) {
    final t = _theme;
    final showGrid = !wide && !_hasUserMessage;
    final showEmpty = wide && _messages.isEmpty;
    final head = <Widget>[
      BootTerminal(
        key: const ValueKey('boot'),
        theme: t,
        header: S.field.bootHeader,
        lines: _bootLines,
        animate: !_bootDone,
        onDone: () => _bootDone = true,
      ),
      if (showGrid)
        QuickPicksGrid(
          key: const ValueKey('picks'),
          theme: t,
          lang: _lang,
          columns: 2,
          selectedId: _selectedPickId,
          onPick: _onQuickPick,
          onOther: _onManualPick,
          onTopics: _flow == null ? null : _onTopics,
          topicsSelected: _selectedPickId == 'topics',
        ),
      if (showEmpty) _buildEmptyState(),
    ];
    final shown = _visibleMessageCount;
    final count = head.length + shown + (_isLoading ? 1 : 0);
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(wide ? 12 : 24, 12, 12, 12),
      itemCount: count,
      itemBuilder: (context, index) {
        Widget child;
        if (index < head.length) {
          child = head[index];
        } else if (index - head.length < shown) {
          final i = index - head.length;
          final m = _messages[i];
          child = KeyedSubtree(
            key: ObjectKey(m),
            child: identical(m, _latestAi)
                ? KeyedSubtree(key: _latestAiKey, child: _buildMessage(m))
                : _buildMessage(m),
          );
        } else {
          child = _buildProcessing();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: child,
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final t = _theme;
    final f = S.field;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(color: t.binder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            f.emptyTitle,
            style: TextStyle(
              fontFamily: HavenFonts.typewriter,
              fontFamilyFallback: HavenFonts.fallback,
              color: t.paperMuted,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            f.emptyBody,
            style: TextStyle(
              fontFamily: HavenFonts.typewriter,
              fontFamilyFallback: HavenFonts.fallback,
              color: t.paperMuted,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(ChatMessage m) {
    switch (m.kind) {
      case MessageKind.user:
        return _buildUserMessage(m);
      case MessageKind.survey:
        return SurveyCard(
          theme: _theme,
          lang: _lang,
          node: m.survey!,
          step: m.step,
          timestamp: _formatTime(m.timestamp),
          onChoose: (opt) => _onSurveyChoose(m, opt),
          onSkip: () => _onSurveySkip(m),
        );
      case MessageKind.asked:
        return Text(
          'SENTINEL> ${m.text}',
          style: TextStyle(
            fontFamily: HavenFonts.terminal,
            fontFamilyFallback: HavenFonts.fallback,
            color: _theme.termDim,
            fontSize: 16,
          ),
        );
      case MessageKind.ai:
        return _buildAIResponse(m);
    }
  }

  Widget _buildProcessing() {
    final t = _theme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: t.termBg,
        border: Border.all(color: t.termLine),
      ),
      child: Text(
        '${S.field.processing} █',
        style: TextStyle(
          fontFamily: HavenFonts.terminal,
          fontFamilyFallback: HavenFonts.fallback,
          color: t.termDim,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildUserMessage(ChatMessage message) {
    final t = _theme;
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: 0.85,
        alignment: Alignment.centerRight,
        child: Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: t.paperBg,
              border: Border(
                top: BorderSide(color: t.paperLine),
                right: BorderSide(color: t.paperLine),
                bottom: BorderSide(color: t.paperLine),
                left: BorderSide(color: t.hazardA, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${S.field.operatorLabel} · ${_formatTime(message.timestamp)}',
                  style: TextStyle(
                    fontFamily: HavenFonts.mono,
                    color: t.paperMuted,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message.text,
                  style: TextStyle(
                    fontFamily: HavenFonts.typewriter,
                    fontFamilyFallback: HavenFonts.fallback,
                    color: t.ink,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAIResponse(ChatMessage message) {
    final t = _theme;
    final ts = _formatTime(message.timestamp);
    if (message.typingDone) {
      return GuideCard(
          theme: t,
          text: message.text,
          timestamp: ts,
          casual: message.casual,
          unverified: message.unverified,
          footnote: message.footnote);
    }
    return GuideCard(
      theme: t,
      text: message.text,
      timestamp: ts,
      casual: message.casual,
      unverified: message.unverified,
      footnote: message.footnote,
      typingChild: TypingText(
        key: ValueKey('typing_${message.timestamp.microsecondsSinceEpoch}'),
        text: message.text,
        style: TextStyle(
          fontFamily: HavenFonts.typewriter,
          fontFamilyFallback: HavenFonts.fallback,
          color: t.ink,
          fontSize: 15,
          height: 1.5,
        ),
        cursorColor: t.ink,
        onProgress: _followLatestAi,
        onComplete: () => _onTypingDone(message),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Başlık
  // ---------------------------------------------------------------------

  Widget _buildHeader() {
    final t = _theme;
    final f = S.field;
    final sub = f.headerSub;
    // Başlık düğmeleri sabit yükseklikte; büyük yazıda (x2) satır taşmasın
    // diye ölçek 1.3 ile sınırlı (sohbet metni tam ölçekte kalır).
    final mq = MediaQuery.of(context);
    return MediaQuery(
        data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
        child: _headerBox(t, f, sub));
  }

  Widget _headerBox(HavenTheme t, FieldStrings f, String sub) {
    return AnimatedContainer(
      duration: _modeTransition,
      decoration: BoxDecoration(
        color: t.hBg,
        border: Border(bottom: BorderSide(color: t.hBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: f.settings,
            child: InkWell(
              onTap: _openSettings,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.hSurface,
                  border: Border.all(color: t.hLine),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '[=]',
                  style: TextStyle(
                    fontFamily: HavenFonts.mono,
                    color: t.hText,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.wifi_off, size: 16, color: t.hText),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'HAVEN PROTOCOL',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: HavenFonts.stencil,
                            fontFamilyFallback: HavenFonts.fallback,
                            color: t.hText,
                            fontSize: 15,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _sosActive ? 'SOS T-${_formatDuration(_sosRemaining)}' : sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: HavenFonts.mono,
                    color: _sosActive ? t.roBad : t.hSub,
                    fontSize: _sosActive ? 11 : 9,
                    fontWeight: _sosActive ? FontWeight.bold : null,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _onNewPressed,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border.all(color: t.hLine)),
              child: Text(
                f.newButton,
                style: TextStyle(
                  fontFamily: HavenFonts.mono,
                  color: t.hText,
                  fontSize: 11,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          MediaQuery.sizeOf(context).width >= _wideBreakpoint
              ? EmergencyButton(theme: t)
              : EmergencyButton(theme: t, icon: true),
          const SizedBox(width: 8),
          _buildSOSButton(),
        ],
      ),
    );
  }

  Widget _buildSOSButton() {
    final t = _theme;
    final label = _isBunker ? S.field.sosActiveButton : 'SOS';
    return Transform.rotate(
      angle: -2 * math.pi / 180,
      child: Material(
        color: const Color(0xFFB3261E),
        child: InkWell(
          onTap: _onSOSPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(
                color: _isBunker ? t.roBad : const Color(0xFF2B2416),
                width: 2,
              ),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: HavenFonts.stencil,
                fontFamilyFallback: HavenFonts.fallback,
                color: Color(0xFFF5EFD8),
                fontSize: 15,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMockBanner() {
    final t = _theme;
    final f = S.field;
    return Container(
      width: double.infinity,
      color: t.roBg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Text(
        // Teknik hata ayrıntısı yalnız geliştirme derlemesinde.
        _lastAIError == null || kReleaseMode
            ? S.current.mockBanner
            : '${S.current.mockBanner}\n${f.reasonLabel}: $_lastAIError',
        maxLines: kReleaseMode ? 2 : 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: HavenFonts.mono,
          color: t.roWarn,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildAIActiveBanner() {
    final t = _theme;
    return Container(
      width: double.infinity,
      color: t.roBg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Text(
        _lastResponseMs == null
            ? '✓ GEMMA 4 AI · GERÇEK MODEL AKTİF'
            : '✓ GEMMA 4 AI · GERÇEK MODEL AKTİF · son yanıt ${(_lastResponseMs! / 1000).toStringAsFixed(1)} sn',
        style: TextStyle(
          fontFamily: HavenFonts.mono,
          color: t.roGood,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Yükleme / hata
  // ---------------------------------------------------------------------

  Widget _buildLoadingScreen() {
    if (_initError != null) return _buildErrorScreen();
    final t = _theme;
    // Küçük ekran + büyük yazıda taşmasın diye kaydırılabilir.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BootTerminal(
            theme: t,
            header: S.field.bootHeader,
            lines: _bootLines,
            animate: !_bootDone,
            onDone: () => _bootDone = true,
          ),
          const SizedBox(height: 16),
          Text(
            S.current.loadingModel,
            style: TextStyle(
              fontFamily: HavenFonts.terminal,
              fontFamilyFallback: HavenFonts.fallback,
              color: t.paperMuted,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorScreen() {
    final s = S.current;
    final t = _theme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.initErrorTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: HavenFonts.stencil,
                fontFamilyFallback: HavenFonts.fallback,
                color: t.stamp,
                fontSize: 15,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: t.paperBg,
                  border: Border.all(color: t.stamp),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _initError ?? '-',
                    style: TextStyle(color: t.ink, fontSize: 11, height: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (!_crashLoopDetected)
              _errorButton(
                label: s.retryButton,
                filled: true,
                onTap: _retryInitialization,
              ),
            if (!_crashLoopDetected) const SizedBox(height: 10),
            _errorButton(
              label: s.demoModeButton,
              filled: _crashLoopDetected,
              onTap: _enterMockMode,
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorButton({
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    final t = _theme;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? t.sendBg : Colors.transparent,
          border: Border.all(color: t.paperLine, width: 2),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: filled ? t.sendText : t.ink,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Yazı kutusu
  // ---------------------------------------------------------------------

  Widget _buildInputArea(bool wide) {
    final t = _theme;
    final f = S.field;
    final lineColor = _inputFocus.hasFocus ? t.termText : t.inputLine;
    return AnimatedContainer(
      duration: _modeTransition,
      color: t.inputBar,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 3 px çift üst çizgi
          Container(height: 1, color: t.paperLine),
          const SizedBox(height: 1),
          Container(height: 1, color: t.paperLine),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  f.inputPrompt,
                  style: TextStyle(
                    fontFamily: HavenFonts.mono,
                    color: t.prompt,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    focusNode: _inputFocus,
                    enabled: !_isLoading,
                    textInputAction: TextInputAction.send,
                    cursorColor: t.inputText,
                    style: TextStyle(
                      fontFamily: HavenFonts.typewriter,
                      fontFamilyFallback: HavenFonts.fallback,
                      fontSize: 15,
                      color: t.inputText,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: f.inputHint,
                      hintStyle: TextStyle(
                        fontFamily: HavenFonts.typewriter,
                        fontFamilyFallback: HavenFonts.fallback,
                        color: t.inputText.withValues(alpha: 0.45),
                        fontSize: 15,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: UnderlineInputBorder(
                        borderSide: BorderSide(color: lineColor, width: 2),
                      ),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: t.inputLine, width: 2),
                      ),
                      disabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                            color: t.inputLine.withValues(alpha: 0.5),
                            width: 2),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: t.termText, width: 2),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: f.send,
                  child: Material(
                    color: t.sendBg,
                    child: InkWell(
                      onTap: _isLoading ? null : _sendMessage,
                      child: SizedBox(
                        width: 44,
                        height: 48,
                        child: Icon(Icons.arrow_forward,
                            color: t.sendText, size: 22),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          StatusStrip(
            theme: t,
            left: f.statusLeft,
            right: '${_isBunker ? f.modeBunker : f.modeField} · '
                '${f.pageLabel} $_page · ${_formatDate(DateTime.now())}',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _sosTicker?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _inputFocus.dispose();
    _aiService.dispose();
    super.dispose();
  }
}

enum MessageKind { user, ai, survey, asked }

class ChatMessage {
  final String text;
  final MessageKind kind;
  final SurveyNode? survey;
  final int step;
  final DateTime timestamp;
  bool typingDone;

  /// Sohbet yanıtı: acil kart süsü olmadan gösterilir.
  final bool casual;

  /// Kaynaksız model yanıtı: "kaynak doğrulaması yok" etiketi.
  final bool unverified;

  /// Yanıtın altında arayüzün eklediği küçük not (model metni değil).
  final String? footnote;

  ChatMessage({
    required this.text,
    required this.kind,
    this.survey,
    this.step = 1,
    DateTime? timestamp,
    this.typingDone = false,
    this.casual = false,
    this.unverified = false,
    this.footnote,
  }) : timestamp = timestamp ?? DateTime.now();

  ChatMessage.user(String text)
      : this(text: text, kind: MessageKind.user, typingDone: true);

  ChatMessage.ai(String text,
      {bool typingDone = false,
      bool casual = false,
      bool unverified = false,
      String? footnote})
      : this(
            text: text,
            kind: MessageKind.ai,
            typingDone: typingDone,
            casual: casual,
            unverified: unverified,
            footnote: footnote);

  ChatMessage.survey(SurveyNode node, int step)
      : this(
          text: '',
          kind: MessageKind.survey,
          survey: node,
          step: step,
          typingDone: true,
        );

  ChatMessage.asked(String question)
      : this(text: question, kind: MessageKind.asked, typingDone: true);

  bool get isUser => kind == MessageKind.user;
}
