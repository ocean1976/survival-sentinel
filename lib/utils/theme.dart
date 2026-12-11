import 'package:flutter/material.dart';

enum HavenMode { normal, bunker }

class HavenTheme {
  final HavenMode mode;

  final Color background;
  final Color surface;
  final Color headerBg;
  final Color headerBorder;
  final Color divider;

  final Color primary;
  final Color primaryDim;
  final Color textPrimary;
  final Color textMuted;
  final Color textSubtle;

  final Color aiBg;
  final Color aiBorder;
  final Color aiLabel;
  final Color userBg;
  final Color userBorder;
  final Color userLabel;
  final Color messageText;

  final Color urgent;
  final Color protocol;
  final Color critical;
  final Color cursor;

  final Color inputBg;
  final Color inputFieldBg;
  final Color inputBorder;
  final Color inputPrompt;
  final Color inputText;
  final Color sendBg;

  final Color disclaimerBg;
  final Color disclaimerBorder;
  final Color disclaimerText;

  final Color offlineBadgeBg;
  final Color offlineBadgeText;

  final List<Color> sosGradient;
  final Color sosBorder;
  final Color sosText;

  // Saha kılavuzu + fosfor terminal (docs/design/theme_tokens.json)
  final Color ink;
  final Color binder;
  final Color hBg;
  final Color hBorder;
  final Color hText;
  final Color hSub;
  final Color hLine;
  final Color hSurface;
  final Color roBg;
  final Color roText;
  final Color roGood;
  final Color roWarn;
  final Color roBad;
  final Color hazardA;
  final Color hazardB;
  final Color paperBg;
  final Color paperLine;
  final Color paperMuted;
  final Color stamp;
  final Color termBg;
  final Color termText;
  final Color termDim;
  final Color termBright;
  final Color termLine;
  final Color pickText;
  final Color pickUrgent;
  final Color pickCode;
  final Color pickLine;
  final Color inputBar;
  final Color inputLine;
  final Color prompt;
  final Color sendText;
  final Color dialogBg;
  final Color dialogText;
  final Color dialogBtnText;
  final Color dialogBtnLine;
  final Color scrim;
  final Color scanline;

  const HavenTheme._({
    required this.mode,
    required this.background,
    required this.surface,
    required this.headerBg,
    required this.headerBorder,
    required this.divider,
    required this.primary,
    required this.primaryDim,
    required this.textPrimary,
    required this.textMuted,
    required this.textSubtle,
    required this.aiBg,
    required this.aiBorder,
    required this.aiLabel,
    required this.userBg,
    required this.userBorder,
    required this.userLabel,
    required this.messageText,
    required this.urgent,
    required this.protocol,
    required this.critical,
    required this.cursor,
    required this.inputBg,
    required this.inputFieldBg,
    required this.inputBorder,
    required this.inputPrompt,
    required this.inputText,
    required this.sendBg,
    required this.disclaimerBg,
    required this.disclaimerBorder,
    required this.disclaimerText,
    required this.offlineBadgeBg,
    required this.offlineBadgeText,
    required this.sosGradient,
    required this.sosBorder,
    required this.sosText,
    required this.ink,
    required this.binder,
    required this.hBg,
    required this.hBorder,
    required this.hText,
    required this.hSub,
    required this.hLine,
    required this.hSurface,
    required this.roBg,
    required this.roText,
    required this.roGood,
    required this.roWarn,
    required this.roBad,
    required this.hazardA,
    required this.hazardB,
    required this.paperBg,
    required this.paperLine,
    required this.paperMuted,
    required this.stamp,
    required this.termBg,
    required this.termText,
    required this.termDim,
    required this.termBright,
    required this.termLine,
    required this.pickText,
    required this.pickUrgent,
    required this.pickCode,
    required this.pickLine,
    required this.inputBar,
    required this.inputLine,
    required this.prompt,
    required this.sendText,
    required this.dialogBg,
    required this.dialogText,
    required this.dialogBtnText,
    required this.dialogBtnLine,
    required this.scrim,
    required this.scanline,
  });

