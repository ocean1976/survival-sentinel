# Haven Protocol: Claude Code Devir Talimatı (11 Aralık 2026)

Bu dosya tek başına yeterlidir. Repo kökünde durur; Claude Code oturumu bununla başlar.

## 0. Hedef

**Fold 7'de açılan, yeni tasarımla (kâğıt kılavuz + fosfor terminal) çalışan, anket akışlı bir APK.** Gerçek model bu turda şart değil: mock modda tüm akış, tasarım ve 28 hazır cevap çalışmalı. Gerçek model (Gemma 4 E2B, flutter_gemma) sonraki tur.

Kaynaklar (hepsi repoda):

| Dosya | İçerik |
|---|---|
| `docs/design/DESIGN_SPEC.md` | Kilitli tasarımın bölge bölge ölçü, renk, yazı tipi ve davranış tanımı. **Birincil kaynak.** |
| `docs/design/theme_tokens.json` | normal + bunker palet sabitleri (hex) |
| `docs/design/survey_tree.json` | 7 hızlı seçim, 7 anket ağacı, 28 cevap, boot satırları, metin eşleştirme için anahtar kelimeler |
| `docs/mockups/Main.dc.html`, `Inner.dc.html` | Görsel referans (artifact HTML'i, tek başına çalışmaz, stil spec'i olarak oku) |
| `CLAUDE_CODE_FIXES_V2.md` | Ekim 2026 fix listesi (P0-1 context, P0-2 crash-loop, P0-3 prompt, P0-4 skill içerik hataları, P1, P2) |
| `reference/parcaA_oct2026/` | Ekim 2026'da önceki tema için yazılmış, derlenmemiş Dart taslakları (`survey_tree.dart`, `quick_picks.dart`, `field_widgets.dart`, `chat_screen.dart` entegrasyonu). Yapı ve akış doğru, renk ve yazı tipleri ESKİ. Sıfırdan yazmak yerine buradan başla, DESIGN_SPEC'e göre güncelle. Repoya olduğu gibi kopyalama. |
| `CLAUDE.md` | Proje kuralları (tıbbi güvenlik §6.5 geçerli; "her yanıttan sonra dispose" ve "contextSize 2048" maddeleri GEÇERSİZ, P2-8 düzeltecek) |

## 1. Çalışma kuralları

| Kural | Detay |
|---|---|
| Önce oku | Her değişiklikten önce dosyayı oku. `lib/screens/chat_screen.dart` (~900 satır), `lib/utils/theme.dart` (`HavenTheme`, `HavenMode.normal/bunker`), `lib/services/skill_router.dart`, `lib/utils/prompt_builder.dart`, `lib/models/parsed_response.dart` (işaretler: ▲ ACİL / » PROTOKOL / ◆ KRİTİK ve ⚠️ 📋 ⚡ ⚕️), `lib/utils/strings.dart` (`S.current`, `S.language`), `lib/services/usage_service.dart`. |
| Mimariyi koru | Mock mod silinmez (web için gerekli). Skill dosyaları assets'ten okunur, hardcode edilmez. `parsed_response.dart` işaretleri değişmez. |
| Her adım ayrı commit | `feat:` / `fix:` / `refactor:` / `docs:` prefix. Her commit öncesi `flutter analyze` temiz. |
| Model dosyası commit edilmez | `.gitignore` kontrol et. |
| Belirsizlikte | `DESIGN_SPEC.md` > maket HTML > bu dosya > `CLAUDE.md`. Çelişki görürsen önce sor, tahmin etme. |
| Dil | TR varsayılan, EN ikinci. Yeni her metin `strings.dart` veya `survey_tree.dart` içinde iki dilde. |
| Em-dash yasak | Kodda, yorumda, kullanıcıya görünen metinde uzun tire (U+2014) kullanma; "-" veya ";" kullan. |

## 2. Adım 0: Durum tespiti (hiçbir şey yazmadan)

```bash
git log --oneline -15
ls lib/models lib/widgets lib/services lib/utils
grep -n "nCtx" lib/services/ai_service_mobile.dart
grep -n "didLastInitCrash" lib/screens/chat_screen.dart lib/services/usage_service.dart
ls assets/fonts
flutter --version
flutter analyze
```

