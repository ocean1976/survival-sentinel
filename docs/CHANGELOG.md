# Değişiklik Günlüğü

## 2026-12-12: Gerçek model Gemma 4 E2B (LiteRT-LM)

- `llama_cpp_dart` + Gemma 2 2B kaldırıldı (cihazda kütüphane hiç yüklenmiyordu). Yerine `flutter_edge_ai` 2.8 + `flutter_edge_ai_litertlm` ile Gemma 4 E2B IT (`.litertlm`, 2.6 GB, Apache 2.0).
- İndirme: sabit Hugging Face sürümü, SHA-256 doğrulama, kaldığı yerden devam. Eski Gemma 2 dosyası indirme başında silinir.
- Önce GPU, açılmazsa CPU. Sohbet şablonunu motor uygular; `PromptBuilder` düz metin üretir, Gemma 4 rol belirteçlerini de temizler.
- Sağlık kapısı değişmedi: sağlık sorusu modele hiç gitmez.
- Flutter 3.50.3, AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.20, Java 17; Android minSdk 30, yalnız arm64-v8a. `material.dart` yerine `material_ui` (3.47 sonrası uyarısız analiz).
- Lisans ekranına Gemma 4 / Apache 2.0 metni eklendi.

## 2026-12-12: Haven v2 karar ağaçları, çevrimdışı yönlendirme, onaylı içerik

Ayrıntı: `docs/haven_v2/INTEGRATION.md`.

- `docs/haven_v2/` paketi, GPT'nin 40 taslak kartı (`cards.json`) ve `SOURCE_AUDIT.md` eklendi.
- 10 v2 kategorisi mevcut senaryolarla birleşti (`KNU-06 Konular` satırı; v1'de sağlık dışı 8 kategori görünür). Risk, aşama, konu akışı modelsiz.
- Yazım hatası toleranslı çevrimdışı yönlendirici (`nfs almyo`, `tel ckmiyo`, `kayboldm ormnda`).
- Her ekranda ACİL YARDIM; statik acil ekranı, ülke seçimine bağlı numara, çevrimdışı uyarısı.
- Onay kapısı: release'te yalnız onaylı kart; debug'da taslaklar damgalı. Taslaklar indekse girmez.
- Ayarlar ekranındaki `Container` renk + dekorasyon hatası düzeltildi (debug'da kırmızı ekran veriyordu).
- Yükleme ekranı küçük ekran + büyük yazıda kaydırılabilir.
- Knowledge v3: 124 uzun rehber bölümü taslak olarak ayrı indekse bağlandı; kart sonrası "Ayrıntılı rehberi göster". Kaynak kaydı 25 kaynağa genişledi.
- v1 sağlık kararı: ilk yardım ve pandemi kategorileri, kartları, rehber bölümleri, CPR / kanama hızlı seçimleri ve tıbbi skill dosyaları çıktı. Sağlık sorusu model cevabı yerine statik ACİL YARDIM ekranını açar (`HealthPolicy`).
- 129 test (önceki 14 dahil) geçiyor.

## 2026-12-11: Fold 7 tasarım turu (kâğıt kılavuz + fosfor terminal)

Kaynak: `CLAUDE_CODE_HANDOFF.md`, `docs/design/DESIGN_SPEC.md`, `docs/design/theme_tokens.json`, `docs/design/survey_tree.json`, maketler (`docs/mockups/`, `Haven_Mobil.html`).

### Yapılanlar

| Adım | İçerik |
|---|---|
| 0 | Durum tespiti: Parça A repoda yoktu; `nCtx` zaten 4096; crash-loop kontrolü zaten çağrılıyordu; `flutter analyze` temizdi. |
| 1 | P0-1: model yanıtına debug log (prompt karakter, süre, token/sn). P0-3: kısa system prompt (stoik tutum, hazırlık zihniyeti, tıbbi kurallar), `Kaynak/Sources` etiketi dile göre, `SYSTEM_PROMPT.md` kodla birebir. P0-4: first_aid (TR/EN) ve fracture tıbbi satırları düzeltildi. |
| 2 | Yazı tipleri: Black Ops One (OFL), Special Elite (Apache 2.0), VT323 (OFL); `pubspec.yaml` aileleri. |
| 3 | `HavenTheme`: theme_tokens alanları (normal + bunker), normal zemin `#CDC7AC`, `HavenFonts`. `CRTOverlay` `lineColor` / `vignette` parametreli, her modda çizilir. |
| 4 | `lib/models/survey_tree.dart`: 7 hızlı seçim, 7 ağaç, 28 cevap, boot satırları, `routeText`, `toSkillText`. JSON ile birebir doğrulandı. |
| 5 | Widget'lar: `field_widgets.dart` (HazardStripe, BracketCard, Stamp, BootTerminal, StatusStrip, DashedLine), `quick_picks.dart` (QuickPicksGrid, QuickPicksRow, SurveyCard), `guide_card.dart` (kâğıt kılavuz kaydı), yeni SOS penceresi. `SkillRouter.byId`. |
| 6 | `chat_screen.dart` yeniden yazıldı: başlık, tehlike şeridi, cilt çizgisi, boot terminali, anket akışı (hızlı seçim ve yazıdan), bunker modu ve `SOS T-` sayacı, `OPR>` yazı kutusu ve durum satırı. Mock banner `SEBEP:` satırıyla korundu. |
| 7 | Testler: `test/survey_tree_test.dart`, `test/chat_screen_test.dart` (412 ve 880 px, yazı ölçeği 1.0 / 1.3 / 2.0, taşma yok). |

### Tasarım kararları (kullanıcı onaylı)

- Geniş ekranda (≥ 600 dp, Fold iç ekran) DESIGN_SPEC'teki "4 sütun" yerine `Haven_Mobil.html` maketindeki iki panel: solda kalıcı hızlı seçim paneli (2 sütun), sağda sohbet.
- Sayfa numarası ve tarih başlıktan alt durum satırına taşındı (maketteki gibi; dar ekranda başlık kesilmesin diye).

### Atlananlar

- P0-2: crash-loop kontrolü zaten çağrılıyordu. `isMockMode()` ile otomatik denemeyi kapatma kısmı eklenmedi; şu an her açılışta gerçek model denenir, başarısızsa mock'a düşülür (Mayıs 2026 "Default to real Gemma" kararı korunuyor).
- P1, P2 maddeleri bu turun kapsamı dışında.
- `reference/parcaA_oct2026/` taslakları repoya eklenmedi (derlenmeyen Dart analyze'ı kırar); içerikleri yeni dosyalara taşındı.

### Bilinen eksikler

- 28 anket cevabı yalnızca TR; EN dilde de TR cevap gösterilir (`TODO(en)`).
- Gerçek model hâlâ Gemma 2 2B (llama_cpp_dart); Gemma 4 E2B + flutter_gemma sonraki tur.
- Günlük soru sayacı ve premium rozeti yeni başlıkta gösterilmiyor (limit kontrolü çalışıyor, limit dolunca mesaj çıkar).
- Hızlı seçim ikonları Material Icons; maketteki çizgi ikonlar sonraki tur.
- Ayarlar ekranının yeni tasarımı (`Haven_Ayarlar.html`) sonraki tur.
