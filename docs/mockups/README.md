# Maketler (Aralık 2026)

| Dosya | Ne | Durum |
|---|---|---|
| Main.dc.html | Fold 7 dış ekran (412×900), B+A kilitli tasarım, etkileşimli (anket akışı, SOS, bunker) | **Uygulanacak** |
| Inner.dc.html | Fold 7 iç ekran (880×780), aynı tasarım, 4 sütun hızlı seçim / 3 sütun anket | **Uygulanacak** |
| AltA.dc.html | Yön A: saf fosfor terminal | Referans (bunker modunun ilhamı) |
| AltB.dc.html | Yön B: saf kâğıt saha kılavuzu | Referans (normal modun ilhamı) |
| AltC.dc.html | Yön C: taktik HUD | Referans, UYGULANMAYACAK (ileride "Taktik" tema seçeneği olabilir) |
| canvas.json | Artifact tuval düzeni | Yok sayılabilir |

Teknik not: Bu HTML'ler Claude Design artifact çalışma zamanına (`support.js`, `DCLogic`, `{{...}}` şablonları, `<sc-if>`, `<sc-for>`) bağlıdır; tarayıcıda tek başına açılmaz. Stiller inline olduğu için spec olarak okunur. Dart'a çevrilecek asıl bilgi `../design/DESIGN_SPEC.md`, `../design/theme_tokens.json` ve `../design/survey_tree.json` içindedir; HTML yalnızca yerleşim ve hiyerarşi doğrulaması içindir.

Yeni maket gelirse aynı adlarla bu klasöre konur ve DESIGN_SPEC.md güncellenir.