Raporla: (a) `survey_tree.dart` ve `quick_picks.dart` var mı (Ekim'de hazırlanan "Parça A" yüklendi mi), (b) `nCtx` değeri, (c) crash-loop kontrolü çağrılıyor mu, (d) analyze temiz mi. Bu rapora göre Adım 1'deki "zaten yapılmış" maddeleri atla.

## 3. Adım 1: P0 düzeltmeleri (CLAUDE_CODE_FIXES_V2.md)

Sırayla, her biri ayrı commit: **P0-1** (nCtx 4096, thread 4, temp 0.5) → **P0-2** (crash-loop koruması gerçekten çağrılsın) → **P0-3 + P0-3b** (yeni kısa system prompt, SYSTEM_PROMPT.md senkron) → **P0-4** (first_aid ve fracture tıbbi satırlar). Zaten uygulanmış olanı atla.

## 4. Adım 2: Yazı tipleri

```bash
mkdir -p assets/fonts
curl -L -o assets/fonts/BlackOpsOne-Regular.ttf https://github.com/google/fonts/raw/main/ofl/blackopsone/BlackOpsOne-Regular.ttf
curl -L -o assets/fonts/SpecialElite-Regular.ttf https://github.com/google/fonts/raw/main/ofl/specialelite/SpecialElite-Regular.ttf
curl -L -o assets/fonts/VT323-Regular.ttf https://github.com/google/fonts/raw/main/ofl/vt323/VT323-Regular.ttf
```

Üçü de OFL. Her dosyanın > 20 KB olduğunu doğrula (`ls -la`); 404 HTML inmiş olabilir. `pubspec.yaml`'da `fonts:` altına üç aileyi ekle (`BlackOpsOne`, `SpecialElite`, `VT323`). Bir font inmezse Space Mono yedek kalır; uygulama yine derlenir.

## 5. Adım 3: Tema (`lib/utils/theme.dart`)

`HavenTheme` sınıfına `theme_tokens.json` içindeki alanları ekle (normal ve bunker için ayrı değerler). Mevcut alan adlarını koru, yenilerini şu isimlerle ekle: `binder, hBg, hBorder, hText, hSub, hLine, hSurface, hazardA, hazardB, paperBg, paperLine, paperMuted, stamp, termBg, termText, termDim, termBright, termLine, pickText, pickUrgent, pickCode, pickLine, inputLine, inputText, prompt, sendBg, sendText, dialogBg, dialogText, dialogBtnText, dialogBtnLine, scanline`. `scrim` ve `scan` rgba değerleri `Color.fromRGBO` ile. Normal `background` = `#CDC7AC`.

## 6. Adım 4: Veri modeli (`lib/models/survey_tree.dart`, yeni)

`survey_tree.json`'u Dart sabitlerine çevir:

| Sınıf | Alanlar |
|---|---|
| `QuickPick` | id, code, labelTr/En, questionTr/En, urgent, skillId (breath/blood → first_aid, fire → fire, quake → earthquake, flood → flood, lost → lost_wilderness, water → water), icon (Material Icons) |
| `SurveyNode` | questionTr/En, options; `defaultAnswerKey()` = her seviyede ilk seçenek |
| `SurveyOption` | labelTr/En, next?, answerKey? |
| `SurveyAnswer` | urgent, steps, important; `toSkillText()` çıktısı `▲ ACİL: ...` / `» PROTOKOL:` + `01.` adımlar / `◆ KRİTİK:` + `- ...` formatında (parsed_response bunu bloklara ayırır) |
| `SurveyTrees` | `picks`, `trees`, `answers`, `routeText(String)` (json'daki `route_rules` ile muhafazakâr eşleştirme; Türkçe karakter normalize, emin değilse null) |

EN çevirileri: JSON yalnızca TR içeriyor; soru ve seçenek etiketlerini EN'e çevir, 28 cevabı şimdilik TR bırak ve EN dilde de TR cevap göster (sonraki tur çevrilir). Bunu kodda `// TODO(en)` ile işaretle.

## 7. Adım 5: Widget'lar (`lib/widgets/`, yeni dosyalar)

| Dosya | İçerik |
|---|---|
| `field_widgets.dart` | `HazardStripe` (CustomPaint, 135° çizgi), `BracketCard` (Stack + 4 köşe, 10 px, 2 px çizgi), `BootTerminal` (StatefulWidget, 420 ms satır, 500 ms imleç, ╔═ başlık satırı), `StatusStrip` |
| `quick_picks.dart` | `QuickPicksGrid` (LayoutBuilder + Wrap, ≥600 dp 4 sütun, yoksa 2; kutu + ikon + kod + etiket, kesik alt çizgi), `QuickPicksRow` (yatay kaydırma, 44 px), `SurveyCard` (terminal panel, `[n] seçenek` butonları, `[0] bilmiyorum`) |
| `crt_overlay.dart` (mevcut) | `lineColor` ve `vignette` parametreleri; normal modda hafif, bunker'da yeşil + vignette; her modda çizilir, `IgnorePointer` içinde |

## 8. Adım 6: Sohbet ekranı entegrasyonu (`lib/screens/chat_screen.dart`)

| Değişiklik | Detay |
|---|---|
| `ChatMessage` | `MessageKind { user, ai, survey, asked }`, `survey` (SurveyNode?), `step` alanları |
| Başlık | DESIGN_SPEC §2 satır 1-2: `[=]`, wifi_off ikonu, "HAVEN PROTOCOL" (BlackOpsOne), alt satır "SAHA KILAVUZU · FM-HP-01 · SAYFA n · gg.aa", YENİ, SOS (eğik, -2°; `Transform.rotate`), altına `HazardStripe` |
| Liste | index 0 `BootTerminal`; index 1 `QuickPicksGrid` (sadece kullanıcı mesajı yoksa); sonra mesajlar; `survey` → `SurveyCard`, `asked` → tek satır `SENTINEL> soru`, `ai` → kâğıt kılavuz kartı (ACİL damgası, altı çizili acil cümle, PROTOKOL, NOT, feragat) |
| Akış | `_onQuickPick` → `_startSurvey`; `_onSurveyChoose` → next ise adım 2, answerKey ise `_finishSurvey`; `_onSurveySkip` → `defaultAnswerKey`; `_sendMessage` başında `SurveyTrees.routeText` kontrolü; `_closeOpenSurvey` açık anketi `asked`'a çevirir |
| `_finishSurvey` | Günlük limit kontrolü aynı; mock modda `answers[key].toSkillText()`; gerçek modda `PromptBuilder.build(userMessage: '$soru Durum: $seçimler.', skill: byId(skillId), language)` |
| `SkillRouter.byId(id, lang)` | Yeni metot; önce istenen dil havuzu, yoksa diğeri |
| Yazı kutusu | `OPR>` etiketi, alt çizgili input (odakta `termText`), gönder butonu; altına `StatusStrip` ("SİNYAL: YOK · VERİ: CİHAZDA" / "MOD: SAHA" veya "MOD: BUNKER") |
| Sol cilt çizgisi | Sohbet alanının solunda, x=14, 2 px dashed `binder` (CustomPaint) |
| Fold uyumu | `MediaQuery.sizeOf(context).width >= 600` ile sütun sayısı; ekran katlanıp açılınca state kaybolmamalı (manifest `configChanges` zaten uygun) |

Mock banner ve gerçek-AI banner'ı koru; mock banner'da `SEBEP:` satırı (son init hatası) görünsün.

## 9. Adım 7: Doğrulama

```bash
flutter analyze
flutter test
flutter build apk --release
```

Test dosyası ekle: `test/survey_tree_test.dart` (her ağaç `defaultAnswerKey()` geçerli bir `answers` anahtarı döndürür; `routeText('evde yangin var') == 'fire'`, `routeText('deprm oldu') == 'quake'`, `routeText('bebeğim ateşlendi') == null`).

Cihaz testi (Fold 7, USB, `flutter run --release`), hepsi mock modda geçerli:

| Test | Beklenti |
|---|---|
| Açılış | Boot terminali 4 satır akar, hızlı seçim kartı 8 satır (dış ekran 2 sütun) |
| Telefonu aç | İç ekranda 4 sütun, kaybolan mesaj yok |
| `[YNG-03] Yangın` → Bina içi → Mahsur kaldım | 2 adımlı anket, sonra kırmızı ACİL damgalı kâğıt kart |
| YENİ → `deprm oldu` yaz | Aynı anket akışı yazıdan tetiklenir |
| `merhaba` yaz | Anket yok, normal mock yanıt |
| SOS → SOS BAŞLAT | Onay penceresi, sonra bunker paleti ve `SOS T-71:59:xx` sayacı |
| Ayarlar `[=]` | Mevcut Settings ekranı açılır |
| Sistem yazı boyutu "büyük" | Metin taşmadan büyür |

## 10. Teslim

1. Tüm commitler `master`'a push.
2. `docs/CHANGELOG.md` oluştur: tarih, yapılan adımlar, atlanan maddeler (neden), bilinen eksikler (EN cevaplar, gerçek model).
3. GitHub Actions `Build Android APK` yeşil olmalı (workflow Flutter 3.38.4'e sabitli; Gradle 8.7 ile uyumlu, Flutter'ı yükseltme). Artifact `survival-sentinel-release` indirilebilir olmalı.
4. Son mesajda: commit listesi, APK yolu, cihaz test tablosunun sonucu.

## 11. Sonraki tur (bu turda YAPMA)

| Konu | Not |
|---|---|
| Gerçek model | llama_cpp_dart yerine flutter_gemma + Gemma 4 E2B (.litertlm, ~2.4 GB); `model_downloader.dart` URL ve checksum değişir; `ai_service_mobile.dart` yeniden yazılır |
| EN cevaplar | 28 cevabın İngilizcesi |
| HUD okuma şeridi | PİL / GPS / AĞ yalnızca gerçek veri bağlanınca |
| RAG | Ayrı araştırma, ayrı plan |
