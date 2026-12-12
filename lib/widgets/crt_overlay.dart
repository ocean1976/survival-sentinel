import 'package:material_ui/material_ui.dart';

/// CRT tarama çizgileri. Normal modda hafif, Bunker modunda daha belirgin
/// ve vignette'li. Dokunmayı engellemez (IgnorePointer ile sarılır).
class CRTOverlay extends StatelessWidget {
  final Color lineColor;
  final bool vignette;

  const CRTOverlay({
    super.key,
    this.lineColor = const Color(0x1A000000),
    this.vignette = true,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CRTPainter(lineColor, vignette));
  }
}

class _CRTPainter extends CustomPainter {
  final Color lineColor;
  final bool vignette;
  _CRTPainter(this.lineColor, this.vignette);

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()..color = lineColor;
    for (double y = 0; y < size.height; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), linePaint);
    }
    if (!vignette) return;
    final vignettePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment.center,
        radius: 1.0,
        colors: [Colors.transparent, Color(0x66000000)],
        stops: [0.6, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height), vignettePaint);
  }

  @override
  bool shouldRepaint(covariant _CRTPainter old) =>
      old.lineColor != lineColor || old.vignette != vignette;
}
