import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

import '../models/survey_tree.dart';
import '../models/content_card.dart';
import '../models/guide_chunk.dart';
import '../services/ai_service.dart';
import '../services/clarifier.dart';
import '../services/content_safety.dart';
import '../services/content_store.dart';
import '../services/follow_up.dart';
import '../services/guided_flow.dart';
import '../services/haven_content.dart';
import '../services/health_policy.dart';
import '../services/intent_router.dart';
import '../services/skill_router.dart';
import '../services/small_talk.dart';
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
  final AIService _aiService = AIService();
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

  /// Bu konuda "başını hatırlamıyorum" notu bir kez gösterildi mi?
  bool _memoryNoteShown = false;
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
    setState(() {
      _messages.add(message);
      if (message.kind == MessageKind.ai) {
        _latestAi = message;
        _latestAiKey = GlobalKey();
      }
    });
    if (message.kind == MessageKind.ai) {
      _followLatestAi();
    } else {
      _scrollToBottom();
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
        _showUrgent(o.scenarioKey);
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
          await _answerWithModel(q);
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
        if (!await _usage.canAskQuestion()) {
          _addMessage(ChatMessage.ai(
            S.format(S.current.dailyLimitReached,
                {'limit': UsageService.dailyLimit.toString()}),
            typingDone: true,
          ));
          return;
        }
        await _usage.recordQuestion();
        for (final c in o.cards) {
          _addMessage(ChatMessage.ai(_cardText(c), typingDone: true));
        }
        // Takip: uzun rehber bölümleri (kart hızlı cevap, rehber ayrıntı).
        final scen = o.scenarioKey;
        if (scen != null &&
            _content.store
                .chunksForScenario(scen,
                    lang: _lang, stage: _flow?.stage ?? 'unknown')
                .isNotEmpty) {
          _addMessage(ChatMessage.survey(
            SurveyNode(
              questionTr: V2Strings.tr.morePrompt,
              questionEn: V2Strings.en.morePrompt,
              options: [
                SurveyOption(
                    labelTr: V2Strings.tr.moreOption,
                    labelEn: V2Strings.en.moreOption,
                    answerKey: '${GuidedFlow.prefix}more:$scen'),
              ],
              skipAnswerKey: '${GuidedFlow.prefix}done',
            ),
            (_flow?.picks ?? 0) + 1,
          ));
        }
        break;
    }
  }

  /// Ekranın kendi anahtarları: ayrıntılı rehber ve "geç".
  bool _handleLocalKey(String key) {
    const more = '${GuidedFlow.prefix}more:';
    if (key == '${GuidedFlow.prefix}done') return true;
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
    _memoryNoteShown = false;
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
        _showUrgent(v2, lead);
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
      await _answerWithModel(text, followUpOf: topic);
      return;
    }
    _lastTopic = text;
    _memoryNoteShown = false;

    // v2 yönlendirici: model olmadan, yazım hatası toleranslı.
    final route = IntentRouter.route(text);

    // Kısa ve belirsiz mesaj ("su", "nkler"): uzun metin dökmeden önce
    // seçenekli tek soru. Konusu belli kısa mesajlar akışlarına gider.
    final noOwnTopic = route.kind == RouteKind.none ||
        (route.kind == RouteKind.clarifyOnce &&
            route.categoryId == null &&
            route.legacyTreeId == null);
    if (noOwnTopic && Clarifier.isShort(text)) {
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
      case RouteKind.legacyTree:
        final pick = SurveyTrees.pickById(route.legacyTreeId!);
        if (pick != null) {
          _messageController.clear();
          flow?.reset();
          await _startSurvey(pick: pick, question: text);
          return;
        }
        break;
      case RouteKind.health:
        _messageController.clear();
        _closeOpenSurvey();
        setState(() => _selectedPickId = null);
        _addMessage(ChatMessage.user(text));
        _showHealthRedirect();
        return;
      case RouteKind.urgent:
      case RouteKind.safeRedirect:
      case RouteKind.category:
      case RouteKind.clarifyOnce:
      case RouteKind.clarifyOrUrgent:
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

    // Takip sorusu: uzun rehber bölümleri (production'da yalnız onaylı,
    // review'da damgalı taslak). Model beklemez.
    final chunks = _content.store.searchChunks(text, lang: _lang);
    if (chunks.isNotEmpty &&
        (_content.store.gate == ContentGate.review || _mockMode)) {
      _messageController.clear();
      _closeOpenSurvey();
      _addMessage(ChatMessage.user(text));
      await _answerFromChunks(text, chunks);
      return;
    }

    // Production: serbest sohbet yalnız onaylı kartlar üzerinden.
    if (_content.store.gate == ContentGate.production) {
      _messageController.clear();
      _closeOpenSurvey();
      _addMessage(ChatMessage.user(text));
      await _answerFromApproved(text);
      return;
    }

    _messageController.clear();
    _closeOpenSurvey();
    setState(() => _selectedPickId = null);
    _addMessage(ChatMessage.user(text));
    await _answerWithModel(text);
  }

  /// Karma mod: skill eşleşirse onunla (kaynaklı), eşleşmezse modelin genel
  /// bilgisiyle yanıt; ikincisi "KAYNAK DOĞRULAMASI YOK" etiketi taşır.
  /// Sağlık ve güvenlik kapıları bu noktadan önce çalışmış olur.
  /// Rehber parçası bulundu: ham metin yerine kısa model özeti (parça
  /// bağlamda), altında "Ayrıntılı rehberi göster". Model yoksa ham metin.
  Future<void> _answerFromChunks(String text, List<GuideChunk> chunks) async {
    if (_mockMode) {
      for (final c in chunks) {
        _addMessage(ChatMessage.ai(_chunkText(c), typingDone: true));
      }
      return;
    }
    await _answerWithModel(text, chunks: chunks);
    if (!mounted) return;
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

  Future<void> _answerWithModel(String text,
      {String? followUpOf, List<GuideChunk>? chunks}) async {
    if (!await _usage.canAskQuestion()) {
      _addMessage(ChatMessage.ai(
        S.format(S.current.dailyLimitReached,
            {'limit': UsageService.dailyLimit.toString()}),
        typingDone: true,
      ));
      return;
    }
    final skill = _skillRouter.match(text) ??
        (followUpOf == null ? null : _skillRouter.match(followUpOf));
    // Takipte konunun rehber parçası da bağlama girer (production'da yalnız
    // onaylı indeks aranır).
    String? extra;
    var history = const <HistoryTurn>[];
    if (followUpOf != null || chunks != null) {
      final found = chunks ??
          _content.store.searchChunks(followUpOf!, lang: _lang, limit: 1);
      if (found.isNotEmpty) {
        final t = _chunkText(found.first);
        // 4096 token bağlama skill ve geçmişle birlikte sığsın.
        extra = t.length > 1500 ? '${t.substring(0, 1500)}...' : t;
      }
      if (followUpOf != null) history = _recentTurns();
    }
    // Pencere doldu (en eski turlar modele gitmiyor): bir kez sakin bir not.
    String? footnote;
    if (followUpOf != null && !_memoryNoteShown && _historyTruncated) {
      footnote = S.current.memoryWindowNote;
      _memoryNoteShown = true;
    }
    final unverified = skill == null && extra == null;
    setState(() => _isLoading = true);

    if (_mockMode) {
      final mockResponse =
          skill != null ? skill.body : S.current.mockResponseNoSkill;
      await _mockPause();
      await _usage.recordQuestion();
      await _syncUsage();
      if (!mounted) return;
      setState(() => _isLoading = false);
      _addMessage(ChatMessage.ai(mockResponse,
          typingDone: true, unverified: unverified, footnote: footnote));
      return;
    }

    try {
      final formattedPrompt = PromptBuilder.build(
        userMessage: text,
        skill: skill,
        language: _lang,
        extraContext: extra,
        history: history,
      );
      final sw = Stopwatch()..start();
      final response = await _aiService.generateResponse(formattedPrompt);
      sw.stop();
      _lastResponseMs = sw.elapsedMilliseconds;
      await _usage.recordQuestion();
      await _syncUsage();
      if (!mounted) return;
      setState(() => _isLoading = false);
      // 3. katman: model çıktısı da filtreden geçer.
      if (ContentSafety.isUnsafe(response)) {
        _showRefusal();
        return;
      }
      _addMessage(ChatMessage.ai(response,
          unverified: unverified, footnote: footnote));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(S.format(S.current.genericError, {'error': e.toString()}));
    }
  }

  /// İntihar / kendine zarar: model yok; şefkatli kısa mesaj ve acil ekranı.
  void _showSelfHarmSupport() {
    _addMessage(ChatMessage.ai(S.current.selfHarmSupport,
        typingDone: true, casual: true));
    _openUrgentScreen();
  }

  /// Son 4 tur (şimdiki kullanıcı mesajı hariç): kullanıcı soruları ve
  /// metinli yanıtlar. Anket kartları atlanır.
  static const int _historyTurns = 4;

  /// Son [_historyTurns] dışında da metinli tur kaldıysa true.
  bool _historyTruncated = false;

  List<HistoryTurn> _recentTurns() {
    final turns = <HistoryTurn>[];
    _historyTruncated = false;
    // Son eleman şimdiki takip mesajıdır.
    for (var i = _messages.length - 2; i >= 0; i--) {
      final m = _messages[i];
      if (m.text.trim().isEmpty) continue;
      final isUser = m.kind == MessageKind.user || m.kind == MessageKind.asked;
      if (!isUser && m.kind != MessageKind.ai) continue;
      if (turns.length >= _historyTurns) {
        _historyTruncated = true;
        break;
      }
      turns.add(HistoryTurn(isUser, m.text));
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
      final response = await _aiService.generateResponse(
          PromptBuilder.buildChat(userMessage: text, language: _lang));
      sw.stop();
      _lastResponseMs = sw.elapsedMilliseconds;
      if (!mounted) return;
      setState(() => _isLoading = false);
      final clean = response.trim();
      if (ContentSafety.isUnsafe(clean)) {
        _showRefusal();
        return;
      }
      _addMessage(ChatMessage.ai(
          clean.isEmpty ? S.current.smallTalkFallback : clean,
          casual: true));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _addMessage(ChatMessage.ai(S.current.smallTalkFallback,
          typingDone: true, casual: true));
    }
  }

  /// Onaylı kart araması (BM25). Model hazırsa yalnız onaylı kartları
  /// özetler; değilse kartı aynen gösterir. Eşleşme yoksa uydurma yok.
  Future<void> _answerFromApproved(String text) async {
    final hits = _content.store.search(text, country: _content.country);
    // production: searchChunks yalnız onaylı indeksi sorgular.
    final chunks = _content.store.searchChunks(text, lang: _lang);
    if (hits.isEmpty && chunks.isEmpty) {
      // Karma mod: onaylı içerik yok, skill ya da genel bilgiyle yanıt.
      await _answerWithModel(text);
      return;
    }
    if (hits.isEmpty) {
      await _answerFromChunks(text, chunks);
      return;
    }
    if (!await _usage.canAskQuestion()) {
      _addMessage(ChatMessage.ai(
        S.format(S.current.dailyLimitReached,
            {'limit': UsageService.dailyLimit.toString()}),
        typingDone: true,
      ));
      return;
    }
    final cards = hits.map((h) => h.card).toList();
    if (_mockMode) {
      await _usage.recordQuestion();
      for (final c in cards.take(1)) {
        _addMessage(ChatMessage.ai(_cardText(c), typingDone: true));
      }
      return;
    }
    setState(() => _isLoading = true);
    try {
      final prompt = PromptBuilder.buildApproved(
        userMessage: text,
        approvedContext: _content.store
            .approvedContext(cards, _lang, emergencyNumber: _emergencyNumber),
        language: _lang,
      );
      final response = await _aiService.generateResponse(prompt);
      await _usage.recordQuestion();
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (ContentSafety.isUnsafe(response)) {
        _showRefusal();
        return;
      }
      _addMessage(ChatMessage.ai(
          '$response\n\n${_content.store.sourceLine(cards.first, _lang)}'));
    } catch (_) {
      // Model hatası / zaman aşımı: deterministik karta dön.
      if (!mounted) return;
      setState(() => _isLoading = false);
      _addMessage(ChatMessage.ai(_cardText(cards.first), typingDone: true));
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
      _memoryNoteShown = false;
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
                    // Dar ekranda ACİL YARDIM tam genişlik şerit (başlıkta
                    // yer yok); geniş ekranda başlıkta düğme.
                    if (!wide) EmergencyBar(theme: t),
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
    final count = head.length + _messages.length + (_isLoading ? 1 : 0);
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(wide ? 12 : 24, 12, 12, 12),
      itemCount: count,
      itemBuilder: (context, index) {
        Widget child;
        if (index < head.length) {
          child = head[index];
        } else if (index - head.length < _messages.length) {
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
        onComplete: () {
          if (!mounted) return;
          setState(() => message.typingDone = true);
        },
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
          if (MediaQuery.sizeOf(context).width >= _wideBreakpoint) ...[
            const SizedBox(width: 8),
            EmergencyButton(theme: t),
          ],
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
