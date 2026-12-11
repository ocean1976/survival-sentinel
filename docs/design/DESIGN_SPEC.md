# Haven Protocol: Kilitli Tasarım Spesifikasyonu (v3, Aralık 2026)

Karar: **B + A melezi.** Kâğıt saha kılavuzu (insan ve talimat) + fosfor terminal (makine ve soru). C'nin HUD okuma şeridi (PİL / GPS / AĞ) bu sürümde YOK; gerçek veri bağlanınca eklenecek.

Kaynak maket: `docs/mockups/Main.dc.html` (Fold 7 dış ekran, 412×900) ve `docs/mockups/Inner.dc.html` (iç ekran, 880×780). Tüm stiller inline olduğu için HTML'i spec olarak oku; `support.js` ve `DCLogic` artifact çalışma zamanına aittir, tarayıcıda tek başına çalışmaz, Flutter'a taşınmaz.

Renk sabitleri: `theme_tokens.json` (normal + bunker). Anket verisi: `survey_tree.json` (7 hızlı seçim, 7 ağaç, 28 cevap, boot satırları).

## 1. Üç katman, üç ses

| Katman | Kim konuşuyor | Yüzey | Yazı tipi |
|---|---|---|---|
| Kâğıt kılavuz | Kullanıcı ve nihai talimat | Manila kâğıt kartlar, köşe braketleri, damga | Special Elite (daktilo), 14-17 px |
| Terminal | Sentinel soruyor, boot akışı | Siyah panel, fosfor yeşil, yanıp sönen █ imleç | VT323, 20-23 px |
| Askeri kimlik | Uygulama çerçevesi | Zeytin başlık, tehlike şeridi, stencil başlık | Black Ops One (sadece başlık ve SOS) |

Palet disiplini: 3 vurgu (fosfor yeşil, damga kırmızısı, tehlike sarısı) + 2 zemin (manila, siyah). Cyan yok, ızgara yok.

## 2. Ekran yapısı (yukarıdan aşağı)

