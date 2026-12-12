import 'package:material_ui/material_ui.dart';

import '../models/content_card.dart';
import '../services/emergency_contacts.dart';
import '../services/haven_content.dart';
import '../utils/strings.dart';
import '../utils/strings_v2.dart';
import '../utils/theme.dart';

/// Statik acil ekran (QUESTION_TREES state_machine.urgent_static).
///
/// * Model yok, ağ yok, soru yok (llm_allowed: false, bypass_questions).
/// * Acil numara yalnız kullanıcının seçtiği ülkeden ve yalnız doğrulanmış
///   tablodan; ülke yoksa numara tahmin edilmez.
/// * Çevrimdışı sınırlama her zaman görünür.
class UrgentScreen extends StatefulWidget {
  final HavenTheme theme;

  /// İlgili acil senaryo (ör. firstaid_emergency). Kartı görünürse
  /// statik olarak gösterilir; RAG veya model beklenmez.
  final String? scenarioKey;
  const UrgentScreen({super.key, required this.theme, this.scenarioKey});

  @override
  State<UrgentScreen> createState() => _UrgentScreenState();
}

class _UrgentScreenState extends State<UrgentScreen> {
  HavenContent get _c => HavenContent.instance;

  @override
  void initState() {
    super.initState();
    // Önceden yüklüyse anında döner; değilse yerel varlıklardan yükler.
    _c.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _pickCountry() async {
    final lang = S.language.value;
    final s = V2Strings.of(lang);
    final list = _c.contacts.all;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: widget.theme.paperBg,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(s.emergencyCountryNone),
              onTap: () => Navigator.pop(ctx, ''),
            ),
            for (final c in list)
              ListTile(
                title: Text('${c.name.of(lang)} (${c.country})'),
                onTap: () => Navigator.pop(ctx, c.country),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    final code = picked.isEmpty ? null : picked;
    _c.country = code;
    try {
      await EmergencyContacts.saveCountry(code);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final lang = S.language.value;
    final s = V2Strings.of(lang);
    final country = _c.country;
    final contact = _c.contacts.numberFor(country);
    final countryName = country == null
        ? s.emergencyCountryNone
        : (_c.contacts.all
                .where((c) => c.country == country)
                .map((c) => c.name.of(lang))
                .firstOrNull ??
            country);
    final approvedNumber =
        contact != null && contact.reviewState == ReviewState.approved;

    TextStyle body([double size = 16]) => TextStyle(
          fontFamily: HavenFonts.mono,
          fontFamilyFallback: HavenFonts.fallback,
          color: t.dialogText,
          fontSize: size,
          height: 1.35,
        );

    return Scaffold(
      backgroundColor: t.dialogBg,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 600;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 640 : c.maxWidth),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.emergencyTitle,
                            style: const TextStyle(
                              fontFamily: HavenFonts.stencil,
                              fontFamilyFallback: HavenFonts.fallback,
                              color: Color(0xFFE5534B),
                              fontSize: 26,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: s.back,
                          child: InkWell(
                            key: const ValueKey('urgent-back'),
                            onTap: () => Navigator.of(context).maybePop(),
                            child: Container(
                              constraints: const BoxConstraints(
                                  minHeight: 48, minWidth: 48),
                              alignment: Alignment.center,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                  border: Border.all(color: t.dialogBtnLine)),
                              child: Text(s.back,
                                  style: body(13).copyWith(
                                      color: t.dialogBtnText,
                                      letterSpacing: 1.5)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(s.emergencyLead,
                        style: body(18).copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Container(
                      key: const ValueKey('urgent-number-box'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: const Color(0xFFE5534B), width: 2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (contact != null) ...[
                            Text(
                              S.format(s.emergencyCallVerified,
                                  {'number': contact.number}),
                              style: body(28).copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFE5534B)),
                            ),
                            if (!approvedNumber) ...[
                              const SizedBox(height: 4),
                              Text('[${s.draftStamp}]',
                                  style: body(12).copyWith(color: t.roWarn)),
                            ],
                          ] else
                            Text(
                              country == null
                                  ? s.emergencyNoCountry
                                  : s.emergencyUnverified,
                              style: body(16),
                            ),
                          const SizedBox(height: 10),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              Text('${s.emergencyCountryLabel}: $countryName',
                                  style: body(13)),
                              OutlinedButton(
                                key: const ValueKey('urgent-pick-country'),
                                onPressed: _pickCountry,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  foregroundColor: t.dialogBtnText,
                                  side: BorderSide(color: t.dialogBtnLine),
                                ),
                                child: Text(s.emergencyPickCountry),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(s.emergencyStatic, style: body(16)),
                    for (final card in widget.scenarioKey == null
                        ? const <ContentCard>[]
                        : _c.store.urgentCards(
                            scenarioKey: widget.scenarioKey,
                            country: country)) ...[
                      const SizedBox(height: 16),
                      Container(
                        key: ValueKey('urgent-card-${card.cardId}'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            border: Border.all(color: t.dialogBtnLine)),
                        child: Text(
                          card.toSkillText(
                            lang,
                            sourceLine: _c.store.sourceLine(card, lang),
                            stamp:
                                _c.store.isApproved(card) ? null : s.draftStamp,
                            emergencyNumber: contact?.number,
                          ),
                          style: body(14),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(10),
                      color: t.roBg,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.wifi_off, size: 16, color: t.roWarn),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(s.offlineLimit,
                                key: const ValueKey('urgent-offline-limit'),
                                style: body(13).copyWith(color: t.roText)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(s.noModelNeeded,
                        style: body(11).copyWith(color: t.dialogBtnText)),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
