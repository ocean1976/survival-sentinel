# Claude Code uygulama talimatı — Haven Protocol v2

Bu paketi mevcut survival-sentinel / Haven Protocol projesine ek tasarım girdisi olarak kullan. Mevcut yapıyı, Flutter ekranlarını, veri tabanı şemasını, yerel model ve mevcut RAG modülünü önce incele. Mevcut kartları veya UI tasarımını silme. Repo genelinde tek yönlendirici ve tek kart servis katmanı oluştur; gereksiz yeniden yazım yapma.

## Aşama 1 — model olmadan çalışır MVP
- `QUESTION_TREES.json` içindeki TR/EN kategorileri ve rotaları doğrulayan schema parser yaz.
- Ana sayfada seçilebilir konu kartları, her ekranda sabit erişilebilir acil yardım, "Bilmiyorum", geri ve ana menü seçenekleri.
- Risk kapısı → aşama → konu (toplam en çok 3 seçim). Kritik durumda soru atlama. Şiddetli risk için modelden bağımsız onaylı statik ekran; acil numara doğrulanmış ülke seçimine bağlı. Ülke bilinmiyorsa numara tahmin etme.
- Mevcut onaylı bilgi tabanı kartlarına senaryo eşleme tablosu ekle. `review_required` senaryoları production yanıtına açma. Eşleme eksikse güvenli geri dönüş.
- Hazırlık ve olay anı bilgilerini ayrı filtrele. Model yok, ağ yok, model zaman aşımı, veri paketi bozuk veya kart yok durumunda uygulama donmasın.
- Küçük telefon, katlanabilir dış ve iç ekran, iPhone, Android tablet, iPad; safe area ve dynamic text. Aynı bilgi mimarisi; responsive grid.

## Aşama 2 — yazım hatası, ses ve yerel model
- Ham metni saklamadan (geçici bellek) sınırlı normalizasyon kopyası oluştur. TR/EN case-fold, hece/kelime hatasına tolerans, kelime alias haritası; FTS5 BM25 + basit n-gram benzerliği niyet eşleşmesi için aday üretir. Eşikler test setinde kalibre edilir; güvenlik kararı tek benzerlik değerine bağlanmaz.
- Olumsuzlukları, sayıları ve birimleri değişmez alan olarak koru; farklı anlamlı adaylar arasında otomatik düzeltme yok.
- Cihaz içi ses tanıma destekleniyorsa açık izin ve offline durumunu göster. Kullanıcı yanlış transkripsiyonu düzeltebilsin. Özellikle acil anahtar ifadelerde teyit bekleyerek yardım ekranını geciktirme.
- Yerel model sadece gerekince intent sınıflandırma ve onaylı kartın özetlenmesi için kullanılır. `RUNTIME_PROMPT.md` ve JSON sözleşmesi; gelen modeli schema ve allowlist ile doğrula.
- Akış, model zaman aşımı, hatalı JSON, az RAM, uygulama arka plana geçmesi gibi durumlarda deterministik yollarla devam etsin.

## Aşama 3 — onaylı bilgi tabanı ve RAG
- `SOURCES.csv` kaynak kataloğunu source registry olarak ekle; otomatik tam belge indirme/embedding yapma.
- Hukuki, editoryal, sağlık (gerektiğinde) ve sivil güvenlik onayı alınmış özgün kartları mevcut schema ile uyumlu hale getir.
- SQLite FTS5 ilk sürüm için yeterli. Kategori, aşama, dil, ülke, onay, sürüm ve tarih ile önce deterministik filtre uygula.
- Gerekirse vektör araması ikinci sürüm: yalnız onaylı kartlar, telefonda benchmark ve kalite testi. Yasaklı, ham, telif durumu belirsiz veya teknik-hassas içerik hiçbir indekse alınmaz.
- Kartlar ve kaynaklar değiştiğinde offline paket sürümlerini/indekslerini yeniden oluştur. Model ağırlıkları, model lisansı ve embedding lisansı ayrı değerlendirilir.
- Runtime dışa bağımlı olmamalı; son güncelleme ve offline durumunun görünürlüğü zorunlu.

## Kabul testi
- `TEST_CASES.json` senaryolarından otomatik testler üret. Testler bu pakette henüz çalıştırılmamıştır.
- App cold start sırasında LLM yüklenmesi gerekmez; soru ağacı gecikmeden çalışır.
- Acil ekran model/ağ olmadan her ekrandan erişilir. Düşük riskli sohbet yollarıyla acil ekran engellenemez.
- Model hiçbir zaman tarih, kurum, kaynak, konum, acil numara veya zararlı teknik yanıt uydurmaz.
- Production build'de yalnız onaylı kartlar. Eksik onay veya kaynak için kullanıcıya anlaşılır sınırlama.
- Sağlık, güvenlik, dil, IP ve cihaz performansı incelemesi tamamlanmadan gerçek acil kullanım iddiasıyla yayımlama.

İlk iş olarak repo incelemesini yap, mevcut bileşenlerle entegrasyon önerisini ve çakışmaları raporla. Ardından geriye uyumlu uygulamayı, migration'ı ve testleri tamamla.