  /// Normal (saha kılavuzu) paleti. Eski alanlar diğer ekranlar için korunur.
  static const HavenTheme normal = HavenTheme._(
    mode: HavenMode.normal,
    background: Color(0xFFCDC7AC),    // theme_tokens normal.bg
    surface: Color(0xFF9EA89A),       // btnBg / infoBg
    headerBg: Color(0xFFA8B2A4),
    headerBorder: Color(0xFF868E82),
    divider: Color(0xFFA8B0A4),
    primary: Color(0xFF283826),       // headerTitle
    primaryDim: Color(0xFF5A6A56),    // headerSub
    textPrimary: Color(0xFF2A3428),
    textMuted: Color(0xFF5A6A56),
    textSubtle: Color(0xFF8A9484),
    aiBg: Color(0xFFE1E2DE),
    aiBorder: Color(0xFF887244),
    aiLabel: Color(0xFF74603A),
    userBg: Color(0xFFD5DCD6),
    userBorder: Color(0xFF6A8A5A),
    userLabel: Color(0xFF566054),
    messageText: Color(0xFF2A3428),
    urgent: Color(0xFF9B1B1B),        // acilColor inline
    protocol: Color(0xFF3D6B35),
    critical: Color(0xFFD67B37),
    cursor: Color(0xFF3D6B35),
    inputBg: Color(0xFFACB4A8),
    inputFieldBg: Color(0xFFCCD2C6),
    inputBorder: Color(0xFF929A8E),
    inputPrompt: Color(0xFF3D6B35),
    inputText: Color(0xFF2B2416),
    sendBg: Color(0xFF2B2416),
    disclaimerBg: Color(0xFFAAB2A4),
    disclaimerBorder: Color(0xFF929A8E),
    disclaimerText: Color(0xFF566054),
    offlineBadgeBg: Color(0xFF3D4F35),
    offlineBadgeText: Color(0xFFA8B89A),
    sosGradient: [Color(0xFFC0392B), Color(0xFFA93226)],
    sosBorder: Color(0xFFE74C3C),
    sosText: Color(0xFFFFFFFF),
    // Yeni tasarım tokenları
    ink: Color(0xFF22201A),
    binder: Color(0xFF8E8260),
    hBg: Color(0xFF353D2B),
    hBorder: Color(0xFF1B2014),
    hText: Color(0xFFEDE6CA),
    hSub: Color(0xFFCFC7A0),
    hLine: Color(0xFF8A8F6A),
    hSurface: Color(0xFF4A5340),
    roBg: Color(0xFF2A3122),
    roText: Color(0xFFCFC7A0),
    roGood: Color(0xFFB7D98A),
    roWarn: Color(0xFFFFB347),
    roBad: Color(0xFFFF6B4A),
    hazardA: Color(0xFFD9A441),
    hazardB: Color(0xFF1E2216),
    paperBg: Color(0xFFEBE4CA),
    paperLine: Color(0xFF2B2416),
    paperMuted: Color(0xFF5B513A),
    stamp: Color(0xFFB3261E),
    termBg: Color(0xFF050806),
    termText: Color(0xFF5CE38A),
    termDim: Color(0xFF2E8A52),
    termBright: Color(0xFFB8FFD0),
    termLine: Color(0xFF1F4A2E),
    pickText: Color(0xFF2B2416),
    pickUrgent: Color(0xFFB3261E),
    pickCode: Color(0xFF5B513A),
    pickLine: Color(0xFF2B2416),
    inputBar: Color(0xFFCDC7AC),
    inputLine: Color(0xFF2B2416),
    prompt: Color(0xFF2B2416),
    sendText: Color(0xFFE7DEBF),
    dialogBg: Color(0xFFE7DEBF),
    dialogText: Color(0xFF2B2416),
    dialogBtnText: Color(0xFF2B2416),
    dialogBtnLine: Color(0xFF2B2416),
    scrim: Color.fromRGBO(20, 18, 10, 0.7),
    scanline: Color.fromRGBO(0, 0, 0, 0.045),
  );

