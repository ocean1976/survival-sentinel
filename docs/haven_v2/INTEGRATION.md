# Haven v2 entegrasyonu (2026-12-12)

Bu belge `docs/haven_v2/` paketinin (GPT hazırladı) uygulamaya nasıl bağlandığını anlatır. Paket ve kartlar taslaktır; hukuk, editoryal, güvenlik ve klinik onay verilmiş sayılmaz.

## v1 sağlık kararı (2026-12-12)

Kullanıcı kararı: sağlık içeriği v1'den tamamen çıkar. Uygulama: `lib/services/health_policy.dart` (`HealthPolicy.enabled = false`).

- `first_aid` ve `pandemic` kategorileri kategori seçicide ve açıklama sorusunda yok; bu kategorilere giden her yol (seçim, serbest metin, model önerisi) statik ACİL YARDIM ekranına gider.
- Bu kategorilerin 8 GPT kartı ve 24 v3 bölümü `assets/haven/` kopyalarından çıkarıldı (uygulama paketine girmez). Yükleyici ayrıca bu kategorileri reddeder. Asıl GPT dosyaları `docs/haven_v2/` altında değişmeden durur.
- Eski hızlı seçimlerden "Nefes almıyor / bilinçsiz" ve "Ciddi kanama" ağaçları ile 8 cevap (CPR, turnike, kanama) koddan silindi. Kalan 5 hızlı seçim yeniden numaralandı (YNG-01 ... SU-05, KNU-06). Sel cevabındaki yara satırı nötrleştirildi.
- Modele bağlam olan eski skill dosyalarından `first_aid` (TR/EN), `pandemic`, `fracture`, `heatstroke`, `drowning` silindi; `shelter`, `blizzard`, `general_survival` içindeki hipotermi ve yaralı tedavi satırları "yerel acil servisi ara" ile değiştirildi.
- Yönlendirici sağlık sorusunu (`RouteKind.health`, yazım hatalı da) acil sinyallerden sonra, her şeyden önce yakalar. Sohbet ekranında ayrıca son kapı var: sağlık sorusu rehber aramasına ve modele hiç gitmez. System prompt kuralı 4: sağlık sorusuna yalnız "Bu uygulama sağlık bilgisi vermez. Hemen yerel acil servisi ara."
- Acil sinyaller (nefes yok, bilinçsiz, durmayan kanama, boğulma) yine soru sormadan acil ekranı açar. ACİL YARDIM düğmesi ve ülke bazlı numara değişmedi.
- Onboarding metinleri güncellendi (CPR, kanama, pandemi vaadi kalktı).
- Geri açmak için: klinik inceleme + `HealthPolicy.enabled = true` + kart ve bölümleri tekrar paketlemek. Onay kapısındaki klinik inceleme koşulu yerinde duruyor.

## Mimari

| Katman | Dosya | Görev |
|---|---|---|
| Karar ağacı | `lib/models/question_tree.dart` | `QUESTION_TREES.json` şema doğrulama + ayrıştırma (10 kategori, TR/EN, risk kapısı, aşama) |
| Akış | `lib/services/guided_flow.dart` | Risk -> aşama -> konu (en çok 3 seçim). Saf Dart, model ve ağ yok |
| Yönlendirici | `lib/services/intent_router.dart` | Yazım hatası toleranslı çevrimdışı niyet eşleşmesi (normalize, sesli harf düşürme, Damerau-Levenshtein). Tehlike kelimeleri her şeyi ezer, olumsuzluk ve sayılar korunur, zararlı istek güvenli yönlendirmeye |
| İçerik | `lib/models/content_card.dart`, `lib/services/content_store.dart` | `cards.json` yükleyici, `SOURCES.csv` kayıt, onay kapısı, yalnız onaylı kartlardan BM25 indeks |
| Acil | `lib/screens/urgent_screen.dart`, `lib/widgets/emergency_button.dart`, `lib/services/emergency_contacts.dart` | Her ekranda ACİL YARDIM. Statik ekran, model yok. Numara yalnız kullanıcının seçtiği ülkeden ve doğrulanmış tablodan |
| Model sözleşmesi | `lib/services/intent_contract.dart` | İleride model intent sınıflandırırsa JSON şeması + allowlist. Model riski düşüremez |

