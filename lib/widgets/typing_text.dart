import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// Daktilo yazısı: metin okunabilir sabit hızla akar, dokununca tamamlanır.
class TypingText extends StatefulWidget {
  /// Testlerde (flutter test) metin anında görünür; [debugInstant] ile
  /// değiştirilebilir.
  static bool? debugInstant;
  static final bool _inTest =
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static bool get instant => debugInstant ?? _inTest;

  /// Okunabilir hız: saniyede ~33 karakter (yaklaşık 5-6 kelime).
  static const Duration defaultCharDuration = Duration(milliseconds: 30);

  final String text;
  final TextStyle style;
  final Color cursorColor;
  final Duration charDuration;
  final VoidCallback? onProgress;
  final VoidCallback? onComplete;

  const TypingText({
    super.key,
    required this.text,
    required this.style,
    required this.cursorColor,
    this.charDuration = defaultCharDuration,
    this.onProgress,
    this.onComplete,
  });

  @override
  State<TypingText> createState() => _TypingTextState();
}

class _TypingTextState extends State<TypingText> {
  Timer? _typeTimer;
  Timer? _blinkTimer;
  int _visibleChars = 0;
  bool _cursorOn = true;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _startTyping();
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() => _cursorOn = !_cursorOn);
    });
  }

  void _startTyping() {
    _typeTimer = Timer.periodic(widget.charDuration, (timer) {
      if (!mounted) return;
      if (_visibleChars >= widget.text.length) {
        timer.cancel();
        setState(() => _done = true);
        widget.onComplete?.call();
        return;
      }
      setState(() => _visibleChars++);
      widget.onProgress?.call();
    });
  }

  /// Dokununca kalan metni hemen göster.
  void _finish() {
    if (_done) return;
    _typeTimer?.cancel();
    setState(() {
      _visibleChars = widget.text.length;
      _done = true;
    });
    widget.onProgress?.call();
    widget.onComplete?.call();
  }

  @override
  void dispose() {
    _typeTimer?.cancel();
    _blinkTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.text.substring(0, _visibleChars);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Text.rich(
        TextSpan(
          style: widget.style,
          children: [
            TextSpan(text: visible),
            TextSpan(
              text: _cursorOn ? '█' : ' ',
              style: widget.style.copyWith(color: widget.cursorColor),
            ),
          ],
        ),
      ),
    );
  }
}
