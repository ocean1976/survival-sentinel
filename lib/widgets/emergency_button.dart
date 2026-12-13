import 'package:material_ui/material_ui.dart';

import '../screens/urgent_screen.dart';
import '../utils/strings.dart';
import '../utils/strings_v2.dart';
import '../utils/theme.dart';

/// Her ekranda görünen ACİL düğmesi. Statik acil ekranı açar; model, ağ
/// veya soru zinciri beklemez.
class EmergencyButton extends StatelessWidget {
  final HavenTheme theme;
  final bool compact;

  /// Başlıkta küçük ikon (telefon + "ACİL"): sahip kararı 2026-12-13,
  /// tam genişlik şerit sohbet alanından yer yiyordu.
  final bool icon;
  const EmergencyButton(
      {super.key, required this.theme, this.compact = false, this.icon = false});

  static Future<void> open(BuildContext context, HavenTheme theme,
          {String? scenarioKey, String? leadCardId}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => UrgentScreen(
            theme: theme, scenarioKey: scenarioKey, leadCardId: leadCardId),
        fullscreenDialog: true,
      ));

  Widget _icon(BuildContext context, V2Strings s) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2)),
      child: Semantics(
        button: true,
        label: s.emergencyTitle,
        hint: s.emergencyHint,
        child: Tooltip(
          message: s.emergencyHint,
          child: Material(
            color: const Color(0xFFB3261E),
            child: InkWell(
              key: const ValueKey('haven-emergency-button'),
              onTap: () => open(context, theme),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF7A1A14), width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.call, color: Color(0xFFF5EFD8), size: 18),
                    Text(
                      s.emergencyIconLabel,
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: HavenFonts.stencil,
                        fontFamilyFallback: HavenFonts.fallback,
                        color: Color(0xFFF5EFD8),
                        fontSize: 9,
                        height: 1.1,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = V2Strings.of(S.language.value);
    if (icon) return _icon(context, s);
    return Semantics(
      button: true,
      label: s.emergencyTitle,
      hint: s.emergencyHint,
      child: Tooltip(
        message: s.emergencyHint,
        child: Material(
          color: const Color(0xFFB3261E),
          child: InkWell(
            key: const ValueKey('haven-emergency-button'),
            onTap: () => open(context, theme),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF7A1A14), width: 2),
              ),
              // Faktörlü Align: gevşek kısıtta (ör. floatingActionButton)
              // bütün ekranı kaplamasın, yalnız yazı kadar yer tutsun.
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  compact ? s.emergencyButtonShort : s.emergencyButton,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontFamily: HavenFonts.stencil,
                    fontFamilyFallback: HavenFonts.fallback,
                    color: Colors.white,
                    fontSize: compact ? 11 : 13,
                    height: 1.05,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dar ekranlar için tam genişlik ACİL YARDIM şeridi.
class EmergencyBar extends StatelessWidget {
  final HavenTheme theme;
  const EmergencyBar({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    final s = V2Strings.of(S.language.value);
    // Şerit zaten büyük ve kalın; yazı ölçeğini 1.3 ile sınırla ki küçük
    // ekranda sohbet alanını yemesin.
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
      child: Semantics(
        button: true,
        label: s.emergencyTitle,
        hint: s.emergencyHint,
        child: Material(
          color: const Color(0xFFB3261E),
          child: InkWell(
            key: const ValueKey('haven-emergency-button'),
            onTap: () => EmergencyButton.open(context, theme),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '▲ ${s.emergencyButton}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: HavenFonts.stencil,
                      fontFamilyFallback: HavenFonts.fallback,
                      color: Color(0xFFF5EFD8),
                      fontSize: 15,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    s.emergencyHint,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: HavenFonts.mono,
                      fontFamilyFallback: HavenFonts.fallback,
                      color: Color(0xFFF5EFD8),
                      fontSize: 11,
                      height: 1.2,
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
}
