import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'model_downloader.dart';

/// Android/iOS AI servisi: Gemma 4 E2B (`.litertlm`) + LiteRT-LM motoru,
/// `flutter_edge_ai` üzerinden.
///
/// - Model dosyasını [ModelDownloader] indirir ve doğrular; burada yalnız
///   `fromFile` ile motora tanıtılır (kopyalanmaz).
/// - Sohbet şablonunu LiteRT-LM uygular; [generateResponse] düz metin alır.
/// - Önce GPU denenir, açılmazsa CPU'ya düşülür.
/// - Her soru kendi oturumunda çalışır (geçmiş taşınmaz), model bellekte
///   kalır; [dispose] modeli kapatır.
class AIServicePlatform {
  /// Bağlam penceresi (girdi + çıktı). LiteRT-LM en az 1024 ister.
  /// 2026-12-13: 4096'dan 8192'ye (kullanıcı uzun sohbet hafızası istedi;
  /// 12 tur geçmiş + kaynak + talimat 4096'ya sığmıyordu).
  static const int contextTokens = 8192;

  /// Yanıt başına üretilecek en fazla token.
  static const int maxOutputTokens = 384;

  static bool _engineRegistered = false;

  InferenceModel? _model;
  String _backend = '-';

  /// Teşhis için: modelin açıldığı arka uç ('gpu' / 'cpu').
  String get backend => _backend;

  Future<void> initialize({
    void Function(int stage, int total, String label)? onProgress,
  }) async {
    onProgress?.call(1, 3, 'Model konumu kontrol ediliyor');
    final file = await ModelDownloader().modelFile();
    if (!file.existsSync()) {
      throw Exception(
          'AI modeli bulunamadı. Lütfen onboarding\'i tamamlayın.');
    }
    final fileSize = await file.length();
    if (fileSize < ModelDownloader.expectedBytes) {
      throw Exception(
          'Model dosyası eksik veya bozuk (${fileSize ~/ (1024 * 1024)} MB).');
    }

    onProgress?.call(2, 3, 'LiteRT-LM motoru hazırlanıyor');
    if (!_engineRegistered) {
      await FlutterEdgeAi.initialize(
        inferenceEngines: const [LiteRtLmEngine()],
      );
      _engineRegistered = true;
    }
    await FlutterEdgeAi.installModel(
      modelType: ModelType.gemma4,
      fileType: ModelFileType.litertlm,
    ).fromFile(file.path).install();

    onProgress?.call(3, 3, 'Model başlatılıyor');
    _model = await _openModel().timeout(
      const Duration(seconds: 120),
      onTimeout: () => throw TimeoutException(
          'Model yükleme 120 saniyede tamamlanmadı. Cihaz RAM\'i yetersiz olabilir.'),
    );
  }

  Future<InferenceModel> _openModel() async {
    try {
      final m = await FlutterEdgeAi.getActiveModel(
        maxTokens: contextTokens,
        preferredBackend: PreferredBackend.gpu,
      );
      _backend = 'gpu';
      return m;
    } catch (e) {
      if (kDebugMode) debugPrint('[Haven AI] GPU açılamadı, CPU: $e');
      final m = await FlutterEdgeAi.getActiveModel(
        maxTokens: contextTokens,
        preferredBackend: PreferredBackend.cpu,
      );
      _backend = 'cpu';
      return m;
    }
  }

  Future<String> generateResponse(String prompt) async {
    final model = _model;
    if (model == null) throw Exception('Model not loaded');

    final sw = Stopwatch()..start();
    var tokenCount = 0;
    final buf = StringBuffer();
    final session = await model.openSession(
      temperature: 0.5,
      topK: 40,
      topP: 0.9,
      maxOutputTokens: maxOutputTokens,
    );
    try {
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      await session.getResponseAsync().forEach((token) {
        buf.write(token);
        tokenCount++;
      }).timeout(
        const Duration(seconds: 120),
        onTimeout: () =>
            throw TimeoutException('Yanıt 120 saniyede tamamlanmadı'),
      );
    } finally {
      await session.close();
      sw.stop();
      if (kDebugMode) {
        final secs = sw.elapsedMilliseconds / 1000;
        final tps = secs > 0 ? (tokenCount / secs).toStringAsFixed(1) : '-';
        debugPrint('[Haven AI] backend=$_backend prompt=${prompt.length} chr, '
            'sure=${secs.toStringAsFixed(1)} sn, '
            'token=$tokenCount, ~$tps token/sn');
      }
    }
    return buf.toString().trim();
  }

  void dispose() {
    final m = _model;
    _model = null;
    if (m != null) unawaited(m.close().catchError((_) {}));
  }

}
