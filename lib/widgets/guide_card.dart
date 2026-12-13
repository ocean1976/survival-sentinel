import 'package:material_ui/material_ui.dart';

import '../models/parsed_response.dart';
import '../utils/strings.dart';
import '../utils/theme.dart';
import 'field_widgets.dart';

/// Kâğıt kılavuz kaydı (DESIGN_SPEC §2, 3h): ACİL damgası, altı çizili acil
/// cümle, PROTOKOL adımları, kesik çizgi, NOT ve feragat.
///
/// Metin `ParsedResponse` ile bloklara ayrılır (▲ / » / ◆ ve ⚠️ 📋 ⚡).
class GuideCard extends StatelessWidget {
  final HavenTheme theme;
  final String text;
  final String timestamp;

  /// Yazım animasyonu sırasında ham metin bu widget ile çizilir.
  final Widget? typingChild;

  /// Sohbet yanıtı (selam, teşekkür): ACİL damgası ve uyarı satırı yok.
  final bool casual;

  /// Kaynaksız (RAG / skill dışı) model yanıtı: "kaynak doğrulaması yok".
  final bool unverified;

  /// Arayüz notu (ör. hafıza penceresi doldu); kartın en altında.
  final String? footnote;

  const GuideCard({
    super.key,
    required this.theme,
    required this.text,
    required this.timestamp,
    this.typingChild,
    this.casual = false,
    this.unverified = false,
    this.footnote,
  });

  TextStyle _paper(double size, {Color? color, FontWeight? weight}) =>
      TextStyle(
        fontFamily: HavenFonts.typewriter,
        fontFamilyFallback: HavenFonts.fallback,
        color: color ?? theme.ink,
        fontSize: size,
        fontWeight: weight,
        height: 1.5,
      );

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final f = S.field;
    final parsed = ParsedResponse.parse(text);
    final blocks = parsed.blocks.where((b) {
      if (b is PlainBlock) return !b.text.contains('⚕');
      return true;
    }).toList();
    final hasUrgent = blocks.any((b) => b is UrgentBlock);

    final children = <Widget>[
      if (unverified) ...[
        Stamp(
          key: const ValueKey('unverified-stamp'),
          text: f.unverifiedStamp,
          color: t.paperMuted,
          textColor: t.paperMuted,
          angleDeg: -1,
          fontSize: 10,
          fontFamily: HavenFonts.stencil,
        ),
        const SizedBox(height: 8),
      ],
      Row(
        children: [
          if (hasUrgent && typingChild == null && !casual) ...[
            Stamp(
              text: f.urgentStamp,
              color: t.stamp,
              fill: t.stamp,
              textColor: t.paperBg,
              angleDeg: -1.5,
              fontSize: 11,
              fontFamily: HavenFonts.stencil,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              '${f.guideRecord} · $timestamp',
              style: TextStyle(
                fontFamily: HavenFonts.mono,
                color: t.paperMuted,
                fontSize: 10,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
    ];

    if (typingChild != null) {
      children.add(typingChild!);
    } else {
      for (var i = 0; i < blocks.length; i++) {
        final b = blocks[i];
        if (i > 0) children.add(const SizedBox(height: 10));
        children.add(_block(b, f));
      }
      if (unverified) {
        children.addAll([
          const SizedBox(height: 10),
          Text(f.unverifiedNote,
              style: _paper(11, color: t.paperMuted)
                  .copyWith(fontStyle: FontStyle.italic)),
        ]);
      }
      // Tek uyarı notu: dipnot varsa o, yoksa standart uyarı.
      if (!casual && footnote == null) {
        children.addAll([
          const SizedBox(height: 12),
          Text(f.disclaimer, style: _paper(10, color: t.paperMuted)),
        ]);
      }
      if (footnote != null) {
        children.addAll([
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('guide-footnote'),
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.paperLine, width: 1)),
            ),
            child: Text(footnote!, style: _paper(11, color: t.paperMuted)),
          ),
        ]);
      }
    }

    return BracketCard(
      background: t.paperBg,
      border: t.paperLine,
      bracket: t.paperLine,
      borderWidth: 2,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _block(ResponseBlock b, FieldStrings f) {
    final t = theme;
    if (b is UrgentBlock) {
      return Text(
        b.text,
        style: _paper(17, color: t.stamp, weight: FontWeight.bold).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: t.stamp,
          decorationThickness: 1.5,
          height: 1.6,
        ),
      );
    }
    if (b is ProtocolBlock) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            f.protocolTitle,
            style: _paper(12, color: t.paperMuted).copyWith(letterSpacing: 2),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < b.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sabit genişlik yok: "01." asla alt satıra kaymasın
                  // (Fold 7'de nokta ayrı satırda madde gibi görünüyordu).
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      '${(i + 1).toString().padLeft(2, '0')}.',
                      softWrap: false,
                      style: _paper(15, weight: FontWeight.bold),
                    ),
                  ),
                  Expanded(child: Text(b.steps[i], style: _paper(15))),
                ],
              ),
            ),
        ],
      );
    }
    if (b is CriticalBlock) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashedLine(color: t.paperLine),
          const SizedBox(height: 8),
          for (final w in b.warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: '${f.noteLabel}: ',
                    style: _paper(14, weight: FontWeight.bold),
                  ),
                  TextSpan(text: w, style: _paper(14)),
                ]),
              ),
            ),
        ],
      );
    }
    final plain = b as PlainBlock;
    return Text(plain.text, style: _paper(15));
  }
}
