import 'package:material_ui/material_ui.dart';

import '../utils/strings.dart';
import '../utils/theme.dart';
import 'field_widgets.dart';

/// SOS onay penceresi (DESIGN_SPEC §3): tehlike şeritli üst bant,
/// "SOS PROTOKOLÜ" başlığı, açıklama, VAZGEÇ / SOS BAŞLAT.
Future<bool?> showSOSConfirmDialog(BuildContext context, HavenTheme theme) {
  final s = S.current;
  final f = S.field;
  return _showFieldDialog(
    context,
    theme: theme,
    title: f.sosProtocol,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: _bodyStyle(theme, 15),
            children: [
              TextSpan(text: s.sosDialogIntroPrefix),
              TextSpan(
                text: s.sosDialogIntroBold,
                style: TextStyle(
                  color: theme.stamp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextSpan(text: s.sosDialogIntroSuffix),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final line in [
          s.sosBullet72h,
          s.sosBulletDarkMode,
          s.sosBulletCooldown,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('- $line', style: _bodyStyle(theme, 14)),
          ),
      ],
    ),
    cancelLabel: f.sosCancel,
    confirmLabel: f.sosStart,
  );
}

/// Bunker modunda SOS butonuna tekrar basılınca: normal moda dönüş onayı.
Future<bool?> showSOSEndDialog(BuildContext context, HavenTheme theme) {
  final f = S.field;
  return _showFieldDialog(
    context,
    theme: theme,
    title: f.sosEndTitle,
    body: Text(f.sosEndBody, style: _bodyStyle(theme, 15)),
    cancelLabel: f.sosCancel,
    confirmLabel: f.sosEndConfirm,
  );
}

TextStyle _bodyStyle(HavenTheme t, double size) => TextStyle(
      fontFamily: HavenFonts.typewriter,
      fontFamilyFallback: HavenFonts.fallback,
      color: t.dialogText,
      fontSize: size,
      height: 1.5,
    );

Future<bool?> _showFieldDialog(
  BuildContext context, {
  required HavenTheme theme,
  required String title,
  required Widget body,
  required String cancelLabel,
  required String confirmLabel,
}) {
  final t = theme;
  return showDialog<bool>(
    context: context,
    barrierColor: t.scrim,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          decoration: BoxDecoration(
            color: t.dialogBg,
            border: Border.all(color: t.dialogBtnLine, width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HazardStripe(height: 10, colorA: t.hazardA, colorB: t.hazardB),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: HavenFonts.stencil,
                          fontFamilyFallback: HavenFonts.fallback,
                          color: t.stamp,
                          fontSize: 18,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      body,
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _DialogButton(
                              theme: t,
                              label: cancelLabel,
                              filled: false,
                              onTap: () => Navigator.of(ctx).pop(false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DialogButton(
                              theme: t,
                              label: confirmLabel,
                              filled: true,
                              onTap: () => Navigator.of(ctx).pop(true),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DialogButton extends StatelessWidget {
  final HavenTheme theme;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _DialogButton({
    required this.theme,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = theme;
    return Material(
      color: filled ? t.stamp : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(
              color: filled ? t.stamp : t.dialogBtnLine,
              width: 2,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: HavenFonts.stencil,
              fontFamilyFallback: HavenFonts.fallback,
              color: filled ? const Color(0xFFF5EFD8) : t.dialogBtnText,
              fontSize: 14,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