| # | Bölge | İçerik | Ölçüler |
|---|---|---|---|
| 1 | Başlık (`hBg` #353D2B) | `[=]` ayarlar (44×44, `hSurface` zemin, 4 px radius) · çevrimdışı ağ ikonu + "HAVEN PROTOCOL" (Black Ops One 15 px, harf aralığı 2) · alt satır "SAHA KILAVUZU · FM-HP-01 · SAYFA 1 · 11.12" (9 px, `hSub`) · sağda YENİ (44 px, çerçeveli) ve SOS (Black Ops One 15 px, #B3261E zemin, #2B2416 2 px çerçeve, -2° eğik) | Padding 10/12/8 |
| 2 | Tehlike şeridi | 135° çizgili `hazA` #D9A441 / `hazB` #1E2216, 10 px adım | 5 px yükseklik |
| 3 | Sohbet alanı (`bg` #CDC7AC) | Sol kenarda dikey kesik cilt çizgisi (`binder` #8E8260, 2 px dashed, x=14) · kaydırılabilir liste | Padding 12, sol 24 |
| 3a | Boot terminali | `termBg` #050806, 1 px `termLine` çerçeve, köşe braketleri; ilk satır `╔═ SENTINEL TERMİNALİ ═══╗` (`termDim`, 16 px); 4 satır 420 ms arayla belirir; bitene kadar █ imleci 500 ms yanıp söner | VT323 20 px, satır 1.3 |
| 3b | Hızlı seçim kartı (sadece ilk mesajdan önce) | `paperBg` #EBE4CA, 1 px `paperLine` çerçeve, köşe braketleri; sağ üstte "GİZLİ DEĞİL" damgası (kırmızı çerçeveli, 2° eğik); başlık "BÖLÜM 1 · DURUMU İŞARETLE" (Special Elite 11 px, harf aralığı 2, `paperMuted`); 8 satır (7 senaryo + MANUEL), dar ekranda 2 sütun, ≥600 dp'de 4 sütun | Satır min 52 px (iç ekran 56) |
| 3c | Seçim satırı | Boş kare kutu (18 px, 2 px çerçeve) + ikon + üstte kod `TBB-01` (9 px) + etiket (kalın 14 px); alt kenar 1 px kesik çizgi; hayati olanlar (TBB-01, TBB-02) `pickUrgent` #B3261E, diğerleri `pickText` #2B2416 | |
| 3d | Kullanıcı mesajı | Sağa yaslı, maks %85, `paperBg`, 1 px çerçeve + 4 px sol şerit; "OPERATÖR · 14:32:07" (10 px) + metin (15 px) | |
| 3e | Bekleme | Terminal paneli, `termDim`, "SENTINEL> veri işleniyor █" | VT323 18 px |
| 3f | Anket kartı (terminal) | Başlık "SENTINEL SORUYOR · saat · ADIM n/2" (`termDim` 15 px) · soru "> Yangın nerede?" (`termBright` #B8FFD0, 23 px) · seçenekler `[1] Bina içi` (44 px, `termDim` 1 px çerçeve, VT323 21 px), dar ekranda 2 sütun, geniş 3 · altta "[0] bilmiyorum, geç" (altı çizili, `termDim`, 16 px) | |
| 3g | Cevaplanmış anket izi | Tek satır "SENTINEL> Yangın nerede?" (`termDim`, 16 px) | |
| 3h | Kılavuz cevabı (kâğıt) | `paperBg`, 2 px `paperLine` çerçeve, köşe braketleri, üst 14 px padding; sol üstte kırmızı "ACİL" damgası (Black Ops One 11 px, #B3261E zemin, -1.5° eğik); "KILAVUZ KAYDI · saat" (10 px); acil cümle (17 px kalın, `stamp` rengi, altı çizili, offset 3); "PROTOKOL" başlığı + `01.` `02.` adımlar (15 px, satır 1.5); kesik çizgi; "NOT: ..." (14 px); feragat (10 px `paperMuted`) | |
| 4 | Hızlı seçim yatay satırı (ilk mesajdan sonra) | `paperBg` zemin, 1 px üst çizgi; her buton 44 px, 1 px `pickLine` çerçeve, 12 px kutu + etiket (Special Elite 13 px), yatay kaydırma | Padding 8/12 |
| 5 | Yazı kutusu | `inputBar` #CDC7AC, 3 px çift üst çizgi; `OPR>` etiketi (13 px kalın); input: zemin yok, 2 px alt çizgi (`inputLine`, odakta `termText`), Special Elite 15 px, placeholder "buraya yaz..."; gönder 44×48, `sendBg` #2B2416, krem ok ikonu | |
| 6 | Alt durum satırı | "SİNYAL: YOK · VERİ: CİHAZDA" solda, "MOD: SAHA" sağda (9 px, `paperMuted`) | |
| 7 | CRT tarama | Tüm ekran, 3 px adımda 1 px çizgi, `scan` rgba(0,0,0,0.045); dokunmayı engellemez | |

## 3. Bunker (SOS) modu

SOS → onay penceresi (tehlike şeritli üst bant, "SOS PROTOKOLÜ" Black Ops One 18 px, metin, VAZGEÇ / SOS BAŞLAT) → `bunker` paleti: kâğıt kaybolur, her yüzey siyah + fosfor; başlıkta `SOS T-71:59:42` geri sayımı (`roBad`); alt satır "MOD: BUNKER"; tarama çizgisi yeşil rgba(92,227,138,0.07) + vignette. "SOS AKTİF" butonu tekrar basılınca "NORMAL MODA DÖN" seçeneği.

## 4. Akış kuralları

| Durum | Davranış |
|---|---|
| Hızlı seçim butonu | Soru kullanıcı mesajı olarak eklenir → anket adım 1 |
| Serbest metin | `survey_tree.json` içindeki muhafazakâr anahtar kelime kuralıyla senaryoya bağlanır; bağlanırsa aynı anket akışı; bağlanmazsa normal router + model |
| Anket seçeneği `next` içeriyorsa | Adım 2 kartı |
| Anket seçeneği `answerKey` içeriyorsa | Mock modda `answers[key]` cihazdan gösterilir; gerçek modda prompt = seçilen skill + "Durum: <seçimler>" ile modele gider |
| "bilmiyorum" | Her seviyede ilk seçenek (en güvenli varsayılan) |
| Yazı kutusu | Her zaman açık; yazınca açık anket kartı "SENTINEL> soru" izine dönüşür |
| İlk mesajdan sonra | Büyük kart kaybolur, yatay satır gelir; YENİ başa döner |

## 5. Erişilebilirlik

Dokunma alanı ≥ 44 px. Android yazı boyutu ayarına saygı (Text scale). Kontrast: manila üzerinde mürekkep 11:1, siyah üzerinde fosfor 9:1. Panikte okunabilirlik önceliklidir; dekor (tarama, damga) asla metnin üstüne gelmez.

## 6. Yazı tipleri (assets/fonts, pubspec'e eklenecek)

| Aile | Dosya | Kullanım |
|---|---|---|
| Black Ops One | BlackOpsOne-Regular.ttf | Başlık, SOS, ACİL damgası |
| Special Elite | SpecialElite-Regular.ttf | Kâğıt metinleri, giriş kutusu |
| VT323 | VT323-Regular.ttf | Terminal |
| Space Mono (mevcut) | SpaceMono-Regular/Bold.ttf | Yedek, küçük etiketler |

Üçü de SIL Open Font License; Google Fonts GitHub deposundan indirilir (ofl/blackopsone, ofl/specialelite, ofl/vt323).