  /// Bunker (SOS) paleti: siyah + fosfor.
  static const HavenTheme bunker = HavenTheme._(
    mode: HavenMode.bunker,
    background: Color(0xFF050806),
    surface: Color(0xFF0E120A),
    headerBg: Color(0xFF060804),
    headerBorder: Color(0xFF1C2218),
    divider: Color(0xFF1C2218),
    primary: Color(0xFF7CAA6A),
    primaryDim: Color(0xFF5A8048),
    textPrimary: Color(0xFF6A9858),
    textMuted: Color(0xFF486A3A),
    textSubtle: Color(0xFF2A4022),
    aiBg: Color(0xFF0C0E08),
    aiBorder: Color(0xFF486A38),
    aiLabel: Color(0xFF486A38),
    userBg: Color(0xFF0A0C07),
    userBorder: Color(0xFF3A5A2E),
    userLabel: Color(0xFF3A5A2E),
    messageText: Color(0xFF6A9858),
    urgent: Color(0xFFC85030),
    protocol: Color(0xFF7CAA6A),
    critical: Color(0xFFC89840),
    cursor: Color(0xFF7CAA6A),
    inputBg: Color(0xFF060804),
    inputFieldBg: Color(0xFF0C0E08),
    inputBorder: Color(0xFF1C2218),
    inputPrompt: Color(0xFF7CAA6A),
    inputText: Color(0xFF5CE38A),
    sendBg: Color(0xFF1F4A2E),
    disclaimerBg: Color(0xFF060804),
    disclaimerBorder: Color(0xFF1C2218),
    disclaimerText: Color(0xFF2A4022),
    offlineBadgeBg: Color(0xFF1C2218),
    offlineBadgeText: Color(0xFF5A8048),
    sosGradient: [Color(0xFF8A3A28), Color(0xFF6A2A1A)],
    sosBorder: Color(0xFF5A2218),
    sosText: Color(0xFFCC8070),
    // Yeni tasarım tokenları
    ink: Color(0xFF5CE38A),
    binder: Color(0xFF1F4A2E),
    hBg: Color(0xFF030503),
    hBorder: Color(0xFF1F4A2E),
    hText: Color(0xFFB8FFD0),
    hSub: Color(0xFF2E8A52),
    hLine: Color(0xFF1F4A2E),
    hSurface: Color(0xFF0A120C),
    roBg: Color(0xFF071009),
    roText: Color(0xFF2E8A52),
    roGood: Color(0xFF5CE38A),
    roWarn: Color(0xFFC89840),
    roBad: Color(0xFFFF6B4A),
    hazardA: Color(0xFF2E8A52),
    hazardB: Color(0xFF050806),
    paperBg: Color(0xFF071009),
    paperLine: Color(0xFF5CE38A),
    paperMuted: Color(0xFF2E8A52),
    stamp: Color(0xFFFF6B4A),
    termBg: Color(0xFF050806),
    termText: Color(0xFF5CE38A),
    termDim: Color(0xFF2E8A52),
    termBright: Color(0xFFB8FFD0),
    termLine: Color(0xFF1F4A2E),
    pickText: Color(0xFF5CE38A),
    pickUrgent: Color(0xFFFF6B4A),
    pickCode: Color(0xFF2E8A52),
    pickLine: Color(0xFF2E8A52),
    inputBar: Color(0xFF050806),
    inputLine: Color(0xFF2E8A52),
    prompt: Color(0xFFB8FFD0),
    sendText: Color(0xFFB8FFD0),
    dialogBg: Color(0xFF071009),
    dialogText: Color(0xFF5CE38A),
    dialogBtnText: Color(0xFF5CE38A),
    dialogBtnLine: Color(0xFF2E8A52),
    scrim: Color.fromRGBO(0, 0, 0, 0.8),
    scanline: Color.fromRGBO(92, 227, 138, 0.07),
  );
}

/// Yazı tipi aileleri (pubspec.yaml fonts). Yüklenemezse SpaceMono'ya düşer.
class HavenFonts {
  HavenFonts._();
  static const String stencil = 'BlackOpsOne';
  static const String typewriter = 'SpecialElite';
  static const String terminal = 'VT323';
  static const String mono = 'SpaceMono';
  static const List<String> fallback = ['SpaceMono'];
}
