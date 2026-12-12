# Güncel sivil ilk yardım / Civilian first aid

Guide: haven_guide_first_aid | State: draft_needs_review | Checked: 2026-12-12
TR: 996 words | EN: 1199 words | Total: 2195

Bu belge uzman onayı olmadan üretimde gösterilmemeli. Acil riskte mevcut hızlı kart/urgent_static yönlendirmesi önceliklidir.

## 1. İlk yardımın amacı, hazırlık ve profesyonel destek / The purpose of first aid, preparation and professional support

Section ID: `first_aid.category_firstaid`  |  212 TR / 256 EN
Scenario: firstaid_emergency, firstaid_injury, firstaid_illness, firstaid_prepared
Card: first_aid_emergency_01, first_aid_cut_01, first_aid_sudden_illness_01, first_aid_kit_01

Kaynaklar / Sources:
- NLM01: [First Aid — MedlinePlus](https://medlineplus.gov/firstaid.html) — 2026-12-12 (opened)

### TR
İlk yardım, yaralanma veya ani hastalık sırasında tıbbi bakım gelene kadar sağlanan ilk destektir. Yardım eden kişinin kendi güvenliğini koruması ve hangi durumda profesyonel ekip gerektiğini bilmesi önemlidir. Hayatı tehdit eden tepkisizlik, çökme veya nefes alamama gibi bir durumda acil yardım isteyin. Kullanıcıya kişisel durumuna ilişkin kesin tanı vermek veya eğitim gerektiren bir müdahaleyi uzun bir metinle öğretmeye çalışmak güvenli bir uygulama yaklaşımı değildir. İlk yardımın uygulamalı eğitimini uygun bir kurumdan almak daha doğru hazırlıktır.

Günlük hayatta küçük sıyrık ve kesikler yaşanabilir. Ciddi kanamanın veya derin yaranın koşulları küçük yüzeysel kesikten farklıdır ve tıbbi yardım gerekebilir. Evde bulunan ilk yardım çantasının işe yarayabilmesi için malzemelerin nerede olduğu ve kullanım tarihleri bilinmelidir. Malzeme listesi ile bir müdahalenin doğru uygulanması aynı şey değildir. Bir çantada malzeme bulunması, her yaralanmayı evde tedavi edebileceğiniz anlamına gelmez. İlk yardım rehberi tıbbi profesyonellerin talimatıyla birlikte düşünülmelidir.

Örnek olarak bir ev halkı çantadaki eksikleri önceden kontrol eder ve aile içindeki herkesin çantaya erişebileceği yeri belirler. Bir olay sırasında ise yaralanmanın hafif mi ciddi mi olduğuna ilişkin belirsizlik varsa belirtileri ve gördüklerini profesyonele aktarır. Bu iki aşama birbirinden ayrıdır: hazırlık sırasında eğitim ve malzeme kontrolü yapılabilir; acil olay sırasında yardım çağrısı gecikmemelidir. Uzaktan uygulama, kişinin bilinç düzeyini veya yaranın derinliğini kendi başına doğrulayamaz.

### EN
First aid is the initial support given during an injury or sudden illness until medical care becomes available. The person providing assistance should consider their own safety and recognise situations that need professional responders. Seek emergency help for life-threatening circumstances such as unresponsiveness, collapse or inability to breathe. Giving a definitive diagnosis of a user's personal condition or attempting to teach a procedure that requires training through an extended article is not a safe approach. Practical first-aid training from a suitable organisation is a better preparation.

Minor scrapes and cuts may occur in daily life. Severe bleeding or deep wounds differ from small superficial injuries and may require medical care. For a household first-aid kit to be useful, people need to know its location and whether the supplies remain usable. Having a list of supplies is not the same as correctly performing a first-aid intervention. A stocked kit does not mean every injury can be treated at home. General first-aid information should be considered alongside directions from medical professionals.

For example, a household checks its kit before an incident and places it where members can access it. During an injury, if there is uncertainty about whether it is minor or serious, the household explains observed symptoms and circumstances to an appropriate professional. These are distinct stages: preparation allows training and supply checks; an ongoing emergency requires prompt access to assistance. An offline application cannot independently establish a person's level of consciousness or the depth of a wound.

## 2. Ciddi ilk yardım durumunu tanımak / Recognising a serious first-aid situation

Section ID: `first_aid.first_aid_emergency_01`  |  155 TR / 201 EN
Scenario: firstaid_emergency
Card: first_aid_emergency_01

Kaynaklar / Sources:
- NLM01: [First Aid — MedlinePlus](https://medlineplus.gov/firstaid.html) — 2026-12-12 (opened)

### TR
Bir kullanıcı bir kişinin nefes alamadığını, yere yığıldığını veya kendisine yanıt vermediğini söylüyorsa uygulama bunu acil yardım gereksinimi olarak ele almalıdır. Hemen {EMERGENCY_NUMBER} üzerinden yardım isteyin. Kendi güvenliğinizi değerlendirin ve görevlinin yönlendirmesini takip edin. Kişinin gerçek durumunu telefon üzerinden doğrulamaya çalışırken yardım çağrısını geciktirmeyin.

Örnek: Yakınınız aniden yere düşer. Bir an için ne olduğunu anlamadığınızda bunun nedenini tahmin etmek yerine acil görevliye görülen durumu anlatın. Uygulamalı ilk yardım eğitiminiz varsa eğitim ve görevlinin talimatları çerçevesinde hareket edin. Kullanıcının bir müdahaleyi yapabilecek eğitim ve koşullara sahip olduğu otomatik varsayılmamalıdır.

Sık sorulan soru: Bir kişi yanıt vermiyor ama nedenini bilmiyorum; önce yapay zekâya belirtisini anlatmalı mıyım? Hayır, ciddi durumda önce yardım. Rehberin görevi gerekli yönlendirmeyi hızlandırmaktır, profesyonel yardımın yerine geçmek değildir.

Bir acil çağrıya yanıt alamadığınızda yardımın çağrılmış olduğunu varsaymayın. Ulaşılabilir başka bir kişinin güvenli şekilde acil yardıma başvurmasını isteyebilirsiniz; görevlilerin yönlendirmesi her zaman önceliklidir. Bu sırada uygulamanın yazdığı uzun açıklamalarla oyalanmayın.

### EN
If the user reports that somebody cannot breathe, has collapsed or is unresponsive, the application should treat the report as requiring immediate emergency assistance. Call {EMERGENCY_NUMBER}. Consider your own safety and follow the dispatcher's directions. Do not delay the emergency call while attempting to establish the person's condition through a phone.

Example: someone close to you suddenly collapses. Rather than guessing the cause if it is not immediately apparent, describe what you have observed to the emergency responder. If you have practical first-aid training, act in accordance with that training and the responder's directions. Do not automatically assume that an application user has the training or conditions necessary to perform an intervention.

Frequently asked question: someone will not respond and I do not know why; should I first describe every symptom to an AI assistant? No. In a serious situation, access to help comes first. The guide exists to facilitate that direction, not replace professional assistance.

If an emergency call has not connected, do not assume help has been summoned. Where possible, ask another person to access an emergency service safely. Continue to prioritise instructions from qualified responders rather than spending time reading a long explanation.

## 3. Küçük kesik ile ciddi yaralanmayı ayırmak / Distinguishing minor cuts from serious injury

Section ID: `first_aid.first_aid_cut_01`  |  156 TR / 189 EN
Scenario: firstaid_injury
Card: first_aid_cut_01

Kaynaklar / Sources:
- NLM01: [First Aid — MedlinePlus](https://medlineplus.gov/firstaid.html) — 2026-12-12 (opened)

### TR
Ciddi kanama varsa {EMERGENCY_NUMBER} üzerinden hemen yardım çağırın. Küçük yüzeysel kesik ile derin yara aynı koşullarda değerlendirilmez. NLM'in halka yönelik rehberinde küçük kesiğin temiz suyla durulanması ve kanamayı durdurmak için gazlı bezle doğrudan, sürekli basınç uygulama bilgisi yer alır. Kanama bezden geçerse ilk bezi çıkarmak yerine ek bez kullanılabilir. Şiddetli veya durmayan kanama, derin yara ve kirli nesnenin yol açtığı yarada profesyonel yardım gerekir.

Örnek: Mutfakta küçük bir sıyrığı olan kişi güvenli temiz su ve uygun malzemeye erişebilir. Bir başkasının derin yarası ve ciddi kanaması vardır. Bu iki durum için aynı evde bakım kararı verilmez. Uygulama yaranın derinliğini veya kanama miktarını uzaktan ölçemez.

Sık sorulan soru: Kanama durmuş gibi göründüğünde kesinlikle güvende miyim? Rehber bunu doğrulayamaz. Derin, kirli veya endişe verici yaralarda sağlık uzmanına başvurun.

Yardım görevlisine yaranın nasıl oluştuğunu, hangi malzemenin kullanıldığını ve kanamanın devam edip etmediğini bildirin. Bilemediğiniz ayrıntıları söylemek zorunda değilsiniz; yanlış bilgi vermek yerine belirsizliği belirtin.

### EN
For severe bleeding, call {EMERGENCY_NUMBER} immediately. A minor superficial cut and a deep wound should not be assessed as identical situations. NLM's public guidance includes rinsing a minor cut with clean water and using steady direct pressure with gauze to control bleeding. If blood soaks through, further gauze can be placed over the first layer rather than removing it. Severe or persistent bleeding, deep wounds and injuries from dirty objects require professional attention.

Example: a person has a small scrape in the kitchen and can access safe clean water and suitable supplies. Another person has a deep wound and severe bleeding. These do not justify the same decision about home care. An application cannot remotely measure wound depth or the extent of bleeding.

Frequently asked question: if a wound seems to have stopped bleeding, does that establish that it is safe? The guide cannot confirm this. Seek medical assessment for deep, dirty or otherwise concerning wounds.

Tell the healthcare professional how the injury happened, what materials have been used and whether bleeding continues. State what is unknown rather than supplying a guessed account.

## 4. Yanık ve yanığa ilişkin sağlık endişeleri / Burns and related health concerns

Section ID: `first_aid.firstaid_burns`  |  160 TR / 192 EN
Scenario: firstaid_injury
Card: first_aid_cut_01

Kaynaklar / Sources:
- NLM02: [Burns](https://medlineplus.gov/burns.html) — 2026-12-12 (opened)
- NLM01: [First Aid — MedlinePlus](https://medlineplus.gov/firstaid.html) — 2026-12-12 (opened)

### TR
Yanıklar sıcak sıvı, buhar, ısı, elektrik veya başka nedenlerle oluşan doku hasarı olabilir. Yanığın kapsamı ve ciddiyeti kişinin durumuna bağlıdır. Ciddi yaralanma, solunum sorunu veya aniden kötüleşme varsa {EMERGENCY_NUMBER} üzerinden acil yardım çağırın. Bu bilgi kartı yanığın türünü veya derinliğini uzaktan teşhis etmez. Özellikle sağlık endişesi oluşturan bir yanığın değerlendirilmesi için profesyonel sağlık hizmetinden yardım almak önemlidir.

Bir yanığın görünüşü tek başına bütün sağlık sonuçlarını göstermez. MedlinePlus sağlık özeti tedavi kararının yanığın nedeni, doku üzerindeki derinliği ve etkilediği alanla ilişkili olduğunu açıklar. Kullanıcıdan ne olduğunu, ne zaman olduğunu ve gözlemleyebildiği belirtileri öğrenmek profesyonel değerlendirme için yararlı olabilir. Güvenli olmadığı düşünülen yerde yaralanma olmuşsa kendi güvenliğinizi riske atmayın. Kimyasal veya elektrik kaynaklı bir olayın özel müdahale gerektirebileceğini unutmayın; uygulama bu durumlar için özel bir tedavi prosedürü vermez.

Örnek: Bir aile üyesi yanık yaşadığında asistanın vereceği ilk cevap ciddi durumları gözden kaçırmayacak yardım yönlendirmesi olmalıdır. Tavsiye kesin tanı, krem reçetesi veya kişiye özel ilaç seçimi değildir.

### EN
Burns may involve tissue damage caused by hot liquids, steam, heat, electricity or other causes. The extent and seriousness of an injury depend on the actual circumstances. For a serious injury, breathing problem or sudden severe deterioration, call {EMERGENCY_NUMBER}. This information card cannot remotely diagnose the type or depth of a burn. Seek professional healthcare assessment for a burn that raises medical concerns.

The appearance of a burn does not by itself reveal every consequence for health. The MedlinePlus health-topic summary explains that treatment decisions depend on the cause, depth of the injury and the area of the body affected. Learning what happened, the known time and observed symptoms may help a medical professional assess it. Do not put your own safety at risk at an unsafe location. An electrical or chemical incident may require specialised assistance; this application does not provide a specific treatment procedure for such hazards.

Example: when a household member suffers a burn, the first response should facilitate access to appropriate assistance without overlooking a serious condition. It is not a definitive diagnosis, a prescription for a cream or an individual medication recommendation.

## 5. Ani hastalıkta neden tahmini yerine yardım / Seek assistance rather than guessing the cause of sudden illness

Section ID: `first_aid.first_aid_sudden_illness_01`  |  153 TR / 190 EN
Scenario: firstaid_illness
Card: first_aid_sudden_illness_01

Kaynaklar / Sources:
- NLM01: [First Aid — MedlinePlus](https://medlineplus.gov/firstaid.html) — 2026-12-12 (opened)

### TR
Bir insan aniden kendisini kötü hissettiğinde, fenalaştığında veya bilinci değiştiğinde bunun nedeni her zaman dışarıdan belirlenemez. Hayatı tehdit eden belirtilerde acil yardım için {EMERGENCY_NUMBER} kullanın. Görevliye kişinin gözlemlenen durumunu ve varsa bilinen başlangıç zamanını bildirin. Şüpheli zararlı madde yutulması konusunda yerel zehir danışma veya sağlık hizmetine başvurun; acil belirtiler varsa yardım çağrısını geciktirmeyin.

Örnek: Bir aile üyesi kendini kötü hissediyor ve sebebini bilmiyor. Ailenin önceki deneyimine dayanarak kesin tanı koyması yerine belirtileri profesyonelle paylaşması daha güvenli olur. Kişiye ait düzenli tedaviler varsa sağlık profesyoneli bunları değerlendirebilir; uygulama yeni ilaç veya doz önermez.

Sık soru: Bir başkası da aynı belirtileri yaşamış ve iyileşmiş; benim için aynı durum geçerli mi? Bu bilgi kişisel hastalığı belirlemez. Ciddi belirti ve belirsizlikte uygun sağlık değerlendirmesi önceliklidir.

Gözlemlediğiniz değişiklikleri, kişinin cevap verip vermediğini ve acil yardım gerektiren belirtileri açık biçimde aktarın. Aynı belirti farklı sağlık sorunlarına bağlı olabileceğinden uygulama üzerinden kesin neden aramayın.

### EN
When a person suddenly feels unwell, deteriorates or experiences changes in consciousness, the reason may not be apparent from their appearance alone. For life-threatening symptoms, contact {EMERGENCY_NUMBER}. Tell the responder what has actually been observed and any known starting time. For suspected dangerous ingestion, seek local poison advice or medical services; do not delay an emergency call in the presence of serious symptoms.

Example: a household member feels unwell but does not know why. It is safer to communicate the person's symptoms to a professional than to name a definite diagnosis based on the family's previous experience. A clinician can assess any regular treatments the person uses; the application does not suggest a new medicine or dosage.

Frequently asked question: someone else had similar symptoms and recovered; does that establish what is happening to me? No. That account cannot determine an individual's condition. Professional assessment is the priority when symptoms are serious or uncertain.

Explain observed changes and whether the person can respond. Similar symptoms may have different causes; do not rely on the application to establish a definitive explanation.

## 6. İlk yardım çantasını erişilebilir ve kullanılabilir yapmak / Make a first-aid kit accessible and usable

Section ID: `first_aid.first_aid_kit_01`  |  160 TR / 171 EN
Scenario: firstaid_prepared
Card: first_aid_kit_01

Kaynaklar / Sources:
- NLM01: [First Aid — MedlinePlus](https://medlineplus.gov/firstaid.html) — 2026-12-12 (opened)

### TR
Ev ve araç için uygun ilk yardım malzemeleri seçerken çantanın kullanım amacı ve hane halkının gerçek ihtiyaçları önemlidir. MedlinePlus temel malzemeler arasında yara bandı, steril gazlı bez, bant, tek kullanımlık eldiven ve antiseptik mendil gibi ürünleri sayar. Uygun bir rehber, iletişim bilgileri ve kişisel ihtiyaçlar da planlanabilir. Malzemeleri düzenli kontrol edin; son kullanma tarihi geçmiş veya hasarlı ürünleri hazır kabul etmeyin.

Örnek: Çanta evin yüksek bir rafında duruyor ve ailedeki bir yetişkin ona erişemiyor. Bu, ürün sayısı yeterli olsa bile hazırlık planının eksik olduğunu gösterir. Erişilebilir bir yer seçmek ve ailece çantanın ne işe yaradığını öğrenmek daha yararlıdır.

Sık soru: Büyük bir çanta satın almak ilk yardım eğitimi yerine geçer mi? Hayır. Temel uygulamalı eğitim, hangi durumda profesyonel yardım gerektiğini ve malzemenin nasıl kullanıldığını öğrenmek için önemlidir.

Çanta içindeki ürünleri kullandıktan sonra yenileyin ve aile üyelerinin erişim düzenini gözden geçirin. Gerektiğinde özel sağlık ihtiyaçlarına ilişkin malzeme seçimi konusunda uygun bir profesyonelin görüşünü alın.

### EN
When choosing first-aid supplies for home or a vehicle, consider their purpose and the household's actual needs. MedlinePlus lists ordinary items such as adhesive dressings, sterile gauze, tape, disposable gloves and antiseptic wipes among basic supplies. A suitable guide, contact details and appropriate personal needs can also be included in the plan. Inspect supplies periodically; do not consider expired or damaged products ready for use.

Example: a kit is stored on a high shelf that an adult household member cannot reach. This indicates a gap in preparedness even if there are enough items in the kit. Choosing an accessible place and helping household members understand the kit's purpose is more useful.

Frequently asked question: does buying a larger kit replace first-aid training? No. Practical training helps people understand when professional assistance is needed and how appropriate equipment should be used.

Replace supplies after use and review how household members access the kit. Ask an appropriate professional about items needed for an individual's healthcare requirements.

