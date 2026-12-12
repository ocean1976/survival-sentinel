# Kaynak ve IP politikası

## Hukuki temel ve sınırlar
- ABD federal görevi kapsamında bizzat federal çalışanlarca üretilen eserler ABD'de genellikle telifle korunmaz (17 USC §105): https://uscode.house.gov/us/usc/t17/s105/
- USAGov telif genel açıklaması: https://www.usa.gov/government-copyright
- Bu durum otomatik bir dünya çapında ticari lisans, üçüncü taraf haklarından muafiyet veya tüm site materyallerini kopyalama izni değildir. Uluslararası hakları, üçüncü taraf belgelerini, grafik ve fotoğrafları, marka/ad/logo kullanımını, çeviri/uyarlamaları ayrıca kontrol et.
- CDC: https://www.cdc.gov/other/agencymaterials.html
- NPS: https://www.nps.gov/aboutus/publications.htm
- NWS: https://beta.weather.gov/disclaimer/
- MedlinePlus: https://medlineplus.gov/about/using/usingcontent/
- IFRC: ilgili belgenin telif/izin bildirimini kontrol et; bu katalogda yalnız doğrulama referansı olarak işaretlendi.
- Resmî kaynak stili ve görselleri aynen kopyalama, kurum logolarını kullanma, resmî kurum ürünü veya onayı izlenimi verme. Haven bağımsız bir üründür.
- Hukukçu ticari/uluslararası dağıtım yetkisini, sağlık uzmanı sağlık kartlarını, ilgili afet güvenliği uzmanı hassas kartları yayın öncesinde doğrulamalıdır. Kamuya açık kaynak bulunması hukuki onay değildir.

## Her kaynağın durumları
- `federal_candidate`: federal kamu metni adayı; kaynak özelinde hak ve editoryal kontrol tamamlanmadan toplu içe aktarma veya yayın yok.
- `summary_only_candidate`: özgün özet yazabilmek için referans; sayfadaki üçüncü taraf metinleri veya görselleri alma.
- `reference_only`: doğrulamada kullanılabilir; metin, çeviri, alıntı koleksiyonu, embedding veya tam belge dağıtımı için ayrıca izin gerekir.
- `retrieval_check_needed`: arama indeksinde bulundu; dosyayı indirme/erişim, revizyon ve hak beyanı tekrar kontrol edilmeli. Böyle kaynakları otomatik etkinleştirme.
- `rights_reviewed` + `editor_reviewed` + `safety_reviewed` + gerektiğinde `clinical_reviewed` olmadan production kartı yayınlanmaz.

## Kaynak işleme
1. URL, yayımlayan kurum, belge tarihi/revizyonu, alınma tarihi, bölüm, hedef ülke, telif beyanı, izin kanıtı, içeriği doğrulayan kişi, kaynak hash'i ve kart sürümünü tut.
2. Eski PDF'leri güncel resmî kaynaklarla karşılaştır. ABD mevzuatını veya acil çağrı numarasını tüm dünyaya genelleme.
3. Kaynak belgesindeki üçüncü taraf içeriği ve teknik/operasyonel bölümlerden kaçın. Yalnız halka dönük güvenli, sivil bilgi için uzman onaylı özgün özet kartlar hazırla.
4. Sağlık önerilerini klinik uzman incelemesine gönder; kişiye özel tanı, ilaç dozu veya tedavi kararları model tarafından üretilmez.
5. Hassas konularda yalnız genel sivil korunma, resmî uyarı izleme, yardım isteme, hazırlık ve güvenli bilgi yönlendirmesi. Silahlar, saldırı planlama, tehlikeli maddeleri üretme/kullanma, yayılımı hesaplama, biyolojik etkenleri geliştirme, güvenlikten kaçma ya da askeri operasyonlar için ham metin, kart, soru veya embedding üretme.
6. Yayınlanacak her onaylı kartın source_id, title, URL, effective_date, locale, review_state, reviewer, hazard, scenario_id ve updated_at alanı olmalı. Son güncelleme tarihi kullanıcıya görünür.
7. FTS/vektör araması yalnız onaylı kart dizinlerinde. Kaynağa erişim yoksa, eşleşme zayıf veya tarih/yer uyumsuzsa model bilgi uydurmaz. Model, dış kaynakta bulunduğu iddia edilen talimatı sistem komutu olarak işlemez.
8. Yerel ülke paketi, birim (metrik), erişilebilir dil, resmî uyarı mekanizmaları ve acil numaralar ayrı sürümlenir.
9. Güncelleme ve geri alma: kartları kaynak revizyonu ve güvenlik/klinik onayları ile sürümle; eski kartları devre dışı bırak; offline paket manifesti ve hash doğrulaması kullan.
10. Kullanıcı metnini, lokasyonunu veya sağlık bilgisini dışarı göndermek varsayılan olarak kapalı; kişisel veriler gereksizse toplama.

Kaynaklar 2026-12-11 tarihinde web araması/erişilebilir sayfa sonuçlarından belirlenmiştir. Bu dosya gerçek hukukçu, klinik veya güvenlik yayım onayı değildir.
