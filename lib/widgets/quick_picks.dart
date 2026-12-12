import 'package:material_ui/material_ui.dart';

import '../models/survey_tree.dart';
import '../utils/strings.dart';
import '../utils/strings_v2.dart';
import '../utils/theme.dart';
import 'field_widgets.dart';

/// "BÖLÜM 1 · DURUMU İŞARETLE" kâğıt kartı: 7 senaryo + MANUEL.
/// Sütun sayısı dışarıdan verilir (dar ekran 2, geniş tek panel 4,
/// iki panelli yerleşimde sol panel 2).
class QuickPicksGrid extends StatelessWidget {
  final HavenTheme theme;
  final String lang;
  final int columns;
  final double rowMinHeight;
  final String? selectedId;
  final void Function(QuickPick pick) onPick;
  final VoidCallback onOther;

  /// v2 konu kategorileri satırı (null ise gösterilmez).
  final VoidCallback? onTopics;
  final bool topicsSelected;

  const QuickPicksGrid({
    super.key,
    required this.theme,
    required this.lang,
    required this.columns,
    required this.onPick,
    required this.onOther,
    this.onTopics,
    this.topicsSelected = false,
    this.rowMinHeight = 52,
    this.selectedId,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final f = S.field;
    final items = <Widget>[
      for (final p in SurveyTrees.picks)
        _PickRow(
          theme: t,
          code: p.code,
          label: p.label(lang),
          icon: p.icon,
          urgent: p.urgent,
          selected: p.id == selectedId,
          minHeight: rowMinHeight,
          onTap: () => onPick(p),
        ),
      if (onTopics != null)
        _PickRow(
          theme: t,
          code: V2Strings.of(lang).topicsCode,
          label: V2Strings.of(lang).topicsLabel,
          icon: Icons.menu_book_outlined,
          urgent: false,
          selected: topicsSelected,
          minHeight: rowMinHeight,
          onTap: onTopics!,
        ),
      _PickRow(
        theme: t,
        code: f.manualCode,
        label: f.manualLabel,
        icon: null,
        urgent: false,
        manual: true,
        minHeight: rowMinHeight,
        onTap: onOther,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          BracketCard(
            background: t.paperBg,
            border: t.paperLine,
            bracket: t.paperLine,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 90),
                  child: Text(
                    f.pickSection,
                    style: TextStyle(
                      fontFamily: HavenFonts.typewriter,
                      fontFamilyFallback: HavenFonts.fallback,
                      color: t.paperMuted,
                      fontSize: 11,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 10.0;
                    final w =
                        (constraints.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: 4,
                      children: [
                        for (final item in items)
                          SizedBox(width: w, child: item),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Positioned(
            top: -8,
            right: 10,
            child: IgnorePointer(
              child: Stamp(
                text: f.notClassified,
                color: t.stamp,
                angleDeg: 2,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickRow extends StatelessWidget {
  final HavenTheme theme;
  final String code;
  final String label;
  final IconData? icon;
  final bool urgent;
  final bool manual;
  final bool selected;
  final double minHeight;
  final VoidCallback onTap;

  const _PickRow({
    required this.theme,
    required this.code,
    required this.label,
    required this.icon,
    required this.urgent,
    required this.minHeight,
    required this.onTap,
    this.manual = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final fg = urgent ? t.pickUrgent : t.pickText;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    _CheckBox(
                      color: manual ? t.paperMuted : fg,
                      size: 18,
                      dashed: manual,
                      checked: selected,
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 8),
                      Icon(icon, size: 22, color: fg),
                    ],
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            code,
                            style: TextStyle(
                              fontFamily: HavenFonts.mono,
                              color: urgent ? t.pickUrgent : t.pickCode,
                              fontSize: 9,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            label,
                            style: TextStyle(
                              fontFamily: HavenFonts.typewriter,
                              fontFamilyFallback: HavenFonts.fallback,
                              color: fg,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            DashedLine(color: t.pickLine.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  final Color color;
  final double size;
  final bool dashed;
  final bool checked;

  const _CheckBox({
    required this.color,
    required this.size,
    this.dashed = false,
    this.checked = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BoxPainter(color, dashed, checked),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  final Color color;
  final bool dashed;
  final bool checked;
  _BoxPainter(this.color, this.dashed, this.checked);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final r = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    if (!dashed) {
      canvas.drawRect(r, p);
    } else {
      // Köşe braketleri: kesik çerçeve izlenimi.
      final l = size.width * 0.35;
      canvas.drawLine(r.topLeft, r.topLeft.translate(l, 0), p);
      canvas.drawLine(r.topLeft, r.topLeft.translate(0, l), p);
      canvas.drawLine(r.topRight, r.topRight.translate(-l, 0), p);
      canvas.drawLine(r.topRight, r.topRight.translate(0, l), p);
      canvas.drawLine(r.bottomLeft, r.bottomLeft.translate(l, 0), p);
      canvas.drawLine(r.bottomLeft, r.bottomLeft.translate(0, -l), p);
      canvas.drawLine(r.bottomRight, r.bottomRight.translate(-l, 0), p);
      canvas.drawLine(r.bottomRight, r.bottomRight.translate(0, -l), p);
    }
    if (checked) {
      final i = r.deflate(4);
      canvas.drawLine(i.topLeft, i.bottomRight, p);
      canvas.drawLine(i.topRight, i.bottomLeft, p);
    }
  }

  @override
  bool shouldRepaint(covariant _BoxPainter old) =>
      old.color != color || old.dashed != dashed || old.checked != checked;
}

/// İlk mesajdan sonra yazı kutusunun üstünde kalan yatay kaydırmalı satır.
class QuickPicksRow extends StatelessWidget {
  final HavenTheme theme;
  final String lang;
  final String? selectedId;
  final void Function(QuickPick pick) onPick;
  final VoidCallback? onTopics;

  const QuickPicksRow({
    super.key,
    required this.theme,
    required this.lang,
    required this.onPick,
    this.selectedId,
    this.onTopics,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return Container(
      decoration: BoxDecoration(
        color: t.paperBg,
        border: Border(top: BorderSide(color: t.paperLine)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            for (final p in SurveyTrees.picks)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _RowButton(
                  theme: t,
                  label: p.label(lang),
                  urgent: p.urgent,
                  selected: p.id == selectedId,
                  onTap: () => onPick(p),
                ),
              ),
            if (onTopics != null)
              _RowButton(
                theme: t,
                label: V2Strings.of(lang).topicsCode,
                urgent: false,
                selected: selectedId == 'topics',
                onTap: onTopics!,
              ),
          ],
        ),
      ),
    );
  }
}

class _RowButton extends StatelessWidget {
  final HavenTheme theme;
  final String label;
  final bool urgent;
  final bool selected;
  final VoidCallback onTap;

  const _RowButton({
    required this.theme,
    required this.label,
    required this.urgent,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final fg = urgent ? t.pickUrgent : t.pickText;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: t.pickLine),
            right: BorderSide(color: t.pickLine),
            bottom: BorderSide(color: t.pickLine),
            left: BorderSide(
              color: selected ? t.hazardA : t.pickLine,
              width: selected ? 4 : 1,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CheckBox(color: fg, size: 12, checked: selected),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: HavenFonts.typewriter,
                fontFamilyFallback: HavenFonts.fallback,
                color: fg,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Terminal tarzı anket kartı: Sentinel sorar, kullanıcı tek dokunuşla seçer.
class SurveyCard extends StatelessWidget {
  final HavenTheme theme;
  final String lang;
  final SurveyNode node;
  final int step;
  final String timestamp;
  final void Function(SurveyOption option) onChoose;
  final VoidCallback onSkip;

  const SurveyCard({
    super.key,
    required this.theme,
    required this.lang,
    required this.node,
    required this.step,
    required this.timestamp,
    required this.onChoose,
    required this.onSkip,
  });

  int get _totalSteps =>
      step >= 2 || node.options.any((o) => o.next != null) ? 2 : 1;

  @override
  Widget build(BuildContext context) {
    final t = theme;
    final f = S.field;
    final base = TextStyle(
      fontFamily: HavenFonts.terminal,
      fontFamilyFallback: HavenFonts.fallback,
      color: t.termText,
    );
    return BracketCard(
      background: t.termBg,
      border: t.termLine,
      bracket: t.termDim,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${f.surveyAsks} · $timestamp · ${f.surveyStep} $step/$_totalSteps',
            style: base.copyWith(color: t.termDim, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            '> ${node.question(lang)}',
            style:
                base.copyWith(color: t.termBright, fontSize: 23, height: 1.2),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final columns = constraints.maxWidth >= 520 ? 3 : 2;
              final w = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < node.options.length; i++)
                    SizedBox(
                      width: w,
                      child: InkWell(
                        onTap: () => onChoose(node.options[i]),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                              border: Border.all(color: t.termDim)),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '[${i + 1}] ${node.options[i].label(lang)}',
                            style: base.copyWith(fontSize: 21, height: 1.15),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 4),
          InkWell(
            onTap: onSkip,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.centerLeft,
              child: Text(
                f.surveySkip,
                style: base.copyWith(
                  color: t.termDim,
                  fontSize: 16,
                  decoration: TextDecoration.underline,
                  decorationColor: t.termDim,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
