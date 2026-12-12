# Haven Protocol — Sivil bilgi tabanı ve yönlendirmeli asistan v2

Tarih: 2026-12-11. Bu paket, önceki bilgi tabanına eklenmesi için hazırlanmış bir **tasarım ve kaynak kataloğu taslağıdır**. İndirilen kaynak metinleri, medikal olarak onaylanmış cevap kartları veya vektör indeksi içermez. Mevcut veri tabanını değiştirmez. Claude Code mevcut şemayı inceleyip uyumlu bir migration yapmalıdır.

## Dosyalar
- `SOURCES.csv`: kamuya açık 20 resmî/birincil kaynak ve yeniden kullanım kontrol noktaları. 
- `SOURCE_POLICY.md`: ticari/küresel kullanım, atıf, lisans, güncellik, sivil güvenlik ve yayın süreci.
- `QUESTION_TREES.json`: 10 kategori, TR/EN etiketler, ortak öncelikli risk kontrolü, kısa seçimli akışlar, yönlendirme anahtarları ve yazım hatası örnekleri.
- `RUNTIME_PROMPT.md`: telefondaki küçük dil modeli için sistem promptu, giriş/çıkış sözleşmesi ve güvenli belirsizlik yönetimi.
- `CLAUDE_CODE.md`: geliştiriciye uygulama planı ve kabul kriterleri.
- `TEST_CASES.json`: metin hatası, belirsizlik, risk, yanlış kaynak, çevrimdışı durum ve soru akışı testleri.

## Kullanıcı akışı
1. Konu seçimi veya yazılı/sesli serbest metin.
2. Acil tehlike kontrolü; ciddi tehlike varsa genel acil yönlendirme ekranı. Model cevap oluşturmaz.
3. Hazırlık / şu anda oluyor / olay sonrası.
4. Kategoriye özgü bir seçim. Bilinmiyor seçeneği her zaman var.
5. Yalnız onaylı, ilgili sivil kartı göster. Gerekirse tek kısa açıklama iste.
6. İsteğe bağlı: AI ile daha fazla soru veya konu değiştirme.

Kullanıcı kritik durumda soru ağacına mecbur bırakılmaz. Acil yardım düğmesi her ekranda bulunur. Yerel acil numara yalnız doğrulanmış ülke tablosundan gelir; cihazın dili ülke sayılmaz. Resmî yerel uyarılar önceliklidir. Çevrimdışı mod güncel uyarıları doğrulayamaz.

Öncelik: ilk yardım, gıda/hijyen, afet hazırlığı, iletişim, su güvenliği; diğer kategoriler de tanımlıdır. Nükleer, radyoaktif, kimyasal ve salgın başlıklarında yalnız halkın korunmasına odaklanan içerik yayınlanır.
