import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../utils/theme.dart';

/// Tehlike şeridi: 135° çizgiler, 10 px adım (DESIGN_SPEC §2 satır 2).
class HazardStripe extends StatelessWidget {
  final double height;
  final Color colorA;
  final Color colorB;

  const HazardStripe({
    super.key,
    this.height = 5,
    required this.colorA,
    required this.colorB,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _HazardPainter(colorA, colorB)),
    );
  }
}

class _HazardPainter extends CustomPainter {
  final Color a;
  final Color b;
  _HazardPainter(this.a, this.b);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = b);
    final paint = Paint()..color = a;
    const step = 10.0;
    const half = step / 2;
    final h = size.height;
    for (double x = -h - step; x < size.width + h; x += step) {
      final path = Path()
        ..moveTo(x, h)
        ..lineTo(x + h, 0)
        ..lineTo(x + h + half, 0)
        ..lineTo(x + half, h)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HazardPainter old) => old.a != a || old.b != b;
}

/// Yatay kesik çizgi.
class DashedLine extends StatelessWidget {
  final Color color;
  final double thickness;
  final double dash;
  final double gap;

  const DashedLine({
    super.key,
    required this.color,
    this.thickness = 1,
    this.dash = 4,
    this.gap = 3,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: thickness,
      width: double.infinity,
      child: CustomPaint(
        painter: DashPainter(
          color: color,
          thickness: thickness,
          dash: dash,
          gap: gap,
          vertical: false,
        ),
      ),
    );
  }
}

/// Yatay veya dikey kesik çizgi çizer. Dikey kullanımda sohbet alanının sol
/// cilt çizgisi (x=14) olarak kullanılır.
class DashPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final double dash;
  final double gap;
  final bool vertical;
  final double offset;

  DashPainter({
    required this.color,
    this.thickness = 2,
    this.dash = 6,
    this.gap = 5,
    this.vertical = true,
    this.offset = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness;
    if (vertical) {
      final x = offset + thickness / 2;
      for (double y = 0; y < size.height; y += dash + gap) {
        canvas.drawLine(
            Offset(x, y), Offset(x, math.min(y + dash, size.height)), paint);
      }
    } else {
      final y = thickness / 2;
      for (double x = 0; x < size.width; x += dash + gap) {
        canvas.drawLine(
            Offset(x, y), Offset(math.min(x + dash, size.width), y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashPainter old) =>
      old.color != color ||
      old.thickness != thickness ||
      old.offset != offset ||
      old.vertical != vertical;
}

/// Köşelerinde 10 px, 2 px kalınlığında hedef braketleri olan kart.
class BracketCard extends StatelessWidget {
  final Widget child;
  final Color background;
  final Color border;
  final Color bracket;
  final double borderWidth;
  final EdgeInsets padding;

  const BracketCard({
    super.key,
    required this.child,
    required this.background,
    required this.border,
    required this.bracket,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 10),
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: background,
            border: Border.all(color: border, width: borderWidth),
          ),
          child: child,
        ),
        Positioned(top: -1, left: -1, child: _corner(true, true)),
        Positioned(top: -1, right: -1, child: _corner(true, false)),
        Positioned(bottom: -1, left: -1, child: _corner(false, true)),
        Positioned(bottom: -1, right: -1, child: _corner(false, false)),
      ],
    );
  }

  Widget _corner(bool top, bool left) {
    final side = BorderSide(color: bracket, width: 2);
    return IgnorePointer(
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          border: Border(
            top: top ? side : BorderSide.none,
            bottom: top ? BorderSide.none : side,
            left: left ? side : BorderSide.none,
            right: left ? BorderSide.none : side,
          ),
        ),
      ),
    );
  }
}

/// Eğik damga (GİZLİ DEĞİL, ACİL). Çerçeveli veya dolu.
class Stamp extends StatelessWidget {
  final String text;
  final Color color;
  final Color? fill;
  final Color? textColor;
  final double angleDeg;
  final double fontSize;
  final String fontFamily;

  const Stamp({
    super.key,
    required this.text,
    required this.color,
    this.fill,
    this.textColor,
    this.angleDeg = 2,
    this.fontSize = 10,
    this.fontFamily = HavenFonts.typewriter,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleDeg * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: color, width: 1.5),
        ),
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: HavenFonts.fallback,
            color: textColor ?? color,
            fontSize: fontSize,
            letterSpacing: 2,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// Açılışta satır satır beliren terminal boot bloğu (420 ms satır,
/// 500 ms imleç). [animate] false ise tüm satırlar hemen görünür; ekran
/// katlanıp açılınca animasyon baştan oynamasın diye kullanılır.
class BootTerminal extends StatefulWidget {
  final HavenTheme theme;
  final String header;
  final List<String> lines;
  final bool animate;
  final VoidCallback? onDone;

  const BootTerminal({
    super.key,
    required this.theme,
    required this.header,
    required this.lines,
    this.animate = true,
    this.onDone,
  });

  @override
  State<BootTerminal> createState() => _BootTerminalState();
}

class _BootTerminalState extends State<BootTerminal> {
  late int _visible;
  bool _cursorOn = true;
  Timer? _lineTimer;
  Timer? _blinkTimer;

  bool get _done => _visible >= widget.lines.length;

  @override
  void initState() {
    super.initState();
    _visible = widget.animate ? 0 : widget.lines.length;
    if (_done) return;
    _lineTimer = Timer.periodic(const Duration(milliseconds: 420), (t) {
      if (!mounted) return;
      setState(() => _visible++);
      if (_done) {
        t.cancel();
        _blinkTimer?.cancel();
        widget.onDone?.call();
      }
    });
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() => _cursorOn = !_cursorOn);
    });
  }

  @override
  void dispose() {
    _lineTimer?.cancel();
    _blinkTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final style = TextStyle(
      fontFamily: HavenFonts.terminal,
      fontFamilyFallback: HavenFonts.fallback,
      color: t.termText,
      fontSize: 20,
      height: 1.3,
    );
    final shown = widget.lines.take(_visible).toList();
    return BracketCard(
      background: t.termBg,
      border: t.termLine,
      bracket: t.termDim,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.header,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: style.copyWith(color: t.termDim, fontSize: 16),
          ),
          for (final line in shown) Text(line, style: style),
          if (!_done) Text(_cursorOn ? '█' : ' ', style: style),
        ],
      ),
    );
  }
}

/// Alt durum satırı: "SİNYAL: YOK · VERİ: CİHAZDA" / "MOD: SAHA".
class StatusStrip extends StatelessWidget {
  final HavenTheme theme;
  final String left;
  final String right;

  const StatusStrip({
    super.key,
    required this.theme,
    required this.left,
    required this.right,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: HavenFonts.mono,
      color: theme.paperMuted,
      fontSize: 9,
      letterSpacing: 1,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 2,
          children: [
            Text(left, style: style),
            Text(right, style: style),
          ],
        ),
      ),
    );
  }
}
