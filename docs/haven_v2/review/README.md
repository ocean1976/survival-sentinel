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