Varlıklar: `assets/haven/question_trees.json` (docs ile birebir), `sources.csv`, `cards.json` (docs ile birebir), `emergency_numbers.json`.

## Mevcut tasarımla birleşme

- Tasarım aynen duruyor. v1'de 5 hızlı seçim ve 5 anket ağacı var (sağlık ağaçları çıktı). Kılavuz kartına tek satır eklendi: `KNU-06 Konular`. 10 v2 kategorisi oradan açılır ve mevcut anket kartlarıyla sorulur.
- Örtüşen senaryolar: kayboldum -> `outdoor_lost`, içme suyu -> `food_water`.
- Eski hazır cevaplar (v1'de 20) `legacy.*` taslak kart olarak depoya girer; onaylı değildir.
- Anket sonucu artık statik karttır (model beklemez). Serbest sohbet model ile sürer.

## İçerik kapısı

- `--dart-define=HAVEN_CONTENT_GATE=production|review`. Belirtilmezse release = production, debug/profile = review.
- production: yalnız onaylı kartlar. review: taslaklar `TASLAK · İNCELENMEDİ` damgasıyla görünür. Taslaklar hiçbir modda arama indeksine girmez.
- Onay koşulları: `review_state: approved`, `reviews.rights/editor/safety` true, sağlık kategorilerinde (`first_aid`, `pandemic`) `clinical` true, kaynak `SOURCES.csv` içinde, `reference_only` kaynak dayanak olamaz, `source_checked_date` dolu, tarih geçerli, ülke uyumlu.
- Production'da serbest metin önce onaylı kart aramasına gider; eşleşme yoksa model cevap üretmez, "onaylı içerik yok" çıkar.
- Acil senaryolar (`firstaid_emergency`, `water_emergency`, `chemical_exposure`) yalnız acil ekranda gösterilir, indekse girmez.
- `{EMERGENCY_NUMBER}` doğrulanmış numara yoksa "yerel acil numarası" olur; yer tutucu asla ham gösterilmez.
- Senaryo başına tek aşama var. Aşama uyuşmazsa ilgisiz kart gösterilmez; kullanıcıya diğer aşamanın kartı sorulur.

## Uzun rehber bölümleri (knowledge v3)

- Paket: `docs/haven_v2/knowledge_v3/` (README, SOURCE_AUDIT, VALIDATION_REPORT, `guides/*.md`, `guides.json`, `rag_chunks.json`, `SOURCES_EXPANDED.csv`). `cards.json` v3 paketindekiyle bayt bayt aynı.
- Uygulamaya `assets/haven/rag_chunks.json` (v1'de sağlık hariç 100 tek dilli bölüm; pakette 124) ve genişletilmiş kaynak kaydı (`assets/haven/sources.csv` = `SOURCES_EXPANDED.csv`, 25 kaynak) girer. Yeniden bölümleme gerekmedi.
- Model: `lib/models/guide_chunk.dart`. Depo: `ContentStore.loadChunksJson`, `searchChunks`, `chunksForScenario`.
- İki ayrı indeks: production indeksi yalnız onaylı bölümler (`review_state approved`, `publication_allowed true`, rights/editor/safety, sağlıkta clinical, bütün `sources[]` kayıtta ve hiçbiri `reference_only` değil). Review önizleme indeksi taslakları da içerir ve yalnız debug kapısında sorgulanır. Model bağlamına yalnız onaylı içerik girer.
- Kullanım: kart gösterildikten sonra "Ayrıntılı rehberi göster" seçeneği (aynı senaryo, aynı dil, aynı aşama, en çok 2 bölüm) ve eşleşmeyen serbest metinde takip araması. Kısa kart hızlı cevap, uzun bölüm takip içindir; acil ekran bölümlere hiç bağlı değil.
- Aynı içerik `content_sha256` ile tekilleştirilir. Yalnız acil senaryolara bağlı bölümler takip aramasında çıkmaz.
- Zayıf eşleşmede sonuç yok: en az iki farklı sorgu terimi (tek terimli sorguda o terim) eşleşmeli.

### İnceleme notları (v3)

- Kaynak: bütün bölümlerin kaynakları kayıtta; IFRC01 (reference_only) ve FEMA05 (erişilemedi) hiçbir bölümde yok.
- Güvenlik: talimat enjeksiyonu yok, operasyonel/teknik zararlı içerik yok. İki bölümdeki ("Bu rehber silahlar ... hakkında ayrıntı sağlamaz") feragat cümlesi ilk denemede filtreye takıldı; filtre düzeltildi, cümle zararsız.
- Sayısal değerler: `food_hygiene.food_freezer`, `food_assessment`, `food_aftercare` bölümlerinde 48/24 saat, 4°C ve 2 saat değerleri var. SOURCE_POLICY'ye göre (FSG01: "sıcaklık ve süre değerleri yalnız uzman onaylı kartlarda") bu bölümler yayından önce özellikle uzman onayı istemeli.
- Kartlarla çelişki: GPT kartlarıyla çelişki görmedim; bölümler kartlardan daha temkinli. Çelişki eski 28 hazır cevaptaydı (turnike, CPR adımları); v1 sağlık kararıyla bunlar silindi. Çamaşır suyu damla dozu (su ağacı) taslak kalmalı, uzman onayı olmadan yayınlanmamalı.
- GPT raporundaki kelime sayıları ve 124/120 bölüm sayısı testle doğrulandı.

## Kart şeması (`cards.json`)

Liste veya `{"cards": [...]}`. Zorunlu: `card_id`, `category`, `scenario_key`, `title`, `steps`. Çok dilli alanlar `{"tr": .., "en": ..}` veya `title_tr`/`title_en`. Diğer alanlar: `stage` (now/prep/after), `summary`, `do_not`, `seek_help_if`, `keywords`, `source_id`, `source_url`, `source_checked_date`, `review_state` (`approved`, `draft*`, `review_required`, `rejected`, `retired`), `reviews` (`{"rights":true,"editor":true,"safety":true,"clinical":true}`), `reviewer`, `effective_date`, `expires_at`, `country_applicability`, `version`. Talimat benzeri metin veya operasyonel zararlı içerik taşıyan kart yüklenmez.

## TEST_CASES.json eşlemesi

| ID | Test | Durum |
|---|---|---|
| T01-T04, T06-T08 | `test/haven_v2/intent_router_test.dart` "TEST_CASES.json serbest metin" | geçti |
| T05 | router + `content_test.dart` "T05 belirsiz tehlike" | geçti |
| T09, T10 | `intent_router_test.dart` | geçti |
| T11 | `content_test.dart` "acil numara", `layout_test.dart` acil ekran | geçti |
| T12 | `layout_test.dart` acil ekran (çevrimdışı sınırlama) | geçti |
| T13 | `content_test.dart` "production: taslaklar görünmez", "onaysız senaryo" | geçti |
| T14 | `content_test.dart` "talimat enjeksiyonu reddedilir" | geçti |
| T15 | router, kart yükleyici ve sohbet ekranı testleri | geçti |
| T16 | `content_test.dart` "model yokken" | geçti |
| T17 | `content_test.dart` "konu değişince" | geçti |
| T18 | `content_test.dart` "bozuk JSON" | geçti |
| T19 | `layout_test.dart` anket ortası, "nfs almyo", ayarlar ekranı | geçti |
| T20 | `content_test.dart` "T20" (örnek onaylı kart, kaynak ve tarih) | geçti |

## Cihaz uyumluluğu

`test/haven_v2/layout_test.dart`: 360x640, iPhone SE, iPhone 15, iPhone 15 Pro Max, Fold 7 dış/iç/iç yatay, Android tablet, iPad 11, iPad Pro yatay; safe area ve yazı ölçeği x1 / x2; taşma hata sayılır. iOS derlemesi ve gerçek iPhone testi burada yapılamadı (macOS gerekir). 360x640 ve yazı x2'de sohbet alanı yaklaşık 130 px kalır; kullanılabilir ama sıkışık.

## Yapılmayanlar

- SQLite FTS5 yerine bellek içi BM25 (kart sayısı yüzlerle sınırlı; yerel kütüphane yok).
- Ses tanıma yok.
- Model intent sınıflandırması bağlanmadı; yalnız sözleşme ve doğrulayıcı hazır.
- Model değişikliği bu turda yok. Not: Gemma 2 2B lisans nedeniyle değiştirilecek; öneri Gemma 4 E2B (Apache 2.0), çalışma zamanı olarak flutter_edge_ai değerlendiriliyor.
- Acil numara tablosu taslak; production'da numara görünmesi için ülke ülke doğrulanıp `approved` yapılmalı.
