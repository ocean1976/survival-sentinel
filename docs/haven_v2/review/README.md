# İçerik onayı (sahip incelemesi)

v1'de sağlık içeriği yok, bu yüzden klinik inceleme yerine sahip onayı kullanılır.

## Akış
1. `python3 -I tools/review/build_precheck.py` → `precheck.json`: her kart, rehber bölümü ve eski cevap için hak (kaynak lisansı, reference_only), güvenlik (sayısal eşikler, riskli adımlar, sağlık kapsamı) ve editör notları ile öneri (approve / fix / reject / keep). Düzeltme önerisi uygulamaya hitap eden cümleleri çıkarır.
2. Sahip kararları `decisions.json`'a yazılır (inceleme sayfası: Haven içerik onayı).
3. `python3 -I tools/review/apply_decisions.py` kararları `assets/haven` ve `docs/haven_v2` kopyalarına birlikte işler.

## 2026-12-12 kararları
- 32 kart: sahip tek tek karar verdi. 30 onay (4'ü düzeltmeli), 2 ret (fallout_health_01, chemical_exposure_01). `reviewer: owner (Murattt)`.
- 48 rehber bölümü ve 20 eski cevap: sahip Claude önerilerini kendi kararı olarak kabul etti. 24 onay, 20 düzeltme, 4 ret (urgent, facts, fallout_health_01, chemical_exposure_01); `reviewer: Claude ön incelemesi, sahip yetkisiyle (Murattt)`. Onaylananlarda `clinical_review_required` kaldırıldı, sağlık talimatı içerenler reddedildi.
- Eski cevaplardan 6'sı kaldırıldı (`SurveyTrees.removedAnswers`); 14'ü taslak olarak kalır, kaynakları olmadığı için yayında görünmez.

Yeni içerik (ör. yangın, deprem, sel rehberleri) aynı yöntemle ön kontrolden geçirilir.

## RAG v5 (22 konu), 2026-12-12

Sahip paketi gönderip "incele, onayladım, uygula" dedi; kararlar Claude ön
incelemesi, sahip yetkisiyle verildi. Araç: `python3 -I tools/review/import_v5.py <açılmış_paket>`,
kayıt: `docs/haven_v2/review/precheck_v5.json`.

- Kartlar (48): 35 onay, 4 düzeltme (deprem sarsıntı: "çök-kapan-tutun", masa yoksa iç duvar;
  yangın kaçış: dumanda eğilerek ilerle; kış ve CO: kapalı alanda jeneratör/mangal/yakıtlı ısıtıcı
  kullanmayın), 9 red (orman yangını dumanı, sıcak çarpması, trafik kazası, tıbbi cihaz,
  çocuk bakımı, 4 ruh sağlığı kartı).
- Bölümler: yalnız 12 yeni kategori eklendi; eski 8 kategorinin onaylı v3 metni korunur
  (v5'te nükleer/serpinti/kimyasal statik-yalnız oldu). v3 ile aynı metinler v3 kararını aldı.
  Sağlık bölümleri ve `mental_resilience` reddedildi; uygulamaya hitap eden cümleler çıkarıldı.
- `guides/*.md` ve `STATIC_REVIEW_SECTIONS.json` paket gereği editoryal; indekslenmez.
- `mental_resilience` HealthPolicy kategorisi oldu; v5 urgent_static senaryoları
  `ContentStore.urgentScenarios` içinde (yalnız acil ekranda).

## Ayrıntılı yangın / deprem / sel kartları, 2026-12-13

Sahip: "Ayrıntı lazım, insanlara gerçekten yardım etsin." 9 kart eklendi
(`tools/review/add_detail_cards.py`, kayıt `detail_cards_2026-12-13.json`):
kapı/duman, yangında mahsur oda, giysi tutuşması, tava yangını, depremde
yere göre davranış, enkaz altında işaret, deprem sonrası, sel derinliği,
selde mahsur kalma. Her adım kaynağın metnine dayanır (Ready.gov READY01-03,
USFA03, NWS02); kaynakta olmayan adım (ör. "elin tersiyle kapıya dokun",
"yağ yangınına su dökme") eklenmedi. Sağlık bakımı adımı yok.
Hızlı seçimde `SurveyTrees.leadCard` ilgili ayrıntılı kartı genel karttan önce gösterir.

2. tur (aynı gün, sahip "Onayladım devam et"): hortum, yıldırım, tsunami,
karbonmonoksit, gaz kaçağı, su basmış evde elektrik, kışın araçta mahsur
kalma (`tools/review/add_detail_cards_2.py`, kaynak NWS03-05, CDC21, CDC30,
NHTSA01). Ayrıntılı kartlar artık her senaryoda genel karttan önce sıralanır.
Orman yangını için okunabilir ayrıntılı kaynak bulunamadı (ready.gov sayfası
açılmadı, CDC20 yalnız duman/hava önerisi veriyor); genel kart kaldı.

## CERT Afet Ekleri (FEMA 2019), 2026-12-13

Sahip: "Konuştuğumuz kaynağın 2. kitabını detaylı şekilde ekleyelim", metne
dokunmadan, tıbbi kısımlar hariç, eğitimli gönüllü kısımları DİKKAT etiketli.
Kararlar Claude ön incelemesi, sahip yetkisiyle. Araç:
`pdftotext <pdf> /tmp/annex.txt && python3 -I tools/review/import_cert_annexes.py /tmp/annex.txt`,
kayıt `cert_annexes_2026-12-13.json` (her çıkarılan metin tek tek yazılı).

- 13 afet, 106 İngilizce bölüm (`cert.*`, kaynak `CERTHA`). Metin aynen; yalnız
  satır sonları birleştirildi, madde işaretleri "- " oldu.
- Çıkarılanlar: sıcak krampı / bitkinliği / çarpması müdahalesi, donma ve
  hipotermi müdahalesi, çığdan kurtarılanın tedavisi (tıbbi); büyüklük,
  Mercalli, Saffir-Simpson, Fujita, çığ tehlike tabloları ve mit/gerçek
  tabloları (PDF'ten bozuk çıkıyor, eylem içermiyor).
- `cross_locale: true`: Türkçe kullanıcıya doğrudan gösterilmez, modelin
  bağlamına girer, model Türkçe anlatır. Eşleşme eş anlamlı sözlükle.
- `tier: trained` (çığ anında ekipmanla hareket): DİKKAT başlıklı, modele
  gitmez, yalnız ayrıntılı rehberde.
- Federal metinde kelime sezgisi yanlış alarm verdiği için ("explosive
  eruptions ... spreading") `verbatim_federal_text` + güvenlik onaylı +
  federal kaynaklı bölümler zararlı-içerik sezgisinden muaf; talimat
  enjeksiyonu kontrolü sürer.

## ABD Ordusu ATP 3-50.21 Survival (Eylül 2018), 2026-12-13

Kapak: "Approved for public release; distribution is unlimited." Sahip PDF
metnini yükledi. Araç: `python3 -I tools/review/import_atp_3_50_21.py <metin>`,
kayıt `atp_3_50_21_2026-12-13.json`. 122 İngilizce bölüm (`atp.*`, kaynak
`ATP35021`, kategori outdoor), CERT ile aynı kurallar (cross_locale, DİKKAT).

- Psikoloji (2026-12-13, sahip kararı): "Psychology of Survival" (stres,
  korku, moral) 3 bölüm olarak alındı, başlığı "UYARI, psikolojik destek
  yerine geçmez". İntihar satırı çıkarıldı; kendine zarar yine destek
  mesajına ve acil ekranına gider. Toplam 125 bölüm.
- Alınmadı: 1. bölümün kalanı (askerî kurtarma, askerî izolasyon planı),
  2. bölüm hayatta kalma tıbbı (tamamı), yenebilir bitki tanıma ve deneme,
  doğaçlama silahlar (öldürme araçları dahil), kimyasal su arıtma dozları,
  sudan bulaşan hastalık belirtileri, balık zehirleme bitkileri, şekil yazıları
  ve bozuk tablolar.
- DİKKAT (modele gitmez, yalnız ayrıntılı rehber): bitkiden su, avlanma ve
  tuzak, hayvan kesme / kuş / böcek / sürüngen / balık / kabuklu, su geçişleri.

## 2026-12-13 ek el kitapları (sahip yükledi)

Yöntem kararı: metin aynen, bölüm bölüm, kelime araması (BM25 + eş anlamlı
sözlük). Vektör yok: telefona ayrı bir gömme modeli (yüzlerce MB) ve indeks
ekler; bu boyutta kelime araması yetiyor. Toplam ek: yaklaşık 160 KB JSON.

- FM 3-4 NBC Protection (1992, C2 1996): Dist A. Yalnız 4. bölümün sivile
  uygun nükleer korunma kısımları (arazi, sığınak, toprak kalkanı, binalar,
  EMP, patlama anı ve sonrası): 11 bölüm `fm34.*`. Teçhizat, MOPP, biyolojik
  (sağlık), yaralılar, araç/uçak, sis perdesi alınmadı. Araç
  `import_fm_3_4.py`, kayıt `fm_3_4_2026-12-13.json`.
- FM 3-25.26 Map Reading (2005, C1 2006): "U.S. Government agencies and their
  contractors only". ALINMADI.
- FEMA P-2064 Are You Ready? (2020): federal eser. 32 bölüm `fema2064.*`.
  Pandemi, sıcak çarpması belirti/tedavisi, ilaç, yaralı tedavisi, sigorta,
  federal yardım, dolandırıcılık hattı, kriz danışmanlığı alınmadı. Araç
  `import_fema_p2064.py` (pdfplumber ile sütun sütun okur).
- Boy Scout Handbook (1911): kamu malı. Yalnız 2 zamansız kısım
  (saatle yön bulma, ormanda kaybolunca), eski kalıplaşmış ifade içeren 3 cümle
  çıkarıldı. Araç `import_bsa_1911.py`.
- LDS Preparedness Manual: telifli yazıların derlemesi, "never for commercial
  gain". ALINMADI.
- Canadian Military Fieldcraft (B-GL-392-009): Crown copyright, içerik askerî
  taktik (düşman bulma, hedef). ALINMADI.
- ABD metinlerindeki "9-1-1", modele ve ekrana kullanıcının seçtiği ülkenin
  acil numarası olarak gider (GuideChunk.display).

